import SwiftUI

struct MessageView: View {
    let message: Message
    let showsActions: Bool

    var body: some View {
        if message.role == .user {
            userMessage
        } else {
            assistantMessage
        }
    }

    private var userMessage: some View {
        HStack {
            Spacer(minLength: AppSizes.imageLarge)
            VStack(alignment: .trailing, spacing: AppSpacing.small) {
                ForEach(message.attachments ?? [], id: \.id) { attachment in
                    if attachment.isImage {
                        AttachmentImageView(attachment: attachment)
                            .frame(width: AppSizes.thumbnailMedium, height: AppSizes.thumbnailMedium)
                            .clipShape(RoundedRectangle(cornerRadius: AppSizes.radiusMedium, style: .continuous))
                    }
                }
                Text(message.content)
                    .font(AppFonts.message)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, AppSpacing.large)
                    .padding(.vertical, AppSpacing.medium)
                    .background {
                        ZStack(alignment: .bottomTrailing) {
                            RoundedRectangle(cornerRadius: AppSizes.radiusComposer, style: .continuous)
                                .fill(AppColors.userBubble)
                            BubbleTail()
                                .fill(AppColors.userBubble)
                                .frame(width: AppSpacing.large, height: AppSpacing.medium)
                                .rotationEffect(.degrees(28))
                                .offset(x: -AppSpacing.xxSmall, y: AppSpacing.xSmall)
                        }
                    }
            }
        }
        .frame(maxWidth: AppSizes.chatContentWidth, alignment: .trailing)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var assistantMessage: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            MarkdownRendererView(markdown: message.content)
                .textSelection(.enabled)
            if showsActions {
                MessageActionBar(content: message.content, title: message.conversation?.title ?? "Siri AI Response")
            }
        }
        .frame(maxWidth: AppSizes.chatContentWidth, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
    }
}


private struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
