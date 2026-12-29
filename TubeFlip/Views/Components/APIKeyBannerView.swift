import SwiftUI

struct APIKeyBannerView: View {
    let l10n: L10n
    let onOpenSettings: () -> Void
    let onQuickPlay: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "key.fill")
                    .font(.title3)
                    .foregroundColor(.red)
                    .padding(10)
                    .background(Circle().fill(Color.red.opacity(0.15)))

                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.apiKeyMissingTitle)
                        .font(.headline)
                    Text(l10n.apiKeyMissingBody)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 10) {
                Button(action: onOpenSettings) {
                    Label(l10n.goToSettings, systemImage: "gearshape.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.red))
                        .foregroundColor(.white)
                }

                Button(action: onQuickPlay) {
                    Label(l10n.quickPlayTitle, systemImage: "link")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.secondary.opacity(0.2)))
                        .foregroundColor(.primary)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.secondary.opacity(0.12))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.red.opacity(0.28), lineWidth: 1)
                )
        )
        .padding(.horizontal)
    }
}
