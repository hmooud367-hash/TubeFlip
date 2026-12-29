import SwiftUI

struct PlaybackSpeedSheet: View {
    @Binding var speed: Double
    let l10n: L10n
    @Environment(\.dismiss) private var dismiss

    static let presets: [Double] = [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0, 3.5, 4.0]

    private let gridColumns = [
        GridItem(.adaptive(minimum: 72), spacing: 10)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Current Speed Display + Stepper
                HStack(spacing: 24) {
                    Button {
                        speed = max(0.25, ((speed - 0.25) * 100).rounded() / 100)
                    } label: {
                        Image(systemName: "minus.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                    }
                    .accessibilityLabel("-0.25x")

                    VStack(spacing: 4) {
                        Text(TubeFormatters.formatSpeed(speed))
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(speed > 2.0 ? .red : .primary)

                        if speed > 2.0 {
                            Text(l10n.isArabic ? "سرعة فائقة" : "Turbo Speed")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(.red)
                        }
                    }
                    .frame(minWidth: 110)

                    Button {
                        speed = min(4.0, ((speed + 0.25) * 100).rounded() / 100)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(.red)
                    }
                    .accessibilityLabel("+0.25x")
                }
                .padding(.top, 8)

                // Fine Slider (0.25x to 4.0x)
                VStack(spacing: 6) {
                    Slider(value: $speed, in: 0.25...4.0, step: 0.05)
                        .tint(.red)
                    HStack {
                        Text("0.25x")
                        Spacer()
                        Text("1x")
                        Spacer()
                        Text("2x")
                        Spacer()
                        Text("3x")
                        Spacer()
                        Text("4x")
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                // Quick Preset Chips
                LazyVGrid(columns: gridColumns, spacing: 10) {
                    ForEach(Self.presets, id: \.self) { preset in
                        let isSelected = abs(speed - preset) < 0.01
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                speed = preset
                            }
                        } label: {
                            Text(TubeFormatters.formatSpeed(preset))
                                .font(.subheadline.weight(.semibold))
                                .monospacedDigit()
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(isSelected ? Color.red : Color.secondary.opacity(0.16))
                                )
                                .foregroundColor(isSelected ? .white : .primary)
                        }
                    }
                }
                .padding(.horizontal)

                // Technical note
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .foregroundColor(.orange)
                        .font(.footnote)
                    Text(l10n.speedSheetNote)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.secondary.opacity(0.12))
                )
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle(l10n.speedSheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.reset) {
                        speed = 1.0
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.done) {
                        dismiss()
                    }
                }
            }
        }
    }
}
