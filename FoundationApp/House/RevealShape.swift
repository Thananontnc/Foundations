import SwiftUI

/// A mask that uncovers `target` progressively. Building a house is directional —
/// walls rise, roofs go on end to end — so each element gets the sweep that matches
/// how it would really be built.
struct RevealShape: Shape {
    enum Direction {
        /// Bottom to top: walls, studs.
        case up
        /// Left to right: roof.
        case across
        /// Outward from the centre line: the slab being poured.
        case fromCenter
    }

    let target: CGRect
    let direction: Direction
    var amount: Double

    /// Strokes and shadows spill outside the target rect; pad the mask so they aren't clipped.
    private var pad: CGFloat { max(target.width, target.height) }

    var animatableData: Double {
        get { amount }
        set { amount = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let t = CGFloat(min(max(amount, 0), 1))
        guard t > 0 else { return Path() }

        let revealed: CGRect
        switch direction {
        case .up:
            let h = target.height * t
            revealed = CGRect(x: target.minX - pad, y: target.maxY - h,
                              width: target.width + pad * 2, height: h + pad * 0.0)
        case .across:
            revealed = CGRect(x: target.minX - pad, y: target.minY - pad,
                              width: pad + target.width * t, height: target.height + pad * 2)
        case .fromCenter:
            let w = target.width * t
            revealed = CGRect(x: target.midX - w / 2, y: target.minY - pad,
                              width: w, height: target.height + pad * 2)
        }
        return Path(revealed)
    }
}
