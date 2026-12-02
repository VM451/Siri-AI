import SwiftUI

struct ConversationSidebarView: View {
    @Bindable var viewModel: ConversationListViewModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: AppSpacing.small) {
                if viewModel.isSearchVisible {
                    TextField("Search conversations", text: $viewModel.searchText)
                        .textFieldStyle(.roundedBorder)
                        .padding(.top, AppSpacing.small)
                }
                if viewModel.displayMode == .list {
                    listSections
                } else {
                    masonryGrid(viewModel.visibleConversations)
                }
            }
            .padding(.horizontal, viewModel.displayMode == .list ? AppSpacing.medium : AppSpacing.large)
            .padding(.bottom, AppSpacing.xLarge)
        }
        .background(AppColors.sidebarBackground)
        .toolbar(removing: .sidebarToggle)
        .overlay(alignment: .top) {
            HStack {
                Spacer()
                GlassCircleButton(systemName: "line.3.horizontal", accessibilityLabel: "Conversation display options") {
                    viewModel.isDisplayMenuPresented.toggle()
                }
            }
            .padding(.horizontal, AppSpacing.xSmall)
            .padding(.top, -42)
        }
    }

    @ViewBuilder
    private var listSections: some View {
        ForEach(viewModel.sections) { section in
            Text(section.title)
                .font(AppFonts.sidebarSection)
                .foregroundStyle(.secondary)
                .padding(.top, AppSpacing.small)
            listRows(section.conversations)
        }
    }

    @ViewBuilder
    private func listRows(_ conversations: [Conversation]) -> some View {
        ForEach(conversations, id: \.id) { conversation in
            ConversationRowView(
                conversation: conversation,
                preview: viewModel.preview(for: conversation),
                thumbnail: viewModel.firstImageAttachment(in: conversation),
                isSelected: conversation.id == viewModel.selectedConversationID
            ) {
                viewModel.select(conversation)
            }
        }
    }

    @ViewBuilder
    private func masonryGrid(_ conversations: [Conversation]) -> some View {
        let left = conversations.enumerated().compactMap { index, conversation in index.isMultiple(of: 2) ? conversation : nil }
        let right = conversations.enumerated().compactMap { index, conversation in index.isMultiple(of: 2) ? nil : conversation }
        HStack(alignment: .top, spacing: AppSpacing.large) {
            VStack(spacing: AppSpacing.large) {
                ForEach(left, id: \.id) { card($0) }
            }
            .frame(width: AppSizes.gridCardWidth)
            VStack(spacing: AppSpacing.large) {
                ForEach(right, id: \.id) { card($0) }
            }
            .frame(width: AppSizes.gridCardWidth)
            .padding(.top, AppSpacing.xxxLarge)
        }
        .padding(.top, AppSpacing.small)
    }

    private func card(_ conversation: Conversation) -> some View {
        ConversationCardView(
            conversation: conversation,
            preview: viewModel.preview(for: conversation),
            thumbnail: viewModel.firstImageAttachment(in: conversation),
            isSelected: conversation.id == viewModel.selectedConversationID
        ) {
            viewModel.select(conversation)
        }
    }
}


struct DisplayModeMenu: View {
    @Bindable var viewModel: ConversationListViewModel
    let close: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            item("Grid", systemImage: "square.grid.2x2", mode: .grid)
            item("List", systemImage: "list.bullet", mode: .list)
        }
        .padding(AppSpacing.xSmall)
        .frame(width: 92)
        .background(
            LinearGradient(
                stops: [
                    .init(color: AppColors.menuFillLeading, location: 0),
                    .init(color: AppColors.menuFillLeading, location: 0.55),
                    .init(color: AppColors.menuFillTrailing, location: 0.62),
                    .init(color: AppColors.menuFillTrailing, location: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            ),
            in: RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous)
                .stroke(AppColors.separator, lineWidth: AppSpacing.hairline)
        )
        .shadow(color: .black.opacity(0.12), radius: AppSpacing.large, y: AppSpacing.small)
    }

    private func item(_ title: String, systemImage: String, mode: ConversationListViewModel.DisplayMode) -> some View {
        Button {
            viewModel.displayMode = mode
            close()
        } label: {
            HStack(spacing: AppSpacing.xSmall) {
                Group {
                    if viewModel.displayMode == mode {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .semibold))
                    }
                }
                .frame(width: 12, alignment: .leading)
                Image(systemName: systemImage)
                    .font(.system(size: 13))
                    .frame(width: 14)
                Text(title)
                    .font(.system(size: 13))
                Spacer()
            }
            .foregroundStyle(.primary)
            .padding(.horizontal, AppSpacing.xSmall)
            .frame(height: 26)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
