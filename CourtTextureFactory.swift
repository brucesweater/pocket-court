import SpriteKit
import UIKit

/// Procedurally draws every court/floor skin -- no image assets needed.
enum CourtTextureFactory {

    static func texture(for kind: BallKind, size: CGSize) -> SKTexture {
        let safe = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        switch kind {
        case .basketball: return basketballCourt(size: safe)
        case .soccer: return soccerPitch(size: safe)
        case .bowling: return bowlingLane(size: safe)
        case .tennis: return tennisCourt(size: safe)
        case .curling: return curlingSheet(size: safe)
        case .custom: return brucyGaoCourt(size: safe)
        }
    }

    // MARK: - Basketball court (full court -- mirrored markings at BOTH ends)
    private static func basketballCourt(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            UIColor(red: 0.80, green: 0.62, blue: 0.36, alpha: 1).setFill()
            cg.fill(rect)

            // Subtle plank lines.
            var x: CGFloat = 0
            while x < size.width {
                UIColor(white: 0, alpha: 0.05).setFill()
                cg.fill(CGRect(x: x, y: 0, width: 1, height: size.height))
                x += 26
            }

            let line = UIColor(red: 0.55, green: 0.15, blue: 0.12, alpha: 0.85)
            line.setStroke()
            let lw = size.width * 0.012
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            // Outer boundary.
            let border = UIBezierPath(rect: rect.insetBy(dx: lw * 2, dy: lw * 2))
            border.lineWidth = lw
            border.stroke()

            // Half-court line + center circle.
            let halfLine = UIBezierPath()
            halfLine.move(to: CGPoint(x: lw * 2, y: center.y))
            halfLine.addLine(to: CGPoint(x: size.width - lw * 2, y: center.y))
            halfLine.lineWidth = lw
            halfLine.stroke()

            let circleR = size.width * 0.16
            UIBezierPath(ovalIn: CGRect(x: center.x - circleR, y: center.y - circleR,
                                         width: circleR * 2, height: circleR * 2))
                .apply { $0.lineWidth = lw; $0.stroke() }

            // Draw one identical set of markings at each end.
            // `isBottom` flips every vertical measurement, so top and bottom match.
            let keyWidth = size.width * 0.34
            let keyHeight = size.height * 0.22

            for isBottom in [true, false] {
                let baselineY: CGFloat = isBottom ? size.height - lw * 2 : lw * 2
                let inward: CGFloat = isBottom ? -1 : 1   // direction from baseline toward center

                // Key / painted lane.
                let keyRect = CGRect(x: center.x - keyWidth / 2,
                                      y: isBottom ? baselineY - keyHeight : baselineY,
                                      width: keyWidth, height: keyHeight)
                UIBezierPath(rect: keyRect).apply { $0.lineWidth = lw; $0.stroke() }

                // Free-throw circle, centered on the key's inner edge.
                let ftY = baselineY + inward * keyHeight
                UIBezierPath(arcCenter: CGPoint(x: center.x, y: ftY),
                             radius: keyWidth * 0.42,
                             startAngle: 0, endAngle: .pi * 2, clockwise: true)
                    .apply { $0.lineWidth = lw; $0.stroke() }

                // Backboard + hoop right at the baseline.
                let boardWidth = keyWidth * 0.52
                let board = UIBezierPath()
                let boardY = baselineY + inward * size.height * 0.018
                board.move(to: CGPoint(x: center.x - boardWidth / 2, y: boardY))
                board.addLine(to: CGPoint(x: center.x + boardWidth / 2, y: boardY))
                board.lineWidth = lw * 1.4
                board.stroke()

                let hoopR = size.width * 0.032
                let hoopY = boardY + inward * hoopR * 1.6
                UIBezierPath(ovalIn: CGRect(x: center.x - hoopR, y: hoopY - hoopR,
                                             width: hoopR * 2, height: hoopR * 2))
                    .apply { $0.lineWidth = lw * 0.9; $0.stroke() }

                // Three-point arc: centered on the hoop, sweeping into the court.
                let arcRadius = size.width * 0.44
                let arc = UIBezierPath(arcCenter: CGPoint(x: center.x, y: hoopY),
                                        radius: arcRadius,
                                        startAngle: isBottom ? .pi : 0,
                                        endAngle: isBottom ? .pi * 2 : .pi,
                                        clockwise: true)
                arc.lineWidth = lw
                arc.stroke()

                // Straight sideline segments that meet the arc.
                for side: CGFloat in [-1, 1] {
                    let seg = UIBezierPath()
                    let sx = center.x + side * arcRadius
                    seg.move(to: CGPoint(x: sx, y: baselineY))
                    seg.addLine(to: CGPoint(x: sx, y: hoopY))
                    seg.lineWidth = lw
                    seg.stroke()
                }
            }
        }
    }

    // MARK: - Soccer pitch
    private static func soccerPitch(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            let stripeHeight = size.height / 10
            for i in 0..<10 {
                let shade: CGFloat = i % 2 == 0 ? 0.30 : 0.26
                UIColor(red: shade * 0.5, green: shade, blue: shade * 0.35, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: CGFloat(i) * stripeHeight, width: size.width, height: stripeHeight))
            }

            UIColor(white: 1, alpha: 0.85).setStroke()
            let lw = size.width * 0.012
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            let border = UIBezierPath(rect: rect.insetBy(dx: size.width * 0.04, dy: size.height * 0.04))
            border.lineWidth = lw; border.stroke()

            let halfLine = UIBezierPath()
            halfLine.move(to: CGPoint(x: size.width * 0.04, y: center.y))
            halfLine.addLine(to: CGPoint(x: size.width * 0.96, y: center.y))
            halfLine.lineWidth = lw; halfLine.stroke()

            let circleR = size.width * 0.14
            UIBezierPath(ovalIn: CGRect(x: center.x - circleR, y: center.y - circleR, width: circleR * 2, height: circleR * 2))
                .apply { $0.lineWidth = lw; $0.stroke() }

            // Center spot.
            UIColor(white: 1, alpha: 0.85).setFill()
            UIBezierPath(ovalIn: CGRect(x: center.x - 3, y: center.y - 3, width: 6, height: 6)).fill()

            // Penalty areas + goal boxes at both ends.
            let penaltyW = size.width * 0.52
            let penaltyH = size.height * 0.14
            let goalW = size.width * 0.26
            let goalH = size.height * 0.06

            for isBottom in [true, false] {
                let baselineY: CGFloat = isBottom ? size.height * 0.96 : size.height * 0.04
                let inward: CGFloat = isBottom ? -1 : 1

                UIBezierPath(rect: CGRect(x: center.x - penaltyW / 2,
                                           y: isBottom ? baselineY - penaltyH : baselineY,
                                           width: penaltyW, height: penaltyH))
                    .apply { $0.lineWidth = lw; $0.stroke() }

                UIBezierPath(rect: CGRect(x: center.x - goalW / 2,
                                           y: isBottom ? baselineY - goalH : baselineY,
                                           width: goalW, height: goalH))
                    .apply { $0.lineWidth = lw; $0.stroke() }

                // Penalty spot + arc.
                let spotY = baselineY + inward * penaltyH * 0.62
                UIColor(white: 1, alpha: 0.85).setFill()
                UIBezierPath(ovalIn: CGRect(x: center.x - 3, y: spotY - 3, width: 6, height: 6)).fill()

                UIColor(white: 1, alpha: 0.85).setStroke()
                let arcR = size.width * 0.13
                let arc = UIBezierPath(arcCenter: CGPoint(x: center.x, y: spotY),
                                        radius: arcR,
                                        startAngle: isBottom ? .pi : 0,
                                        endAngle: isBottom ? .pi * 2 : .pi,
                                        clockwise: true)
                arc.lineWidth = lw
                arc.stroke()
            }
        }
    }

    // MARK: - Bowling lane
    private static func bowlingLane(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            let gutterWidth = size.width * 0.12
            UIColor(red: 0.10, green: 0.09, blue: 0.11, alpha: 1).setFill()
            cg.fill(rect)

            UIColor(red: 0.86, green: 0.68, blue: 0.42, alpha: 1).setFill()
            let lane = CGRect(x: gutterWidth, y: 0, width: size.width - gutterWidth * 2, height: size.height)
            cg.fill(lane)

            var x = lane.minX
            while x < lane.maxX {
                UIColor(white: 0.4, alpha: 0.06).setFill()
                cg.fill(CGRect(x: x, y: 0, width: 1, height: size.height))
                x += 10
            }

            UIColor(red: 0.6, green: 0.1, blue: 0.1, alpha: 0.8).setFill()
            cg.fill(CGRect(x: lane.minX, y: size.height * 0.88, width: lane.width, height: size.height * 0.012))

            for i in 0..<7 {
                let fx = lane.minX + lane.width * (CGFloat(i) + 0.5) / 7
                let arrow = UIBezierPath()
                let ay = size.height * 0.55
                arrow.move(to: CGPoint(x: fx, y: ay - 10))
                arrow.addLine(to: CGPoint(x: fx - 5, y: ay + 6))
                arrow.addLine(to: CGPoint(x: fx + 5, y: ay + 6))
                arrow.close()
                UIColor(white: 0.05, alpha: 0.5).setFill()
                arrow.fill()
            }

            for i in 0..<7 {
                let fx = lane.minX + lane.width * (CGFloat(i) + 0.5) / 7
                UIColor(white: 0.05, alpha: 0.55).setFill()
                UIBezierPath(ovalIn: CGRect(x: fx - 2.5, y: size.height * 0.80, width: 5, height: 5)).fill()
            }
        }
    }

    // MARK: - Tennis court
    private static func tennisCourt(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            UIColor(red: 0.11, green: 0.35, blue: 0.55, alpha: 1).setFill()
            cg.fill(rect)
            UIColor(red: 0.55, green: 0.22, blue: 0.15, alpha: 1).setFill()
            cg.fill(rect.insetBy(dx: size.width * 0.03, dy: size.height * 0.03))
            UIColor(red: 0.11, green: 0.35, blue: 0.55, alpha: 1).setFill()
            let inner = rect.insetBy(dx: size.width * 0.08, dy: size.height * 0.06)
            cg.fill(inner)

            UIColor(white: 1, alpha: 0.9).setStroke()
            let lw = size.width * 0.012
            UIBezierPath(rect: inner).apply { $0.lineWidth = lw; $0.stroke() }

            let singles = inner.insetBy(dx: inner.width * 0.08, dy: 0)
            UIBezierPath(rect: singles).apply { $0.lineWidth = lw; $0.stroke() }

            UIColor(white: 1, alpha: 0.6).setFill()
            cg.fill(CGRect(x: inner.minX, y: inner.midY - 1.5, width: inner.width, height: 3))

            let serviceInsetTop = inner.minY + inner.height * 0.22
            let serviceInsetBottom = inner.maxY - inner.height * 0.22

            UIColor(white: 1, alpha: 0.9).setStroke()
            let centerLine = UIBezierPath()
            centerLine.move(to: CGPoint(x: singles.midX, y: serviceInsetTop))
            centerLine.addLine(to: CGPoint(x: singles.midX, y: serviceInsetBottom))
            centerLine.lineWidth = lw
            centerLine.stroke()

            let serviceTop = UIBezierPath(rect: CGRect(x: singles.minX, y: serviceInsetTop,
                                                        width: singles.width, height: inner.midY - serviceInsetTop))
            serviceTop.lineWidth = lw; serviceTop.stroke()
            let serviceBottom = UIBezierPath(rect: CGRect(x: singles.minX, y: inner.midY,
                                                           width: singles.width, height: serviceInsetBottom - inner.midY))
            serviceBottom.lineWidth = lw; serviceBottom.stroke()
        }
    }

    // MARK: - Curling sheet
    private static func curlingSheet(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            UIColor(red: 0.86, green: 0.93, blue: 0.97, alpha: 1).setFill()
            cg.fill(rect)

            for i in 0..<200 {
                let a = pseudoRandom(Double(i) * 3.3), b = pseudoRandom(Double(i) * 6.9 + 1)
                let px = a * size.width, py = b * size.height
                UIColor(white: 1, alpha: 0.5).setFill()
                UIBezierPath(ovalIn: CGRect(x: px, y: py, width: 1.4, height: 1.4)).fill()
            }

            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let rings: [(CGFloat, UIColor)] = [
                (0.34, UIColor(red: 0.15, green: 0.35, blue: 0.75, alpha: 0.85)),
                (0.24, UIColor(white: 0.98, alpha: 0.9)),
                (0.14, UIColor(red: 0.75, green: 0.15, blue: 0.15, alpha: 0.85)),
                (0.045, UIColor(white: 0.98, alpha: 0.95))
            ]
            for (frac, color) in rings {
                let r = size.width * frac
                color.setFill()
                UIBezierPath(ovalIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)).fill()
            }

            UIColor(red: 0.6, green: 0.1, blue: 0.1, alpha: 0.6).setFill()
            cg.fill(CGRect(x: 0, y: size.height * 0.86, width: size.width, height: size.height * 0.01))
            cg.fill(CGRect(x: 0, y: size.height * 0.13, width: size.width, height: size.height * 0.01))
        }
    }

    // MARK: - Custom "Bruce Gao" branded court
    private static func brucyGaoCourt(size: CGSize) -> SKTexture {
        UIGraphicsImageRenderer(size: size).sktexture(size: size) { cg, rect in
            UIColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1).setFill()
            cg.fill(rect)

            let gold = UIColor(red: 0.85, green: 0.68, blue: 0.25, alpha: 1)
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            for i in 0..<16 {
                let angle = CGFloat(i) * (.pi / 8)
                let line = UIBezierPath()
                line.move(to: center)
                line.addLine(to: CGPoint(x: center.x + cos(angle) * size.width, y: center.y + sin(angle) * size.width))
                gold.withAlphaComponent(0.06).setStroke()
                line.lineWidth = 1.5
                line.stroke()
            }

            gold.setStroke()
            let borderRing = UIBezierPath(rect: rect.insetBy(dx: 6, dy: 6))
            borderRing.lineWidth = 3
            borderRing.stroke()

            let emblemR = size.width * 0.30
            gold.setStroke()
            let emblem = UIBezierPath(ovalIn: CGRect(x: center.x - emblemR, y: center.y - emblemR,
                                                      width: emblemR * 2, height: emblemR * 2))
            emblem.lineWidth = 3
            emblem.stroke()
            let innerEmblem = UIBezierPath(ovalIn: CGRect(x: center.x - emblemR * 0.9, y: center.y - emblemR * 0.9,
                                                           width: emblemR * 1.8, height: emblemR * 1.8))
            innerEmblem.lineWidth = 1
            innerEmblem.stroke()

            let ribbonHeight = emblemR * 0.5
            let ribbon = CGRect(x: center.x - emblemR * 0.95, y: center.y - ribbonHeight / 2,
                                 width: emblemR * 1.9, height: ribbonHeight)
            gold.setFill()
            cg.fill(ribbon)
            UIColor(red: 0.04, green: 0.05, blue: 0.08, alpha: 1).setFill()
            cg.fill(ribbon.insetBy(dx: 3, dy: 3))

            let title = "BRUCE GAO" as NSString
            let titleFont = UIFont(name: "AvenirNext-Bold", size: emblemR * 0.24) ?? UIFont.boldSystemFont(ofSize: emblemR * 0.24)
            let titleAttrs: [NSAttributedString.Key: Any] = [.font: titleFont, .foregroundColor: gold]
            let titleSize = title.size(withAttributes: titleAttrs)
            title.draw(at: CGPoint(x: center.x - titleSize.width / 2, y: center.y - titleSize.height / 2), withAttributes: titleAttrs)

            let subtitle = "C O U R T" as NSString
            let subFont = UIFont(name: "AvenirNext-Medium", size: emblemR * 0.11) ?? UIFont.systemFont(ofSize: emblemR * 0.11)
            let subAttrs: [NSAttributedString.Key: Any] = [.font: subFont, .foregroundColor: gold]
            let subSize = subtitle.size(withAttributes: subAttrs)
            subtitle.draw(at: CGPoint(x: center.x - subSize.width / 2, y: center.y + emblemR * 0.42 - subSize.height / 2),
                           withAttributes: subAttrs)
        }
    }
}

private extension UIGraphicsImageRenderer {
    /// Runs the standard `image { ctx in ... }` renderer but hands back the
    /// CGContext and a zero-origin rect directly -- shrinks all the draw funcs above.
    func sktexture(size: CGSize, _ draw: (CGContext, CGRect) -> Void) -> SKTexture {
        let img = image { ctx in
            draw(ctx.cgContext, CGRect(origin: .zero, size: size))
        }
        return SKTexture(image: img)
    }
}

private extension UIBezierPath {
    func apply(_ block: (UIBezierPath) -> Void) {
        block(self)
    }
}
