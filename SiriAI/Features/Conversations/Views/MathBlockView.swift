import SwiftUI

struct MathBlockView: View {
    let latex: String

    var body: some View {
        if latex.contains("\\frac") {
            HStack(alignment: .center, spacing: AppSpacing.small) {
                Text("x =")
                VStack(spacing: AppSpacing.xxSmall) {
                    Text("-b ± √(b² - 4ac)")
                    Rectangle()
                        .fill(Color.primary)
                        .frame(height: AppSizes.ruleThickness)
                    Text("2a")
                }
                .fixedSize(horizontal: true, vertical: false)
            }
            .font(.system(size: 18, design: .serif))
            .frame(maxWidth: .infinity, alignment: .center)
        } else {
            Text(latex)
                .font(.system(size: 16, design: .serif))
                .italic()
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}
