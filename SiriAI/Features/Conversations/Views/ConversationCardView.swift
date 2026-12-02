import SwiftUI

struct ConversationCardView: View {
    let conversation: Conversation
    let preview: String
    let thumbnail: Attachment?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        cardContent
            .frame(width: AppSizes.gridCardWidth, alignment: .leading)
            .frame(height: 180)
            .clipShape(RoundedRectangle(cornerRadius: AppSizes.radiusCard, style: .continuous))
            .background(AppColors.card, in: RoundedRectangle(cornerRadius: AppSizes.radiusCard, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: AppSizes.radiusCard, style: .continuous)
                    .stroke(isSelected ? Color.primary.opacity(0.25) : AppColors.separator, lineWidth: AppSpacing.hairline)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppSizes.radiusCard, style: .continuous))
            .onTapGesture(perform: action)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(conversation.title)
            .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var cardContent: some View {
        if thumbnail == nil {
            VStack(alignment: .leading, spacing: AppSpacing.xxSmall) {
                Text(dateLabel)
                    .font(AppFonts.sidebarDate)
                    .foregroundStyle(.secondary)
                Text("\u{00AD}" + conversation.title)
                    .font(.system(size: 16, weight: .bold))
                    .lineSpacing(-2)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(preview)
                    .font(AppFonts.gridPreview)
                    .foregroundStyle(.secondary)
                    .lineSpacing(-3)
                    .lineLimit(4)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, AppSpacing.large + AppSpacing.xSmall)
            .padding(.top, AppSpacing.xxLarge - AppSpacing.xSmall)
            .padding(.bottom, AppSpacing.large)
        } else if let thumbnail {
            AttachmentImageView(attachment: thumbnail)
                .frame(width: AppSizes.gridCardWidth, height: 180)
                .clipped()
        }
    }

    private var dateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(conversation.updatedAt) {
            return conversation.updatedAt.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        }
        if let days = calendar.dateComponents([.day], from: conversation.updatedAt, to: Date()).day, days < 7 {
            return conversation.updatedAt.formatted(.dateTime.weekday(.wide))
        }
        let buddhist = Calendar(identifier: .buddhist)
        let parts = buddhist.dateComponents([.day, .month, .year], from: conversation.updatedAt)
        return String(format: "%02d/%02d/%04d BE", parts.day ?? 0, parts.month ?? 0, parts.year ?? 0)
    }
}
