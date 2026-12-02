import SwiftUI

struct ConversationRowView: View {
    let conversation: Conversation
    let preview: String
    let thumbnail: Attachment?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: AppSpacing.small) {
                VStack(alignment: .leading, spacing: AppSpacing.xSmall) {
                    Text(conversation.title)
                        .font(AppFonts.sidebarTitle)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    if !preview.isEmpty {
                        Text(preview)
                            .font(AppFonts.sidebarPreview)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                }
                Spacer(minLength: AppSpacing.small)
                if let thumbnail {
                    AttachmentImageView(attachment: thumbnail)
                        .frame(width: AppSizes.thumbnailSmall, height: AppSizes.thumbnailSmall)
                        .clipShape(RoundedRectangle(cornerRadius: AppSizes.radiusSmall, style: .continuous))
                }
            }
            .padding(.horizontal, AppSpacing.small)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous)
                    .fill(isSelected ? AppColors.selectedRow : Color.clear)
                    .scaleEffect(y: 10 / 9)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(conversation.title)
    }
}
