import SwiftUI

struct SiriWatermarkView: View {
    var body: some View {
        Image(systemName: "siri")
            .resizable()
            .scaledToFit()
            .frame(width: AppSizes.siriWatermark, height: AppSizes.siriWatermark)
            .fontWeight(.light)
            .foregroundStyle(AppColors.watermark)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
    }
}
