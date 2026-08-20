import SwiftUI

/// The whole point of the app: loan progress rendered as a house that builds itself.
///
/// Every element is drawn with `Path`/`Shape` rather than bitmaps so it scales to any
/// device and every stage can animate continuously instead of snapping between images.
struct HouseView: View {
    /// 0...1 fraction of principal repaid.
    var progress: Double

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            let g = HouseGeometry(size: proxy.size)
            let palette = HousePalette.forScheme(scheme)
            let phases = BuildPhases(progress: progress)

            ZStack {
                sky(palette)
                sun(g, palette)
                ground(g, palette)
                plotMarkers(g, palette, phases)
                slab(g, palette, phases)
                frame(g, palette, phases)
                walls(g, palette, phases)
                roof(g, palette, phases)
                landscaping(g, palette, phases)
            }
            .drawingGroup()
        }
        .accessibilityElement()
        .accessibilityLabel("House under construction")
        .accessibilityValue("\(Int(progress * 100)) percent built. \(BuildStage.stage(for: progress).title).")
    }

    // MARK: - Scene

    private func sky(_ p: HousePalette) -> some View {
        LinearGradient(colors: [p.skyTop, p.skyBottom], startPoint: .top, endPoint: .bottom)
    }

    private func sun(_ g: HouseGeometry, _ p: HousePalette) -> some View {
        let r = g.size.width * 0.07
        return Circle()
            .fill(Color(red: 1, green: 0.86, blue: 0.55))
            .frame(width: r * 2, height: r * 2)
            .position(x: g.size.width * 0.82, y: g.size.height * 0.16)
            .shadow(color: Color(red: 1, green: 0.85, blue: 0.5).opacity(0.6), radius: r * 0.8)
            .opacity(0.9)
    }

    private func ground(_ g: HouseGeometry, _ p: HousePalette) -> some View {
        ZStack {
            GroundShape(horizonY: g.horizonY).fill(p.ground)
            GroundShape(horizonY: g.horizonY + g.size.height * 0.06).fill(p.groundShade)
        }
    }

    /// Fades out as the slab is poured over it.
    private func plotMarkers(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        PlotMarkerShape(geometry: g)
            .stroke(p.outline, style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
            .opacity(1 - phases.slab)
    }

    private func slab(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        RoundedRectangle(cornerRadius: g.slabRect.height * 0.25)
            .fill(p.slab)
            .overlay(
                RoundedRectangle(cornerRadius: g.slabRect.height * 0.25)
                    .stroke(p.outline, lineWidth: 1)
            )
            .frame(width: g.slabRect.width, height: g.slabRect.height)
            .position(x: g.slabRect.midX, y: g.slabRect.midY)
            .mask(RevealShape(target: g.slabRect, direction: .fromCenter, amount: phases.slab))
    }

    /// The stud frame stays visible behind the walls, which is what makes the
    /// half-built stages read as "under construction" rather than "broken".
    private func frame(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        let target = CGRect(x: g.roofLeft.x, y: g.roofApex.y,
                            width: g.roofRight.x - g.roofLeft.x,
                            height: g.houseRect.maxY - g.roofApex.y)
        return FrameShape(geometry: g)
            .stroke(p.timber, style: StrokeStyle(lineWidth: max(g.houseRect.width * 0.018, 2),
                                                 lineCap: .round, lineJoin: .round))
            .mask(RevealShape(target: target, direction: .up, amount: phases.frame))
    }

    private func walls(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        let house = g.houseRect
        return ZStack {
            Rectangle()
                .fill(LinearGradient(colors: [p.wall, p.wallShade],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: house.width, height: house.height)
                .position(x: house.midX, y: house.midY)
                .overlay(
                    Rectangle()
                        .stroke(p.outline, lineWidth: 1.5)
                        .frame(width: house.width, height: house.height)
                        .position(x: house.midX, y: house.midY)
                )
            openings(g, p, phases)
        }
        .mask(RevealShape(target: house, direction: .up, amount: phases.walls))
    }

    /// Door and windows: framed openings first, glazed and lit at the very end.
    private func openings(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        let house = g.houseRect
        let doorW = house.width * 0.20
        let doorH = house.height * 0.46
        let winW = house.width * 0.21
        let winH = house.height * 0.25
        let winY = house.minY + house.height * 0.20
        let glazed = phases.details
        let lit = progress >= 0.999

        return ZStack {
            ForEach([0.22, 0.78], id: \.self) { fx in
                RoundedRectangle(cornerRadius: winW * 0.08)
                    .fill(glassColor(p, glazed: glazed, lit: lit))
                    .overlay(
                        RoundedRectangle(cornerRadius: winW * 0.08)
                            .stroke(p.outline, lineWidth: 1.2)
                    )
                    .frame(width: winW, height: winH)
                    .position(x: house.minX + house.width * fx, y: winY + winH / 2)
                    .shadow(color: p.windowLit.opacity(lit ? 0.8 : 0), radius: winW * 0.4)
            }

            RoundedRectangle(cornerRadius: doorW * 0.12)
                .fill(p.door.opacity(0.35 + 0.65 * glazed))
                .overlay(
                    RoundedRectangle(cornerRadius: doorW * 0.12)
                        .stroke(p.outline, lineWidth: 1.2)
                )
                .frame(width: doorW, height: doorH)
                .position(x: house.midX, y: house.maxY - doorH / 2)
        }
    }

    private func glassColor(_ p: HousePalette, glazed: Double, lit: Bool) -> Color {
        let base = Color.black.opacity(0.45)
        let target = lit ? p.windowLit : p.window
        return glazed <= 0 ? base : target.opacity(0.35 + 0.65 * glazed)
    }

    private func roof(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        RoofShape(geometry: g)
            .fill(LinearGradient(colors: [p.roof, p.roofShade],
                                 startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(RoofShape(geometry: g).stroke(p.outline, lineWidth: 1.5))
            .mask(RevealShape(target: g.roofSpan, direction: .across, amount: phases.roof))
    }

    /// A tree that grows in once the house is essentially done — the reward for finishing.
    private func landscaping(_ g: HouseGeometry, _ p: HousePalette, _ phases: BuildPhases) -> some View {
        let treeH = g.houseRect.height * 0.55
        let treeW = treeH * 0.62
        return TreeShape()
            .fill(p.foliage)
            .frame(width: treeW, height: treeH)
            .position(x: g.slabRect.maxX + treeW * 0.75, y: g.horizonY - treeH / 2)
            .scaleEffect(phases.details, anchor: .bottom)
            .opacity(phases.details)
    }
}

#Preview("Stages") {
    ScrollView {
        VStack(spacing: 12) {
            ForEach([0.0, 0.05, 0.2, 0.4, 0.65, 0.9, 1.0], id: \.self) { p in
                HouseView(progress: p)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(alignment: .topLeading) {
                        Text("\(Int(p * 100))%")
                            .font(.caption.bold())
                            .padding(6)
                    }
            }
        }
        .padding()
    }
}
