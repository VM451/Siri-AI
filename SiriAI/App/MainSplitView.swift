import SwiftUI
import SwiftData

struct MainSplitView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var listViewModel = ConversationListViewModel()
    @State private var chatViewModel = ChatViewModel()

    var body: some View {
        NavigationSplitView {
            ConversationSidebarView(viewModel: listViewModel)
                .navigationSplitViewColumnWidth(
                    min: AppSizes.sidebarMinWidth,
                    ideal: AppSizes.sidebarIdealWidth,
                    max: AppSizes.sidebarMaxWidth
                )
        } detail: {
            if let conversation = listViewModel.selectedConversation {
                ChatDetailView(
                    conversation: conversation,
                    chatViewModel: chatViewModel,
                    createConversation: { listViewModel.createConversation() },
                    toggleSearch: { listViewModel.isSearchVisible.toggle() }
                )
            } else {
                EmptyDetailView(
                    createConversation: { listViewModel.createConversation() },
                    toggleSearch: { listViewModel.isSearchVisible.toggle() }
                )
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar(removing: .sidebarToggle)
        .overlay(alignment: .topLeading) {
            if listViewModel.isDisplayMenuPresented {
                DisplayModeMenu(viewModel: listViewModel, close: { listViewModel.isDisplayMenuPresented = false })
                    .padding(.leading, AppSizes.sidebarIdealWidth - 44)
                    .padding(.top, 21)
                    .transition(.opacity)
            }
        }
        .task {
            LegacySampleDataCleanup.removeLegacySampleDataIfNeeded(in: modelContext)
            listViewModel.attach(context: modelContext)
            listViewModel.reload()
        }
    }
}
