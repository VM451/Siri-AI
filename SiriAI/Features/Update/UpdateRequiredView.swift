import SwiftUI

struct UpdateRequiredView: View {
    let state: UpdateGateState
    let retry: () -> Void
    let update: () -> Void

    var body: some View {
        ZStack {
            AppColors.detailBackground.ignoresSafeArea()
            VStack(spacing: AppSpacing.xLarge) {
                SiriOrbView()
                Text(title)
                    .font(AppFonts.emptyState)
                Text(message)
                    .font(AppFonts.message)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: AppSizes.chatContentWidth)
                if case .blocked = state {
                    Button("Update Siri AI", action: update)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                } else if case .unavailable = state {
                    Button("Check Again", action: retry)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                } else {
                    ProgressView()
                }
            }
            .padding(AppSpacing.xxxLarge)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
    }

    private var title: String {
        switch state {
        case .blocked: "Update Required"
        case .unavailable: "Unable to Verify This Version"
        default: "Checking for Updates"
        }
    }

    private var message: String {
        switch state {
        case .blocked(let manifest): manifest.message
        case .unavailable(let message): message
        default: "Siri AI is verifying that this version is supported."
        }
    }
}
