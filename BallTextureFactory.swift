import SpriteKit
import UIKit

/// Procedurally draws every ball skin -- no image assets needed.
enum BallTextureFactory {

    static func texture(for kind: BallKind, diameter: CGFloat) -> SKTexture {
        switch kind {
        case .basketball: return basketball(diameter: diameter)
        case .soccer: return soccer(diameter: diameter)
        case .bowling: return bowling(diameter: diameter)
        case .tennis: return tennis(diameter: diameter)
        case .curling: return curling(diameter: diameter)
        case .custom: return brucyGaoBall(diameter: diameter)
        }
    }

    /// Opaque shaded sphere fill -- used as the BASE layer, before any pattern.
    private static func sphereShading(_ cg: CGContext, diameter: CGFloat, base: (CGFloat, CGFloat, CGFloat)) {
        let colors = [
            UIColor(red: min(1, base.0 + 0.35), green: min(1, base.1 + 0.35), blue: min(1, base.2 + 0.35), alpha: 1).cgColor,
            UIColor(red: base.0, green: base.1, blue: base.2, alpha: 1).cgColor,
            UIColor(red: base.0 * 0.55, green: base.1 * 0.55, blue: base.2 * 0.55, alpha: 1).cgColor,
            UIColor(red: base.0 * 0.22, green: base.1 * 0.22, blue: base.2 * 0.22, alpha: 1).cgColor
        ] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                         locations: [0.0, 0.35, 0.7, 1.0]) else { return }
        let highlight = CGPoint(x: diameter * 0.36, y: diameter * 0.30)
        let center = CGPoint(x: diameter * 0.5, y: diameter * 0.5)
        cg.drawRadialGradient(gradient, startCenter: highlight, startRadius: 0,
                               endCenter: center, endRadius: diameter * 0.7, options: [.drawsAfterEndLocation])
    }

    /// TRANSPARENT curvature shading -- drawn ON TOP of a pattern to make it read as
    /// a sphere without hiding the pattern underneath (what the soccer ball needs).
    private static func shadeOverlay(_ cg: CGContext, diameter: CGFloat, strength: CGFloat = 0.55) {
        let colors = [
            UIColor(white: 1, alpha: 0.28).cgColor,
            UIColor.clear.cgColor,
            UIColor(white: 0, alpha: strength * 0.45).cgColor,
            UIColor(white: 0, alpha: strength).cgColor
        ] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors,
                                         locations: [0.0, 0.30, 0.75, 1.0]) else { return }
        let highlight = CGPoint(x: diameter * 0.36, y: diameter * 0.30)
        let center = CGPoint(x: diameter * 0.5, y: diameter * 0.5)
        cg.drawRadialGradient(gradient, startCenter: highlight, startRadius: 0,
                               endCenter: center, endRadius: diameter * 0.72, options: [.drawsAfterEndLocation])
    }

    private static func specularAndRim(_ cg: CGContext, diameter: CGFloat, rect: CGRect, rimAlpha: CGFloat = 0.4) {
        let specRect = CGRect(x: diameter * 0.27, y: diameter * 0.21, width: diameter * 0.16, height: diameter * 0.11)
        UIColor(white: 1.0, alpha: 0.55).setFill()
        UIBezierPath(ovalIn: specRect).fill()

        let rim = UIBezierPath(ovalIn: rect.insetBy(dx: 0.75, dy: 0.75))
        UIColor(white: 0, alpha: rimAlpha).setStroke()
        rim.lineWidth = 1.3
        rim.stroke()
    }

    /// Regular pentagon. `pointingAt` aims one vertex along that angle (radians),
    /// so outer panels can be oriented outward from the ball's center.
    private static func pentagonPath(center: CGPoint, radius: CGFloat, pointingAt angle: CGFloat) -> UIBezierPath {
        let path = UIBezierPath()
        for i in 0..<5 {
            let a = angle + CGFloat(i) * (2 * .pi / 5)
            let p = CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        path.close()
        return path
    }

    // MARK: - Basketball
    private static func basketball(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            sphereShading(cg, diameter: diameter, base: (0.80, 0.35, 0.08))

            for i in 0..<420 {
                let a = pseudoRandom(Double(i) * 3.1), b = pseudoRandom(Double(i) * 8.7 + 2)
                let r = (diameter / 2) * sqrt(Double(a))
                let theta = Double(b) * 2 * .pi
                let px = diameter / 2 + CGFloat(r * cos(theta))
                let py = diameter / 2 + CGFloat(r * sin(theta))
                UIColor(white: 0, alpha: 0.10).setFill()
                let s: CGFloat = 0.7 + pseudoRandom(Double(i) * 1.9) * 0.5
                UIBezierPath(ovalIn: CGRect(x: px - s / 2, y: py - s / 2, width: s, height: s)).fill()
            }

            let mid = diameter / 2
            let seam = UIBezierPath()
            seam.move(to: CGPoint(x: mid, y: 0)); seam.addLine(to: CGPoint(x: mid, y: diameter))
            seam.move(to: CGPoint(x: 0, y: mid)); seam.addLine(to: CGPoint(x: diameter, y: mid))
            UIColor(white: 0.05, alpha: 0.9).setStroke()
            seam.lineWidth = diameter * 0.035
            seam.stroke()

            for sign: CGFloat in [-1, 1] {
                let curve = UIBezierPath()
                curve.move(to: CGPoint(x: mid + sign * mid * 0.02, y: 0))
                curve.addCurve(to: CGPoint(x: mid + sign * mid * 0.02, y: diameter),
                                controlPoint1: CGPoint(x: mid + sign * mid * 0.95, y: diameter * 0.33),
                                controlPoint2: CGPoint(x: mid + sign * mid * 0.95, y: diameter * 0.67))
                UIColor(white: 0.05, alpha: 0.9).setStroke()
                curve.lineWidth = diameter * 0.03
                curve.stroke()
            }

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.5)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }

    // MARK: - Soccer ball (classic truncated-icosahedron look, viewed from above)
    private static func soccer(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            // White leather base.
            UIColor(white: 0.95, alpha: 1).setFill()
            cg.fill(rect)

            let center = CGPoint(x: diameter / 2, y: diameter / 2)
            let centerPentR = diameter * 0.17
            let ringRadius = diameter * 0.375
            let outerPentR = diameter * 0.145
            let black = UIColor(white: 0.09, alpha: 1)
            let seamColor = UIColor(white: 0.35, alpha: 0.75)

            // Seams radiating out between the outer black panels (the hexagon edges).
            seamColor.setStroke()
            for i in 0..<5 {
                let angle = -CGFloat.pi / 2 + CGFloat(i) * (2 * .pi / 5) + (.pi / 5)
                let seam = UIBezierPath()
                seam.move(to: CGPoint(x: center.x + cos(angle) * centerPentR * 0.95,
                                      y: center.y + sin(angle) * centerPentR * 0.95))
                seam.addLine(to: CGPoint(x: center.x + cos(angle) * diameter * 0.6,
                                         y: center.y + sin(angle) * diameter * 0.6))
                seam.lineWidth = diameter * 0.018
                seam.stroke()
            }

            // Seams from the center pentagon's vertices to each outer panel.
            for i in 0..<5 {
                let angle = -CGFloat.pi / 2 + CGFloat(i) * (2 * .pi / 5)
                let seam = UIBezierPath()
                seam.move(to: CGPoint(x: center.x + cos(angle) * centerPentR,
                                      y: center.y + sin(angle) * centerPentR))
                seam.addLine(to: CGPoint(x: center.x + cos(angle) * (ringRadius - outerPentR * 0.8),
                                         y: center.y + sin(angle) * (ringRadius - outerPentR * 0.8)))
                seam.lineWidth = diameter * 0.018
                seam.stroke()
            }

            // Center black pentagon.
            black.setFill()
            pentagonPath(center: center, radius: centerPentR, pointingAt: -.pi / 2).fill()

            // Five black pentagons ringed around it, each pointing outward.
            for i in 0..<5 {
                let angle = -CGFloat.pi / 2 + CGFloat(i) * (2 * .pi / 5)
                let p = CGPoint(x: center.x + cos(angle) * ringRadius,
                                y: center.y + sin(angle) * ringRadius)
                pentagonPath(center: p, radius: outerPentR, pointingAt: angle).fill()
            }

            // Transparent curvature shading so panels stay visible.
            shadeOverlay(cg, diameter: diameter, strength: 0.5)

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.45)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }

    // MARK: - Bowling ball
    private static func bowling(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            sphereShading(cg, diameter: diameter, base: (0.18, 0.08, 0.30))

            for i in 0..<10 {
                let a = pseudoRandom(Double(i) * 4.4), b = pseudoRandom(Double(i) * 6.6 + 1)
                let cx = diameter * (0.2 + a * 0.6)
                let cy = diameter * (0.2 + b * 0.6)
                let r = diameter * (0.12 + pseudoRandom(Double(i) * 9.9) * 0.16)
                let hue = pseudoRandom(Double(i) * 2.2)
                UIColor(red: 0.35 + hue * 0.3, green: 0.1, blue: 0.5 - hue * 0.2, alpha: 0.18).setFill()
                UIBezierPath(ovalIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)).fill()
            }

            let holeCenter = CGPoint(x: diameter * 0.62, y: diameter * 0.42)
            let offsets: [CGPoint] = [CGPoint(x: -diameter * 0.09, y: -diameter * 0.02),
                                       CGPoint(x: diameter * 0.06, y: diameter * 0.05),
                                       CGPoint(x: diameter * 0.10, y: -diameter * 0.07)]
            for o in offsets {
                let holeRect = CGRect(x: holeCenter.x + o.x - diameter * 0.045, y: holeCenter.y + o.y - diameter * 0.045,
                                       width: diameter * 0.09, height: diameter * 0.09)
                UIColor(white: 0.02, alpha: 0.95).setFill()
                UIBezierPath(ovalIn: holeRect).fill()
                UIColor(white: 1, alpha: 0.15).setStroke()
                let ring = UIBezierPath(ovalIn: holeRect.insetBy(dx: -1, dy: -1))
                ring.lineWidth = 1
                ring.stroke()
            }

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.55)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }

    // MARK: - Tennis ball
    private static func tennis(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            sphereShading(cg, diameter: diameter, base: (0.72, 0.92, 0.18))

            for i in 0..<500 {
                let a = pseudoRandom(Double(i) * 3.3), b = pseudoRandom(Double(i) * 7.7 + 3)
                let r = (diameter / 2) * sqrt(Double(a))
                let theta = Double(b) * 2 * .pi
                let px = diameter / 2 + CGFloat(r * cos(theta))
                let py = diameter / 2 + CGFloat(r * sin(theta))
                let light = pseudoRandom(Double(i) * 5.1) > 0.5
                (light ? UIColor(white: 1, alpha: 0.10) : UIColor(white: 0, alpha: 0.08)).setFill()
                let s: CGFloat = 0.8 + pseudoRandom(Double(i) * 1.4) * 0.9
                UIBezierPath(ovalIn: CGRect(x: px - s / 2, y: py - s / 2, width: s, height: s)).fill()
            }

            let seam = UIBezierPath()
            seam.move(to: CGPoint(x: diameter * 0.02, y: diameter * 0.32))
            seam.addCurve(to: CGPoint(x: diameter * 0.98, y: diameter * 0.68),
                          controlPoint1: CGPoint(x: diameter * 0.35, y: diameter * -0.05),
                          controlPoint2: CGPoint(x: diameter * 0.65, y: diameter * 1.05))
            seam.move(to: CGPoint(x: diameter * 0.02, y: diameter * 0.68))
            seam.addCurve(to: CGPoint(x: diameter * 0.98, y: diameter * 0.32),
                          controlPoint1: CGPoint(x: diameter * 0.35, y: diameter * 1.05),
                          controlPoint2: CGPoint(x: diameter * 0.65, y: diameter * -0.05))
            UIColor(white: 0.98, alpha: 0.85).setStroke()
            seam.lineWidth = diameter * 0.045
            seam.stroke()

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.35)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }

    // MARK: - Curling stone
    private static func curling(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            sphereShading(cg, diameter: diameter, base: (0.42, 0.44, 0.46))

            for i in 0..<350 {
                let a = pseudoRandom(Double(i) * 2.9), b = pseudoRandom(Double(i) * 5.5 + 4)
                let r = (diameter / 2) * sqrt(Double(a))
                let theta = Double(b) * 2 * .pi
                let px = diameter / 2 + CGFloat(r * cos(theta))
                let py = diameter / 2 + CGFloat(r * sin(theta))
                UIColor(white: pseudoRandom(Double(i) * 9.1) > 0.5 ? 0.7 : 0.15, alpha: 0.12).setFill()
                let s: CGFloat = 0.6 + pseudoRandom(Double(i) * 1.6) * 0.7
                UIBezierPath(ovalIn: CGRect(x: px - s / 2, y: py - s / 2, width: s, height: s)).fill()
            }

            let handle = UIBezierPath()
            let hw = diameter * 0.14
            handle.move(to: CGPoint(x: diameter * 0.5 - hw, y: diameter * 0.30))
            handle.addLine(to: CGPoint(x: diameter * 0.5 + hw, y: diameter * 0.30))
            handle.addLine(to: CGPoint(x: diameter * 0.5 + hw * 0.5, y: diameter * 0.70))
            handle.addLine(to: CGPoint(x: diameter * 0.5 - hw * 0.5, y: diameter * 0.70))
            handle.close()
            UIColor(red: 0.75, green: 0.08, blue: 0.08, alpha: 0.95).setFill()
            handle.fill()

            let bolt = CGRect(x: diameter * 0.5 - diameter * 0.035, y: diameter * 0.47,
                               width: diameter * 0.07, height: diameter * 0.07)
            UIColor(white: 0.85, alpha: 1).setFill()
            UIBezierPath(ovalIn: bolt).fill()

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.5)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }

    // MARK: - Custom "Bruce Gao" signature ball
    private static func brucyGaoBall(diameter: CGFloat) -> SKTexture {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: diameter, height: diameter))
        let image = renderer.image { ctx in
            let rect = CGRect(x: 0, y: 0, width: diameter, height: diameter)
            let cg = ctx.cgContext
            cg.saveGState()
            UIBezierPath(ovalIn: rect).addClip()

            sphereShading(cg, diameter: diameter, base: (0.06, 0.06, 0.07))

            let gold = UIColor(red: 0.85, green: 0.68, blue: 0.25, alpha: 0.95)

            for t: CGFloat in [0.36, 0.64] {
                let ringRect = rect.insetBy(dx: 2, dy: diameter * t)
                gold.setStroke()
                let ring = UIBezierPath(ovalIn: ringRect)
                ring.lineWidth = diameter * 0.02
                ring.stroke()
            }
            gold.setStroke()
            let vRing = UIBezierPath(ovalIn: rect.insetBy(dx: diameter * 0.30, dy: 1))
            vRing.lineWidth = diameter * 0.02
            vRing.stroke()

            let badgeRadius = diameter * 0.22
            let badgeCenter = CGPoint(x: diameter * 0.5, y: diameter * 0.5)
            gold.setFill()
            UIBezierPath(ovalIn: CGRect(x: badgeCenter.x - badgeRadius, y: badgeCenter.y - badgeRadius,
                                         width: badgeRadius * 2, height: badgeRadius * 2)).fill()
            UIColor(white: 0.05, alpha: 1).setFill()
            let innerR = badgeRadius * 0.82
            UIBezierPath(ovalIn: CGRect(x: badgeCenter.x - innerR, y: badgeCenter.y - innerR,
                                        width: innerR * 2, height: innerR * 2)).fill()

            let text = "BG" as NSString
            let font = UIFont(name: "AvenirNext-Bold", size: badgeRadius * 0.9) ?? UIFont.boldSystemFont(ofSize: badgeRadius * 0.9)
            let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: gold]
            let textSize = text.size(withAttributes: attrs)
            text.draw(at: CGPoint(x: badgeCenter.x - textSize.width / 2, y: badgeCenter.y - textSize.height / 2), withAttributes: attrs)

            specularAndRim(cg, diameter: diameter, rect: rect, rimAlpha: 0.6)
            cg.restoreGState()
        }
        return SKTexture(image: image)
    }
}
