import SwiftUI

struct GlassCircleButton: View {
    let systemName: String
    let accessibilityLabel: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 16, weight: .regular))
                .frame(width: AppSizes.circularControl, height: AppSizes.circularControl)
                .glassEffect(.regular, in: Circle())
        }
        .buttonStyle(.plain)
        .frame(width: AppSizes.heightStandard, height: AppSizes.heightStandard)
        .contentShape(Rectangle())
        .accessibilityLabel(accessibilityLabel)
    }
}

struct GlassCircleMenu<Content: View>: View {
    let systemName: String
    let accessibilityLabel: String
    @ViewBuilder let content: Content

    var body: some View {
        ZStack {
            Circle()
                .fill(AppColors.composerFill)
                .overlay(Circle().stroke(AppColors.separator, lineWidth: AppSpacing.hairline))
                .frame(width: AppSizes.circularControl, height: AppSizes.circularControl)
            Menu {
                content
            } label: {
                Image(systemName: systemName)
                    .font(.system(size: 17, weight: .regular))
                    .frame(width: AppSizes.circularControl, height: AppSizes.circularControl)
            }
            .menuIndicator(.hidden)
            .menuStyle(.borderlessButton)
        }
        .frame(width: AppSizes.heightStandard, height: AppSizes.heightStandard)
        .contentShape(Rectangle())
        .accessibilityLabel(accessibilityLabel)
    }
}

struct ThinkingIndicator: View {
    private let dotCount = 8

    var body: some View {
        TimelineView(.animation) { context in
            let phase = Int(context.date.timeIntervalSince1970 * 8) % dotCount
            ZStack {
                ForEach(0..<dotCount, id: \.self) { index in
                    Circle()
                        .fill(Color.primary.opacity(opacity(for: index, phase: phase)))
                        .frame(width: AppSpacing.xSmall, height: AppSpacing.xSmall)
                        .offset(position(for: index))
                }
            }
        }
        .frame(width: AppSizes.loadingIndicator, height: AppSizes.loadingIndicator)
        .padding(AppSpacing.small)
        .accessibilityLabel("Siri is thinking")
    }

    private func opacity(for index: Int, phase: Int) -> Double {
        let distance = (index - phase + dotCount) % dotCount
        return max(0.18, 1 - Double(distance) * 0.11)
    }

    private func position(for index: Int) -> CGSize {
        let angle = Double(index) / Double(dotCount) * 2 * .pi - .pi / 2
        let radius = AppSpacing.small
        return CGSize(width: cos(angle) * radius, height: sin(angle) * radius)
    }
}
