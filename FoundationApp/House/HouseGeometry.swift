import CoreGraphics

/// Resolves the fixed proportions of the scene for a given canvas size.
/// Every shape reads its rect from here so the parts always line up.
struct HouseGeometry {
    let size: CGSize
    let horizonY: CGFloat
    let houseRect: CGRect       // the walls
    let slabRect: CGRect
    let roofApex: CGPoint
    let roofLeft: CGPoint
    let roofRight: CGPoint

    init(size: CGSize) {
        self.size = size
        let w = size.width
        let h = size.height

        horizonY = h * 0.82
        let houseW = min(w * 0.58, h * 0.72)
        let houseX = (w - houseW) / 2
        let slabH = houseW * 0.06
        let wallH = houseW * 0.60
        let slabTop = horizonY - slabH

        slabRect = CGRect(x: houseX - houseW * 0.05, y: slabTop,
                          width: houseW * 1.10, height: slabH)
        houseRect = CGRect(x: houseX, y: slabTop - wallH, width: houseW, height: wallH)

        let overhang = houseW * 0.10
        let roofH = houseW * 0.36
        roofApex = CGPoint(x: w / 2, y: houseRect.minY - roofH)
        roofLeft = CGPoint(x: houseRect.minX - overhang, y: houseRect.minY)
        roofRight = CGPoint(x: houseRect.maxX + overhang, y: houseRect.minY)
    }

    /// Widest horizontal extent of the built structure — used to sweep the roof reveal.
    var roofSpan: CGRect {
        CGRect(x: roofLeft.x, y: roofApex.y,
               width: roofRight.x - roofLeft.x, height: houseRect.minY - roofApex.y)
    }
}
