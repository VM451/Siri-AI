import SwiftUI
import UniformTypeIdentifiers

struct ComposerView: View {
    @Bindable var viewModel: ChatViewModel
    let send: () -> Void
    let startVoice: () -> Void
    @State private var isImporterPresented = false
    @State private var importerTypes: [UTType] = [.item]
    @State private var captureError: String?

    var body: some View {
        VStack(spacing: AppSpacing.small) {
            if !viewModel.pendingAttachments.isEmpty {
                attachmentStrip
            }
            HStack(alignment: .bottom, spacing: AppSpacing.medium) {
                attachmentMenu
                inputPill
                voiceButton
            }
        }
        .fileImporter(isPresented: $isImporterPresented, allowedContentTypes: importerTypes, allowsMultipleSelection: true) { result in
            if case .success(let urls) = result {
                urls.forEach(viewModel.addAttachment(from:))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .archonFocusComposer)) { _ in
            guard let view = ComposerNSTextView.active, let window = view.window else { return }
            window.makeFirstResponder(view)
        }
        .onReceive(NotificationCenter.default.publisher(for: .archonCaptureScreen)) { _ in
            captureScreen()
        }
        .alert("Screen Capture Unavailable", isPresented: Binding(get: { captureError != nil }, set: { if !$0 { captureError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(captureError ?? "")
        }
    }

    private var attachmentMenu: some View {
        ZStack {
            Color.clear
                .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
                .glassEffect(.regular, in: Circle())
            Menu {
                Button("Photos") {
                    importerTypes = [.image]
                    isImporterPresented = true
                }
                Button("Files") {
                    importerTypes = [.item]
                    isImporterPresented = true
                }
                Divider()
                Button("Web Search") {
                    viewModel.inputText = "/search "
                }
                Button("Memory Recall") {
                    viewModel.inputText = "/memory "
                }
                Button("Capture Screen") {
                    captureScreen()
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 18, weight: .regular))
                    .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
            }
            .menuIndicator(.hidden)
            .menuStyle(.borderlessButton)
            .accessibilityLabel("Add attachment")
        }
        .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
        .contentShape(Rectangle())
    }

    private func captureScreen() {
        Task {
            do {
                let capture = try await ArchonRuntime.shared.captureScreenAttachment()
                viewModel.pendingAttachments.append(capture)
            } catch {
                captureError = error.localizedDescription
            }
        }
    }

    private var inputPill: some View {
        ZStack(alignment: .topLeading) {
            ComposerTextView(text: $viewModel.inputText, onSubmit: send)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel("Ask Siri")
                .padding(.leading, AppSpacing.large)
                .padding(.trailing, AppSpacing.large)
                .padding(.vertical, AppSpacing.small)
            if viewModel.inputText.isEmpty {
                Text("Ask Siri")
                    .font(AppFonts.composer)
                    .foregroundStyle(.secondary)
                    .padding(.leading, AppSpacing.large)
                    .padding(.top, AppSpacing.small)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(maxWidth: .infinity, minHeight: AppSizes.composerHeight)
        .background(AppColors.composerFill, in: RoundedRectangle(cornerRadius: AppSizes.radiusComposer, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: AppSizes.radiusComposer, style: .continuous).stroke(AppColors.separator, lineWidth: AppSpacing.hairline))
    }

    private var voiceButton: some View {
        Button(action: startVoice) {
            Image(systemName: "mic.fill")
                .font(.system(size: 17))
                .frame(width: AppSizes.composerControl, height: AppSizes.composerControl)
                .glassEffect(.regular, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Start voice input")
    }

    private var attachmentStrip: some View {
        HStack(spacing: AppSpacing.small) {
            ForEach(viewModel.pendingAttachments) { attachment in
                HStack(spacing: AppSpacing.xSmall) {
                    Image(systemName: attachment.isImage ? "photo" : "doc")
                    Text(attachment.fileName).lineLimit(1)
                    Button {
                        viewModel.removeAttachment(attachment)
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.plain)
                }
                .font(AppFonts.caption)
                .padding(.horizontal, AppSpacing.medium)
                .padding(.vertical, AppSpacing.small)
                .background(AppColors.card, in: Capsule())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
