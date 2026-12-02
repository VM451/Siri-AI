import SwiftUI
import SwiftData

struct ChatDetailView: View {
    let conversation: Conversation
    @Bindable var chatViewModel: ChatViewModel
    let createConversation: () -> Void
    let toggleSearch: () -> Void
    @Environment(\.modelContext) private var modelContext

    private var sortedMessages: [Message] {
        (conversation.messages ?? []).sorted { $0.createdAt < $1.createdAt }
    }

    private var lastAssistantID: UUID? {
        sortedMessages.last { $0.role == .assistant }?.id
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: AppSpacing.xLarge) {
                        ForEach(sortedMessages, id: \.id) { message in
                            MessageView(message: message, showsActions: message.id == lastAssistantID)
                                .id(message.id)
                        }
                        if chatViewModel.isResponding && !chatViewModel.isVoiceMode {
                            ThinkingIndicator()
                                .frame(maxWidth: AppSizes.chatContentWidth, alignment: .leading)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .id("thinking")
                        }
                    }
                    .padding(.horizontal, AppSpacing.xLarge)
                    .padding(.top, AppSpacing.xxxLarge)
                    .padding(.bottom, AppSpacing.xLarge)
                }
                .scrollContentBackground(.hidden)
                .onChange(of: sortedMessages.count) { _, _ in scrollToBottom(proxy) }
                .onChange(of: chatViewModel.isResponding) { _, _ in scrollToBottom(proxy) }
                .onChange(of: conversation.id) { _, _ in chatViewModel.exitVoiceMode() }
                .onAppear { scrollToBottom(proxy) }
            }
            .overlay {
                if sortedMessages.isEmpty && !chatViewModel.isVoiceMode {
                    SiriWatermarkView()
                        .allowsHitTesting(false)
                }
            }
            if chatViewModel.isVoiceMode {
                VoiceControlBar(viewModel: chatViewModel)
            } else {
                ComposerView(
                    viewModel: chatViewModel,
                    send: { chatViewModel.send(conversation: conversation, context: modelContext) },
                    startVoice: { chatViewModel.startVoiceMode(conversation: conversation, context: modelContext) }
                )
                .frame(maxWidth: AppSizes.composerMaxWidth)
                .padding(.horizontal, AppSpacing.medium)
                .padding(.bottom, AppSpacing.small)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(AppColors.detailBackground)
        .overlay(alignment: .top) {
            HStack {
                GlassCircleButton(systemName: "square.and.pencil", accessibilityLabel: "New conversation", action: createConversation)
                Spacer()
                GlassCircleButton(systemName: "magnifyingglass", accessibilityLabel: "Search conversations", action: toggleSearch)
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.top, -32)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        let target: AnyHashable
        if chatViewModel.isResponding && !chatViewModel.isVoiceMode {
            target = AnyHashable("thinking")
        } else if let id = sortedMessages.last?.id {
            target = AnyHashable(id)
        } else {
            target = AnyHashable("empty")
        }
        withAnimation(.snappy(duration: 0.2)) {
            proxy.scrollTo(target, anchor: .bottom)
        }
    }
}
