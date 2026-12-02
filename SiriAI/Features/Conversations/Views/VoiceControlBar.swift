import SwiftUI

struct VoiceControlBar: View {
    @Bindable var viewModel: ChatViewModel

    var body: some View {
        HStack(alignment: .bottom, spacing: AppSpacing.medium) {
            muteButton
            SiriOrbView(voiceSession: viewModel.voiceSession)
            keyboardButton
        }
        .frame(maxWidth: AppSizes.composerMaxWidth)
        .padding(.horizontal, AppSpacing.medium)
        .padding(.bottom, AppSpacing.small)
    }

    private var muteButton: some View {
        Button {
            viewModel.voiceSession.toggleMute()
        } label: {
            Image(systemName: viewModel.voiceSession.isOutputMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 16, weight: .regular))
                .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
                .glassEffect(.regular, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.voiceSession.isOutputMuted ? "Unmute Siri responses" : "Mute Siri responses")
    }

    private var keyboardButton: some View {
        Button {
            viewModel.exitVoiceMode()
        } label: {
            Image(systemName: "keyboard")
                .font(.system(size: 16, weight: .regular))
                .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
                .glassEffect(.regular, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Use keyboard")
    }
}
