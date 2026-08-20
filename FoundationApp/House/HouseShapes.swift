import SwiftUI

/// Rolling hills behind the plot.
struct GroundShape: Shape {
    let horizonY: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: horizonY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: horizonY - rect.height * 0.02),
                          control: CGPoint(x: rect.midX, y: horizonY - rect.height * 0.05))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Dashed survey outline plus corner stakes — what an untouched plot looks like.
struct PlotMarkerShape: Shape {
    let geometry: HouseGeometry

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let base = geometry.slabRect
        let plot = CGRect(x: base.minX, y: base.minY - base.height * 0.4,
                          width: base.width, height: base.height * 1.6)
        path.addRect(plot)
        let stake = plot.height * 0.9
        for x in [plot.minX, plot.maxX] {
            path.move(to: CGPoint(x: x, y: plot.midY))
            path.addLine(to: CGPoint(x: x, y: plot.midY - stake))
        }
        return path
    }
}

/// The stud frame: sole plate, top plate, evenly spaced studs, one diagonal brace.
struct FrameShape: Shape {
    let geometry: HouseGeometry

    func path(in rect: CGRect) -> Path {
        let house = geometry.houseRect
        var path = Path()

        path.move(to: CGPoint(x: house.minX, y: house.maxY))
        path.addLine(to: CGPoint(x: house.maxX, y: house.maxY))
        path.move(to: CGPoint(x: house.minX, y: house.minY))
        path.addLine(to: CGPoint(x: house.maxX, y: house.minY))

        let studs = 5
        for i in 0...studs {
            let x = house.minX + house.width * CGFloat(i) / CGFloat(studs)
            path.move(to: CGPoint(x: x, y: house.maxY))
            path.addLine(to: CGPoint(x: x, y: house.minY))
        }

        path.move(to: CGPoint(x: house.minX, y: house.maxY))
        path.addLine(to: CGPoint(x: house.maxX, y: house.minY))

        // Rafters, so the frame hints at the roof to come.
        path.move(to: CGPoint(x: geometry.roofLeft.x, y: geometry.roofLeft.y))
        path.addLine(to: geometry.roofApex)
        path.addLine(to: CGPoint(x: geometry.roofRight.x, y: geometry.roofRight.y))
        return path
    }
}

struct RoofShape: Shape {
    let geometry: HouseGeometry

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: geometry.roofLeft)
        path.addLine(to: geometry.roofApex)
        path.addLine(to: geometry.roofRight)
        path.closeSubpath()
        return path
    }
}

/// A simple broad-leaf tree, drawn from the ground up.
struct TreeShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let trunkW = rect.width * 0.16
        path.addRect(CGRect(x: rect.midX - trunkW / 2, y: rect.midY,
                            width: trunkW, height: rect.height / 2))
        path.addEllipse(in: CGRect(x: rect.minX, y: rect.minY,
                                   width: rect.width, height: rect.height * 0.66))
        return path
    }
}
