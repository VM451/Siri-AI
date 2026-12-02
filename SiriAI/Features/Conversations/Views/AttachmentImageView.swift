import AppKit
import SwiftUI

struct AttachmentImageView: View {
    let attachment: Attachment

    var body: some View {
        if let data = attachment.data, let image = NSImage(data: data) {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            ZStack {
                AppColors.card
                Image(systemName: "doc")
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
