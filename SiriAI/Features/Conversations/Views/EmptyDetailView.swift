import SwiftUI

struct EmptyDetailView: View {
    let createConversation: () -> Void
    let toggleSearch: () -> Void

    var body: some View {
        Text("No Conversation Selected")
            .font(AppFonts.emptyState)
            .foregroundStyle(AppColors.watermark)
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
}
