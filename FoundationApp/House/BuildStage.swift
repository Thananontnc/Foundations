import Foundation

/// Named milestones in the build. Used for labels and haptics; the drawing itself
/// interpolates continuously so the house never snaps between stages.
enum BuildStage: Int, CaseIterable, Comparable {
    case plot, foundation, frame, walls, roof, complete

    /// Progress at which this stage *starts*.
    var threshold: Double {
        switch self {
        case .plot:       return 0.00
        case .foundation: return 0.001
        case .frame:      return 0.10
        case .walls:      return 0.30
        case .roof:       return 0.50
        case .complete:   return 0.999
        }
    }

    var title: String {
        switch self {
        case .plot:       return "Empty plot"
        case .foundation: return "Foundation poured"
        case .frame:      return "Framing up"
        case .walls:      return "Walls going in"
        case .roof:       return "Roof on"
        case .complete:   return "Home, paid off"
        }
    }

    var caption: String {
        switch self {
        case .plot:       return "Your land is ready."
        case .foundation: return "The slab is set. Everything builds from here."
        case .frame:      return "The skeleton is rising."
        case .walls:      return "It's starting to look like a house."
        case .roof:       return "Almost weather-tight."
        case .complete:   return "It's yours. Every last brick."
        }
    }

    static func stage(for progress: Double) -> BuildStage {
        allCases.last { progress >= $0.threshold } ?? .plot
    }

    static func < (lhs: BuildStage, rhs: BuildStage) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// How far along each individual element is, for a given overall progress.
/// Each value is 0...1 and drives one part of the drawing.
struct BuildPhases {
    let slab: Double
    let frame: Double
    let walls: Double
    let roof: Double
    let details: Double

    init(progress: Double) {
        let p = min(max(progress, 0), 1)
        func ramp(_ from: Double, _ to: Double) -> Double {
            min(max((p - from) / (to - from), 0), 1)
        }
        slab    = ramp(0.00, 0.10)
        frame   = ramp(0.08, 0.32)
        walls   = ramp(0.30, 0.55)
        roof    = ramp(0.50, 0.80)
        details = ramp(0.78, 1.00)
    }
}
