import AppKit
import SwiftUI

enum AppColors {
    static let sidebarBackground = dynamic(
        light: NSColor(calibratedRed: 0.91, green: 0.91, blue: 0.91, alpha: 1),
        dark: NSColor(calibratedRed: 0.16, green: 0.16, blue: 0.17, alpha: 1)
    )
    static let detailBackground = dynamic(
        light: NSColor.white,
        dark: NSColor(calibratedRed: 0.075, green: 0.075, blue: 0.085, alpha: 1)
    )
    static let selectedRow = dynamic(
        light: NSColor(calibratedWhite: 0.805, alpha: 1),
        dark: NSColor(calibratedWhite: 0.30, alpha: 1)
    )
    static let hoverRow = dynamic(
        light: NSColor(calibratedWhite: 0.88, alpha: 1),
        dark: NSColor(calibratedWhite: 0.25, alpha: 1)
    )
    static let card = dynamic(
        light: NSColor(calibratedWhite: 0.96, alpha: 1),
        dark: NSColor(calibratedWhite: 0.17, alpha: 1)
    )
    static let userBubble = dynamic(
        light: NSColor(calibratedWhite: 0.91, alpha: 1),
        dark: NSColor(calibratedWhite: 0.24, alpha: 1)
    )
    static let menuFillLeading = dynamic(
        light: NSColor(calibratedWhite: 0.94, alpha: 1),
        dark: NSColor(calibratedWhite: 0.17, alpha: 1)
    )
    static let menuFillTrailing = dynamic(
        light: NSColor(calibratedWhite: 0.984, alpha: 1),
        dark: NSColor(calibratedWhite: 0.20, alpha: 1)
    )
    static let composerFill = dynamic(
        light: NSColor(calibratedWhite: 0.985, alpha: 1),
        dark: NSColor(calibratedWhite: 0.15, alpha: 1)
    )
    static let codeFill = dynamic(
        light: NSColor(calibratedRed: 0.972, green: 0.972, blue: 0.985, alpha: 1),
        dark: NSColor(calibratedRed: 0.13, green: 0.13, blue: 0.15, alpha: 1)
    )
    static let tableStripe = dynamic(
        light: NSColor(calibratedWhite: 0.972, alpha: 1),
        dark: NSColor(calibratedWhite: 0.15, alpha: 1)
    )
    static let separator = dynamic(
        light: NSColor(calibratedWhite: 0.84, alpha: 1),
        dark: NSColor(calibratedWhite: 0.30, alpha: 1)
    )
    static let watermark = dynamic(
        light: NSColor(calibratedWhite: 0.90, alpha: 1),
        dark: NSColor(calibratedWhite: 0.26, alpha: 1)
    )
    static let syntaxKeyword = Color(red: 0.55, green: 0.18, blue: 0.68)
    static let syntaxString = Color(red: 0.74, green: 0.16, blue: 0.16)
    static let syntaxPlain = Color.primary

    private static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        }))
    }
}
