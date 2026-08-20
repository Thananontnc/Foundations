import SwiftUI

/// Small labelled figure used across the stats grid.
struct StatTile: View {
    let label: String
    let value: String
    var caption: String?
    var tint: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(tint)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let caption {
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }
}

/// Progress bar that shows the contractual position and, when the user is exploring
/// extra payments, how much further ahead that would put them.
struct BuildProgressBar: View {
    let baseline: Double
    let accelerated: Double

    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(Color.accentColor.opacity(0.35))
                    .frame(width: w * min(max(accelerated, 0), 1))
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: w * min(max(baseline, 0), 1))
            }
        }
        .frame(height: 10)
        .accessibilityElement()
        .accessibilityLabel("Build progress")
        .accessibilityValue(Fmt.percent(accelerated))
    }
}
