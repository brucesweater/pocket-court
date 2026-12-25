import SpriteKit

/// A goal zone the player steers the ball into during a challenge run.
/// Styling comes from the court (`kind`) plus the special type (`variant`).
final class TargetNode: SKNode {

    let radius: CGFloat
    let variant: TargetVariant
    private let kind: BallKind
    private var halo: SKShapeNode?

    init(kind: BallKind, variant: TargetVariant) {
        self.kind = kind
        self.variant = variant
        let base = max(38, kind.radius * 1.35)
        self.radius = base * variant.radiusScale
        super.init()
        name = "target"
        zPosition = 50           // above the court, below the ball
        build()
        startPulsing()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// True when the ball overlaps the scoring area.
    ///
    /// The ball's radius is part of the test on purpose. Judging by the ball's
    /// centre alone made large targets near the walls impossible to collect --
    /// the ball would be visibly sitting on the target while its centre stayed
    /// outside the threshold.
    func contains(ballPosition: CGPoint, ballRadius: CGFloat) -> Bool {
        let dx = ballPosition.x - position.x
        let dy = ballPosition.y - position.y
        let distance = (dx * dx + dy * dy).squareRoot()
        return distance < radius * 0.70 + ballRadius * 0.35
    }

    // MARK: - Appearance

    private func build() {
        let accent = variant.color(for: kind)

        let ring = SKShapeNode(circleOfRadius: radius)
        ring.strokeColor = accent
        ring.lineWidth = variant.isSpecial ? 5 : 4
        ring.fillColor = accent.withAlphaComponent(variant.isSpecial ? 0.20 : 0.14)
        addChild(ring)

        let inner = SKShapeNode(circleOfRadius: radius * 0.55)
        inner.strokeColor = accent.withAlphaComponent(0.8)
        inner.lineWidth = 2.5
        inner.fillColor = accent.withAlphaComponent(0.20)
        addChild(inner)

        if variant.badge == nil {
            let dot = SKShapeNode(circleOfRadius: radius * 0.16)
            dot.fillColor = accent
            dot.strokeColor = .clear
            addChild(dot)
        }

        addSportFlourish(accent: accent)
        addVariantMarking(accent: accent)

        if let badge = variant.badge {
            let label = SKLabelNode(text: badge)
            label.fontName = "AvenirNext-Bold"
            label.fontSize = radius * (variant == .goldRush ? 0.62 : 0.46)
            label.fontColor = accent
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .center
            label.zPosition = 3
            addChild(label)
        }

        let ha = SKShapeNode(circleOfRadius: radius)
        ha.strokeColor = accent.withAlphaComponent(0.55)
        ha.lineWidth = 3
        ha.fillColor = .clear
        addChild(ha)
        halo = ha
    }

    /// Court-native decoration, shown on ordinary targets.
    private func addSportFlourish(accent: SKColor) {
        guard variant == .normal || variant == .bigGoal else { return }

        switch kind {
        case .basketball:
            for i in 0..<8 {
                let angle = CGFloat(i) * (.pi / 4)
                let tick = SKShapeNode(rectOf: CGSize(width: 2, height: radius * 0.3))
                tick.fillColor = accent.withAlphaComponent(0.7)
                tick.strokeColor = .clear
                tick.position = CGPoint(x: cos(angle) * radius * 0.78, y: sin(angle) * radius * 0.78)
                tick.zRotation = angle + .pi / 2
                addChild(tick)
            }
        case .bowling:
            let offsets = [CGPoint(x: 0, y: radius * 0.34),
                           CGPoint(x: -radius * 0.28, y: -radius * 0.16),
                           CGPoint(x: radius * 0.28, y: -radius * 0.16)]
            for o in offsets {
                let pin = SKShapeNode(circleOfRadius: radius * 0.11)
                pin.fillColor = .white
                pin.strokeColor = accent
                pin.lineWidth = 1.5
                pin.position = o
                addChild(pin)
            }
        case .curling:
            let cross = SKShapeNode()
            let path = CGMutablePath()
            path.move(to: CGPoint(x: -radius * 0.8, y: 0))
            path.addLine(to: CGPoint(x: radius * 0.8, y: 0))
            path.move(to: CGPoint(x: 0, y: -radius * 0.8))
            path.addLine(to: CGPoint(x: 0, y: radius * 0.8))
            cross.path = path
            cross.strokeColor = accent.withAlphaComponent(0.5)
            cross.lineWidth = 1.5
            addChild(cross)
        case .soccer, .tennis:
            for sx: CGFloat in [-1, 1] {
                for sy: CGFloat in [-1, 1] {
                    let bracket = SKShapeNode()
                    let p = CGMutablePath()
                    let r = radius * 0.92
                    p.move(to: CGPoint(x: sx * r, y: sy * r * 0.55))
                    p.addLine(to: CGPoint(x: sx * r, y: sy * r))
                    p.addLine(to: CGPoint(x: sx * r * 0.55, y: sy * r))
                    bracket.path = p
                    bracket.strokeColor = accent
                    bracket.lineWidth = 3
                    bracket.lineCap = .round
                    addChild(bracket)
                }
            }
        case .custom:
            for i in 0..<12 {
                let angle = CGFloat(i) * (.pi / 6)
                let ray = SKShapeNode(rectOf: CGSize(width: 1.5, height: radius * 0.22))
                ray.fillColor = accent.withAlphaComponent(0.65)
                ray.strokeColor = .clear
                ray.position = CGPoint(x: cos(angle) * radius * 0.82, y: sin(angle) * radius * 0.82)
                ray.zRotation = angle + .pi / 2
                addChild(ray)
            }
        }
    }

    /// Extra marking unique to each special, so they're distinguishable at a
    /// glance even before reading the badge.
    private func addVariantMarking(accent: SKColor) {
        switch variant {
        case .speedGoal:
            for i in 0..<3 {
                let chevron = SKShapeNode()
                let p = CGMutablePath()
                let x = -radius * 0.5 + CGFloat(i) * radius * 0.34
                p.move(to: CGPoint(x: x, y: radius * 0.30))
                p.addLine(to: CGPoint(x: x + radius * 0.20, y: 0))
                p.addLine(to: CGPoint(x: x, y: -radius * 0.30))
                chevron.path = p
                chevron.strokeColor = accent.withAlphaComponent(0.35 + CGFloat(i) * 0.2)
                chevron.lineWidth = 3
                chevron.lineCap = .round
                chevron.zPosition = 1
                addChild(chevron)
            }

        case .timeGoal:
            for i in 0..<12 {
                let angle = CGFloat(i) * (.pi / 6)
                let tick = SKShapeNode(rectOf: CGSize(width: 1.5, height: radius * 0.14))
                tick.fillColor = accent.withAlphaComponent(0.6)
                tick.strokeColor = .clear
                tick.position = CGPoint(x: cos(angle) * radius * 0.86, y: sin(angle) * radius * 0.86)
                tick.zRotation = angle + .pi / 2
                addChild(tick)
            }

        case .goldRush:
            // The showpiece: a counter-rotating double starburst with an
            // expanding shockwave ring, so it's unmistakable on the court.
            for (index, count) in [(0, 8), (1, 6)] {
                let burst = SKNode()
                for i in 0..<count {
                    let angle = CGFloat(i) * (.pi * 2 / CGFloat(count))
                    let ray = SKShapeNode(rectOf: CGSize(width: 3, height: radius * (index == 0 ? 0.62 : 0.40)))
                    ray.fillColor = accent.withAlphaComponent(index == 0 ? 0.55 : 0.35)
                    ray.strokeColor = .clear
                    ray.position = CGPoint(x: cos(angle) * radius * 0.66, y: sin(angle) * radius * 0.66)
                    ray.zRotation = angle + .pi / 2
                    burst.addChild(ray)
                }
                addChild(burst)
                let dir: CGFloat = index == 0 ? 1 : -1
                burst.run(.repeatForever(.rotate(byAngle: .pi * 2 * dir, duration: index == 0 ? 5 : 8)))
            }

            let shock = SKShapeNode(circleOfRadius: radius * 0.5)
            shock.strokeColor = accent
            shock.lineWidth = 2.5
            shock.fillColor = .clear
            addChild(shock)
            shock.run(.repeatForever(.sequence([
                .group([.scale(to: 2.0, duration: 1.1), .fadeOut(withDuration: 1.1)]),
                .group([.scale(to: 1.0, duration: 0), .fadeAlpha(to: 0.9, duration: 0)])
            ])))

        case .goldToken:
            // Small gold coin -- reads as loot, not as a normal target.
            let coin = SKShapeNode(circleOfRadius: radius * 0.42)
            coin.fillColor = accent.withAlphaComponent(0.55)
            coin.strokeColor = accent
            coin.lineWidth = 2
            addChild(coin)
            // Pulse the coin, not the whole node. Running a forever-scale on self
            // fought with the spawn scale-in (and with playScoreEffect's timer),
            // which made coins stutter as they appeared.
            coin.run(.repeatForever(.sequence([
                .scale(to: 1.10, duration: 0.35),
                .scale(to: 1.0, duration: 0.35)
            ])))

        case .smallGoal, .bonusGoal:
            let tight = SKShapeNode(circleOfRadius: radius * 0.78)
            tight.strokeColor = accent.withAlphaComponent(0.7)
            tight.lineWidth = 1.5
            tight.fillColor = .clear
            addChild(tight)

        case .multiGoal:
            for i in 0..<3 {
                let angle = CGFloat(i) * (.pi * 2 / 3) - .pi / 2
                let dot = SKShapeNode(circleOfRadius: radius * 0.10)
                dot.fillColor = accent
                dot.strokeColor = .clear
                dot.position = CGPoint(x: cos(angle) * radius * 0.34, y: sin(angle) * radius * 0.34)
                addChild(dot)
            }

        case .normal, .bigGoal:
            break
        }
    }

    private func startPulsing() {
        guard let halo else { return }
        let beat: TimeInterval = variant.isSpecial ? 0.5 : 0.75
        let grow = SKAction.scale(to: variant.isSpecial ? 1.24 : 1.18, duration: beat)
        grow.timingMode = .easeInEaseOut
        let shrink = SKAction.scale(to: 1.0, duration: beat)
        shrink.timingMode = .easeInEaseOut
        let fadeOut = SKAction.fadeAlpha(to: 0.25, duration: beat)
        let fadeIn = SKAction.fadeAlpha(to: 0.85, duration: beat)
        halo.run(.repeatForever(.sequence([
            .group([grow, fadeOut]),
            .group([shrink, fadeIn])
        ])))
    }

    /// Plays when the ball reaches this target.
    func playScoreEffect(completion: @escaping () -> Void) {
        let accent = variant.color(for: kind)

        let burst = SKShapeNode(circleOfRadius: radius)
        burst.strokeColor = accent
        burst.lineWidth = 4
        burst.fillColor = accent.withAlphaComponent(0.35)
        burst.zPosition = 60
        addChild(burst)
        burst.run(.sequence([
            .group([.scale(to: 2.1, duration: 0.28), .fadeOut(withDuration: 0.28)]),
            .removeFromParent()
        ]))

        // Gold Rush gets a second, wider shockwave -- it's the big moment.
        if variant == .goldRush {
            let wave = SKShapeNode(circleOfRadius: radius)
            wave.strokeColor = accent
            wave.lineWidth = 6
            wave.fillColor = .clear
            wave.zPosition = 59
            addChild(wave)
            wave.run(.sequence([
                .group([.scale(to: 4.5, duration: 0.55), .fadeOut(withDuration: 0.55)]),
                .removeFromParent()
            ]))
        }

        if variant.isSpecial, let badge = variant.badge {
            let pop = SKLabelNode(text: badge)
            pop.fontName = "AvenirNext-Bold"
            pop.fontSize = radius * 0.7
            pop.fontColor = accent
            pop.verticalAlignmentMode = .center
            pop.zPosition = 70
            addChild(pop)
            pop.run(.sequence([
                .group([.moveBy(x: 0, y: radius * 1.4, duration: 0.5),
                        .fadeOut(withDuration: 0.5),
                        .scale(to: 1.4, duration: 0.5)]),
                .removeFromParent()
            ]))
        }

        run(.sequence([.wait(forDuration: 0.16), .run(completion)]))
    }
}
