import SwiftUI

/// One place for every colour the house uses, so light and dark mode stay coherent.
struct HousePalette {
    let skyTop: Color
    let skyBottom: Color
    let ground: Color
    let groundShade: Color
    let slab: Color
    let timber: Color
    let wall: Color
    let wallShade: Color
    let roof: Color
    let roofShade: Color
    let window: Color
    let windowLit: Color
    let door: Color
    let outline: Color
    let foliage: Color

    static let day = HousePalette(
        skyTop: Color(red: 0.62, green: 0.80, blue: 0.94),
        skyBottom: Color(red: 0.93, green: 0.95, blue: 0.90),
        ground: Color(red: 0.55, green: 0.73, blue: 0.47),
        groundShade: Color(red: 0.44, green: 0.62, blue: 0.38),
        slab: Color(red: 0.72, green: 0.71, blue: 0.68),
        timber: Color(red: 0.80, green: 0.62, blue: 0.38),
        wall: Color(red: 0.96, green: 0.92, blue: 0.85),
        wallShade: Color(red: 0.87, green: 0.82, blue: 0.74),
        roof: Color(red: 0.72, green: 0.35, blue: 0.28),
        roofShade: Color(red: 0.58, green: 0.27, blue: 0.22),
        window: Color(red: 0.66, green: 0.80, blue: 0.88),
        windowLit: Color(red: 1.00, green: 0.86, blue: 0.55),
        door: Color(red: 0.45, green: 0.31, blue: 0.24),
        outline: Color(red: 0.24, green: 0.20, blue: 0.18).opacity(0.55),
        foliage: Color(red: 0.32, green: 0.53, blue: 0.33)
    )

    static let night = HousePalette(
        skyTop: Color(red: 0.09, green: 0.12, blue: 0.22),
        skyBottom: Color(red: 0.19, green: 0.21, blue: 0.31),
        ground: Color(red: 0.20, green: 0.29, blue: 0.22),
        groundShade: Color(red: 0.14, green: 0.21, blue: 0.16),
        slab: Color(red: 0.36, green: 0.36, blue: 0.38),
        timber: Color(red: 0.52, green: 0.40, blue: 0.26),
        wall: Color(red: 0.42, green: 0.40, blue: 0.38),
        wallShade: Color(red: 0.32, green: 0.30, blue: 0.29),
        roof: Color(red: 0.44, green: 0.22, blue: 0.19),
        roofShade: Color(red: 0.32, green: 0.16, blue: 0.14),
        window: Color(red: 0.26, green: 0.33, blue: 0.40),
        windowLit: Color(red: 1.00, green: 0.82, blue: 0.48),
        door: Color(red: 0.30, green: 0.21, blue: 0.17),
        outline: Color.black.opacity(0.45),
        foliage: Color(red: 0.18, green: 0.31, blue: 0.21)
    )

    static func forScheme(_ scheme: ColorScheme) -> HousePalette {
        scheme == .dark ? .night : .day
    }
}
