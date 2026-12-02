import SwiftUI
import AppKit

struct MessageActionBar: View {
    let content: String
    let title: String
    @State private var shareURL: URL?

    var body: some View {
        HStack(spacing: AppSpacing.xSmall) {
            Group {
                if let shareURL {
                    ShareLink(item: shareURL) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15))
                            .frame(width: AppSizes.messageActionHeight, height: AppSizes.messageActionHeight)
                    }
                } else {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 15))
                        .frame(width: AppSizes.messageActionHeight, height: AppSizes.messageActionHeight)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Share")
            .onAppear {
                guard shareURL == nil else { return }
                shareURL = try? ResponsePDFExporter.pdfFileURL(title: title, content: content)
            }
            Menu {
                Button("Copy") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(content, forType: .string)
                }
                Button("Report a Concern") {}
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15))
                    .frame(width: AppSizes.messageActionHeight, height: AppSizes.messageActionHeight)
            }
            .menuIndicator(.hidden)
            .menuStyle(.borderlessButton)
            .accessibilityLabel("More actions")
        }
        .padding(AppSpacing.xSmall)
        .background(AppColors.card, in: Capsule())
        .overlay(Capsule().stroke(AppColors.separator, lineWidth: AppSpacing.hairline))
    }
}
