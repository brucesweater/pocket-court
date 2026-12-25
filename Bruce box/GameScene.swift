import SpriteKit
import CoreMotion
import AVFoundation
import UIKit

/// A court viewed from above, holding one ball that rolls as you tilt the phone.
/// Ball, court, rolling loop and impact sound all swap together with `currentKind`.
///
/// Two modes:
///  - Free play: no timer, no targets -- the original toy.
///  - Challenge: targets appear (ordinary plus court-specific specials); steering
///    the ball into one scores and spawns the next batch. 60 seconds per run.
final class GameScene: SKScene, SKPhysicsContactDelegate {

    // MARK: - Physics categories
    private let ballCategory: UInt32 = 0x1 << 0
    private let wallCategory: UInt32 = 0x1 << 1

    private(set) var currentKind: BallKind = .basketball

    /// Fires on the main thread when the ball collects a target.
    var onScore: ((TargetVariant) -> Void)?

    /// Polled each motion update; when true, gravity is boosted (speed goal).
    var speedBoostProvider: (() -> Bool)?

    private var ball: SKSpriteNode?
    private var floorNode: SKShapeNode?
    private var targets: [TargetNode] = []
    private var challengeActive = false

    /// Set after a Gold Rush is collected so the next batch is its token scatter
    /// rather than a fresh random roll.
    private var forcedNextVariant: TargetVariant?

    /// Every run opens on an ordinary target, so the first few seconds play the
    /// same way each attempt instead of sometimes handing out Gold Rush.
    private var spawnedThisRun = 0

    private let motionManager = CMMotionManager()
    private var floorRect: CGRect = .zero
    private let impactSound = ImpactSoundPlayer()
    private let rollingSound = RollingSoundPlayer()
    private let scoreSound = ScoreSoundPlayer()
    private let scoreHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let specialHaptic = UINotificationFeedbackGenerator()
    private let wallHaptic = UIImpactFeedbackGenerator(style: .light)
    private var lastImpactTime: TimeInterval = 0
    private var motionStarted = false
    private var scoringLocked = false

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.05, green: 0.05, blue: 0.07, alpha: 1.0)
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self
        scaleMode = .resizeFill

        scoreHaptic.prepare()
        specialHaptic.prepare()
        wallHaptic.prepare()

        rebuildScene()
        configureAudio()
        startMotionUpdates()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard oldSize != size, size != .zero else { return }
        rebuildScene()
    }

    /// Single entry point for (re)building the board. Always clears first, so
    /// it's safe to call repeatedly without orphaning nodes.
    private func rebuildScene() {
        removeAllChildren()
        ball = nil
        floorNode = nil
        targets = []
        buildBox()
        buildBall()
        if challengeActive { spawnTargets() }
    }

    override func update(_ currentTime: TimeInterval) {
        guard let ballNode = ball, let body = ballNode.physicsBody else { return }

        let speed = sqrt(body.velocity.dx * body.velocity.dx + body.velocity.dy * body.velocity.dy)
        rollingSound.update(speed: speed)

        guard challengeActive, !scoringLocked, !targets.isEmpty else { return }
        let r = currentKind.radius
        if let hit = targets.first(where: { $0.contains(ballPosition: ballNode.position, ballRadius: r) }) {
            registerScore(on: hit)
        }
    }

    // MARK: - Challenge control

    func startChallenge() {
        challengeActive = true
        scoringLocked = false
        forcedNextVariant = nil
        spawnedThisRun = 0
        recentreBall()
        spawnTargets()
    }

    func stopChallenge() {
        challengeActive = false
        scoringLocked = false
        forcedNextVariant = nil
        clearTargets()
    }

    private func clearTargets() {
        targets.forEach { $0.removeFromParent() }
        targets = []
        // Removing a node cancels its running actions, so the completion in
        // registerScore never fires. Without this reset, a target cleared during
        // that 0.16s window (timer expiring, ball switched) would leave scoring
        // locked for the rest of the run.
        scoringLocked = false
    }

    private func registerScore(on hit: TargetNode) {
        scoringLocked = true
        let variant = hit.variant

        if variant.isSpecial {
            specialHaptic.notificationOccurred(.success)
        } else {
            scoreHaptic.impactOccurred()
        }
        scoreSound.play(special: variant.isSpecial)
        onScore?(variant)

        // Collecting the Gold Rush target scatters its tokens next.
        if variant == .goldRush { forcedNextVariant = .goldToken }

        hit.playScoreEffect { [weak self, weak hit] in
            guard let self else { return }
            hit?.removeFromParent()
            self.targets.removeAll { $0 === hit || $0.parent == nil }

            // Batches with several targets stay on screen until all are taken.
            if self.targets.isEmpty {
                self.spawnTargets()
            }
            self.scoringLocked = false
        }
    }

    /// Rolls a variant for this court (or uses a forced one) and places its
    /// target(s) well away from the ball, so every point takes real steering.
    private func spawnTargets() {
        clearTargets()
        guard floorRect.width > 0 else { return }

        let variant = forcedNextVariant
            ?? TargetVariant.random(for: currentKind, isFirstOfRun: spawnedThisRun == 0)
        forcedNextVariant = nil
        spawnedThisRun += 1

        for _ in 0..<variant.spawnCount {
            let node = TargetNode(kind: currentKind, variant: variant)
            guard let pos = placement(for: node.radius) else { continue }
            node.position = pos
            node.setScale(0.2)
            node.alpha = 0
            addChild(node)
            node.run(.group([
                .scale(to: 1.0, duration: 0.22),
                .fadeIn(withDuration: 0.22)
            ]))
            targets.append(node)
        }
    }

    /// Picks a genuinely random spot for a target, subject to two rules: it must
    /// be far enough from the ball to require steering, and far enough from any
    /// target already placed that a batch doesn't overlap.
    ///
    /// An earlier version chose the candidate FURTHEST from the ball, which looked
    /// reasonable but wasn't: on a tall portrait court the furthest points from
    /// the centre are always the top and bottom edges, so targets clustered there
    /// every time. Rejection sampling gives a flat distribution across the floor.
    private func placement(for radius: CGFloat) -> CGPoint? {
        // The ball's centre can never get closer to the court edge than the wall
        // inset plus its own radius. Targets must sit inside that same region or
        // they're physically uncollectable.
        let ballReach = 6 + currentKind.radius + 2
        let inset = max(ballReach, radius * 0.5)
        let usable = floorRect.insetBy(dx: inset, dy: inset)
        guard usable.width > 0, usable.height > 0 else { return nil }

        let ballPos = ball?.position ?? CGPoint(x: floorRect.midX, y: floorRect.midY)

        // Scaled off the narrow axis so the rule behaves the same on any screen.
        // 0.35 asks for a real tilt to reach the target without carving a dead
        // zone through the middle of the court -- higher values push spawns out
        // toward the ends, which is the effect we were trying to get rid of.
        let shortSide = min(usable.width, usable.height)
        let idealFromBall = shortSide * 0.35
        let idealFromPeers = radius * 2.6

        func randomPoint() -> CGPoint {
            CGPoint(x: usable.minX + CGFloat.random(in: 0...usable.width),
                    y: usable.minY + CGFloat.random(in: 0...usable.height))
        }

        func peerClearance(_ p: CGPoint) -> CGFloat {
            targets.map { hypot(p.x - $0.position.x, p.y - $0.position.y) }.min() ?? .greatestFiniteMagnitude
        }

        // Three passes, each accepting a looser spacing than the last, so a
        // crowded court still gets a valid answer instead of falling back to
        // something predictable.
        for relaxation in [1.0, 0.7, 0.45] as [CGFloat] {
            let minBall = idealFromBall * relaxation
            let minPeer = idealFromPeers * relaxation
            for _ in 0..<24 {
                let candidate = randomPoint()
                guard hypot(candidate.x - ballPos.x, candidate.y - ballPos.y) >= minBall else { continue }
                guard peerClearance(candidate) >= minPeer else { continue }
                return candidate
            }
        }

        // Last resort: whichever of a handful of random points is least crowded.
        // Still random, just no longer guaranteeing the spacing.
        return (0..<10).map { _ in randomPoint() }
            .max { peerClearance($0) < peerClearance($1) } ?? randomPoint()
    }

    private func recentreBall() {
        guard let ball else { return }
        ball.physicsBody?.velocity = .zero
        ball.physicsBody?.angularVelocity = 0
        ball.position = CGPoint(x: floorRect.midX, y: floorRect.midY)
    }

    /// Called by the SwiftUI switch button.
    func switchTo(_ kind: BallKind) {
        guard kind != currentKind else { return }
        currentKind = kind

        floorNode?.fillTexture = CourtTextureFactory.texture(for: currentKind, size: floorRect.size)

        for node in children where node.name == "ball" { node.removeFromParent() }
        ball = nil
        buildBall()
        configureAudio()

        forcedNextVariant = nil
        if challengeActive { spawnTargets() }
    }

    // MARK: - Box + court
    private func buildBox() {
        let margin: CGFloat = 6
        let outerRect = CGRect(x: margin, y: margin,
                                width: size.width - margin * 2,
                                height: size.height - margin * 2)
        guard outerRect.width > 40, outerRect.height > 40 else { return }

        let ringCount = 4
        let ringStep: CGFloat = 3
        for i in 0..<ringCount {
            let inset = CGFloat(i) * ringStep
            let rect = outerRect.insetBy(dx: inset, dy: inset)
            let t = CGFloat(i) / CGFloat(ringCount - 1)
            let shade = 0.22 + 0.30 * t
            let node = SKShapeNode(rect: rect, cornerRadius: max(2, 16 - CGFloat(i) * 2))
            node.fillColor = SKColor(red: shade, green: shade, blue: shade * 1.05, alpha: 1.0)
            node.strokeColor = SKColor(white: 0, alpha: 0.15)
            node.lineWidth = 1
            node.zPosition = CGFloat(i)
            node.name = "boxRing"
            addChild(node)
        }

        let floorInset = CGFloat(ringCount) * ringStep
        floorRect = outerRect.insetBy(dx: floorInset, dy: floorInset)
        let floor = SKShapeNode(rect: floorRect, cornerRadius: 8)
        floor.fillTexture = CourtTextureFactory.texture(for: currentKind, size: floorRect.size)
        floor.fillColor = .white
        floor.strokeColor = .clear
        floor.zPosition = CGFloat(ringCount)
        floor.name = "court"
        addChild(floor)
        floorNode = floor

        // Fall back to the full scene bounds rather than returning early: a court
        // with no physics walls at all would let the ball roll off screen forever.
        var wallRect = floorRect.insetBy(dx: 6, dy: 6)
        if wallRect.width <= 10 || wallRect.height <= 10 {
            wallRect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
        }
        guard wallRect.width > 0, wallRect.height > 0 else { return }
        let wallBody = SKPhysicsBody(edgeLoopFrom: wallRect)
        wallBody.friction = 0.1
        wallBody.restitution = 0.5
        wallBody.categoryBitMask = wallCategory
        let wallNode = SKNode()
        wallNode.name = "walls"
        wallNode.physicsBody = wallBody
        addChild(wallNode)
    }

    // MARK: - Ball
    private func buildBall() {
        let kind = currentKind
        let radius = kind.radius
        let diameter = radius * 2
        let texture = BallTextureFactory.texture(for: kind, diameter: diameter)

        let sprite = SKSpriteNode(texture: texture, size: CGSize(width: diameter, height: diameter))
        sprite.zPosition = 100
        sprite.position = floorRect == .zero
            ? CGPoint(x: size.width / 2, y: size.height / 2)
            : CGPoint(x: floorRect.midX, y: floorRect.midY)
        sprite.name = "ball"

        let body = SKPhysicsBody(circleOfRadius: radius)
        body.restitution = kind.restitution
        body.friction = kind.friction
        body.linearDamping = kind.linearDamping
        body.angularDamping = 0.3
        body.allowsRotation = true
        body.categoryBitMask = ballCategory
        body.contactTestBitMask = wallCategory
        body.collisionBitMask = wallCategory
        sprite.physicsBody = body

        ball = sprite
        addChild(sprite)
    }

    private func configureAudio() {
        impactSound.configure(for: currentKind)
        rollingSound.configure(for: currentKind)
    }

    // MARK: - Backgrounding
    //
    // The scene is retained by SpriteView for the whole app lifetime, so `deinit`
    // effectively never runs. Without these, accelerometer updates and the audio
    // engines keep going after the player leaves the app -- a battery drain and a
    // common review complaint.

    /// Called when the app leaves the foreground.
    func suspendSystems() {
        motionManager.stopDeviceMotionUpdates()
        motionStarted = false
        physicsWorld.gravity = .zero
        rollingSound.suspend()
        impactSound.suspend()
        scoreSound.suspend()
    }

    /// Called when the app becomes active again.
    ///
    /// All three engines are restarted, not just the rolling loop. An audio
    /// interruption -- a phone call, Siri, another app taking exclusive audio --
    /// stops every AVAudioEngine and deactivates the session. Restarting only the
    /// loop left wall impacts and goal chimes permanently silent afterwards, until
    /// the app was force-quit.
    func resumeSystems() {
        rollingSound.resume()
        impactSound.resume()
        scoreSound.resume()
        startMotionUpdates()
    }

    // MARK: - Motion -> gravity
    private func startMotionUpdates() {
        guard !motionStarted, motionManager.isDeviceMotionAvailable else { return }
        motionStarted = true
        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.startDeviceMotionUpdates(using: .xArbitraryZVertical, to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            // The speed goal makes the court feel steeper for a few seconds.
            let boosted = self.speedBoostProvider?() ?? false
            let strength: CGFloat = boosted ? 17.0 : 9.8
            self.physicsWorld.gravity = CGVector(
                dx: CGFloat(motion.gravity.x) * strength,
                dy: CGFloat(motion.gravity.y) * strength
            )
        }
    }

    // MARK: - Collision sound
    func didBegin(_ contact: SKPhysicsContact) {
        guard let ballBody = ball?.physicsBody else { return }

        // Only the velocity component pointing INTO the wall counts as an impact.
        // Using total speed meant a ball rolling along an edge -- fast sideways,
        // barely moving into the wall -- retriggered the sound constantly, which
        // is what made sliding along the bottom sound broken.
        let n = contact.contactNormal
        let v = ballBody.velocity
        let normalSpeed = abs(v.dx * n.dx + v.dy * n.dy)

        guard normalSpeed > 95 else { return }

        let now = Date().timeIntervalSinceReferenceDate
        guard now - lastImpactTime > 0.10 else { return }
        lastImpactTime = now

        // Reaches full volume quickly and sits high even for soft taps -- the
        // rolling bed is continuous, so impacts need headroom above it to cut through.
        let volume = Float(min(1.0, normalSpeed / 220.0))
        impactSound.play(volume: max(0.70, volume))

        if normalSpeed > 240 {
            wallHaptic.impactOccurred(intensity: min(1.0, normalSpeed / 600))
        }
    }

    deinit {
        motionManager.stopDeviceMotionUpdates()
    }
}

// MARK: - Audio players

/// Shared setup for the small AVAudioEngine graphs below.
private func makeMonoFormat() -> AVAudioFormat? {
    AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)
}

private func activateAmbientSession() {
    let session = AVAudioSession.sharedInstance()
    // .ambient respects the silent switch and mixes with other audio, which is
    // the right behaviour for a casual game.
    try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
    try? session.setActive(true)
}

/// One-shot wall impact, regenerated per ball kind.
///
/// Uses a small pool of player nodes played round-robin. The previous single-node
/// version called stop() and scheduled with .interrupts on every hit, which cut
/// the tail off mid-waveform and produced an audible click during rapid bounces.
private final class ImpactSoundPlayer {
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextVoice = 0
    private let format: AVAudioFormat?
    private var buffer: AVAudioPCMBuffer?

    init() {
        activateAmbientSession()
        format = makeMonoFormat()
        for _ in 0..<4 {
            let node = AVAudioPlayerNode()
            engine.attach(node)
            if let format { engine.connect(node, to: engine.mainMixerNode, format: format) }
            players.append(node)
        }
        try? engine.start()
    }

    func configure(for kind: BallKind) {
        guard let format else { return }
        buffer = BallAudioFactory.impactBuffer(for: kind, format: format)
    }

    func suspend() {
        players.forEach { $0.stop() }
        engine.pause()
    }

    func resume() {
        guard !engine.isRunning else { return }
        // The session is deactivated by an interruption, so claim it again before
        // restarting -- starting the engine alone leaves it producing no output.
        activateAmbientSession()
        try? engine.start()
    }

    func play(volume: Float) {
        // Self-healing: an interruption can stop the engine without the app ever
        // reaching the background, so never assume resume() has run.
        if !engine.isRunning { resume() }
        guard let buffer, engine.isRunning, !players.isEmpty else { return }
        let node = players[nextVoice]
        nextVoice = (nextVoice + 1) % players.count
        node.volume = volume
        // No .interrupts: each voice is allowed to ring out on its own.
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying { node.play() }
    }
}

/// Goal chimes -- a short two-note blip for ordinary targets, a brighter
/// four-note arpeggio for specials.
private final class ScoreSoundPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var normalBuffer: AVAudioPCMBuffer?
    private var specialBuffer: AVAudioPCMBuffer?

    init() {
        activateAmbientSession()
        engine.attach(player)
        guard let format = makeMonoFormat() else { return }
        engine.connect(player, to: engine.mainMixerNode, format: format)
        normalBuffer = BallAudioFactory.scoreBuffer(special: false, format: format)
        specialBuffer = BallAudioFactory.scoreBuffer(special: true, format: format)
        try? engine.start()
    }

    func suspend() {
        player.stop()
        engine.pause()
    }

    func resume() {
        guard !engine.isRunning else { return }
        activateAmbientSession()
        try? engine.start()
    }

    func play(special: Bool) {
        if !engine.isRunning { resume() }
        guard engine.isRunning, let buffer = special ? specialBuffer : normalBuffer else { return }
        player.stop()
        player.volume = special ? 0.9 : 0.7
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()
    }
}

/// Seamless rolling loop whose level and pitch track the ball's speed.
private final class RollingSoundPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let varispeed = AVAudioUnitVarispeed()
    private let lowPass = AVAudioUnitEQ(numberOfBands: 1)
    private let format: AVAudioFormat?
    private var currentVolume: Float = 0
    private var currentRate: Float = 1.0
    private var currentCutoff: Float = 900
    /// Kept so the loop can be rescheduled after the engine is paused and resumed.
    private var lastBuffer: AVAudioPCMBuffer?

    init() {
        activateAmbientSession()
        engine.attach(player)
        engine.attach(varispeed)
        engine.attach(lowPass)

        // A gentle low-pass that opens up as the ball speeds up. Without this the
        // loop sounds equally bright whether creeping or racing, which is what
        // made the old version feel detached from the motion.
        let band = lowPass.bands[0]
        band.filterType = .lowPass
        band.frequency = currentCutoff
        band.bypass = false
        lowPass.globalGain = 0

        format = makeMonoFormat()
        if let format {
            engine.connect(player, to: varispeed, format: format)
            engine.connect(varispeed, to: lowPass, format: format)
            engine.connect(lowPass, to: engine.mainMixerNode, format: format)
        }
        try? engine.start()
        player.volume = 0
    }

    func configure(for kind: BallKind) {
        guard let format,
              let buffer = BallAudioFactory.rollBuffer(for: kind, format: format) else { return }
        lastBuffer = buffer
        // The engine can be paused here if the ball was switched while the app was
        // in the background, so make sure it's running before scheduling.
        if !engine.isRunning { try? engine.start() }
        guard engine.isRunning else { return }
        player.stop()
        player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
        player.volume = currentVolume
        player.play()
    }

    /// Call every frame with the ball's current speed (points/sec).
    /// Silences and stops the engine when the app backgrounds.
    func suspend() {
        currentVolume = 0
        player.volume = 0
        player.stop()
        engine.pause()
    }

    /// Restarts the engine and reschedules the current loop.
    func resume() {
        guard !engine.isRunning else { return }
        activateAmbientSession()
        try? engine.start()
        if let buffer = lastBuffer, engine.isRunning {
            player.scheduleBuffer(buffer, at: nil, options: .loops, completionHandler: nil)
            player.volume = 0
            player.play()
        }
    }

    func update(speed: CGFloat) {
        guard engine.isRunning else { return }
        let normalized = Float(min(1.0, Double(speed) / 520.0))

        // Smoothing constants are deliberately slow: abrupt jumps in level or
        // pitch are what made the previous version sound incoherent.
        // Level pulled back so wall impacts have room to cut through it.
        let targetVolume = normalized * 0.38
        currentVolume += (targetVolume - currentVolume) * 0.08

        let targetRate = 0.92 + normalized * 0.42     // narrower range = less warble
        currentRate += (targetRate - currentRate) * 0.06

        let targetCutoff = 420 + normalized * 3200
        currentCutoff += (targetCutoff - currentCutoff) * 0.07

        player.volume = currentVolume
        varispeed.rate = currentRate
        lowPass.bands[0].frequency = currentCutoff
    }
}
