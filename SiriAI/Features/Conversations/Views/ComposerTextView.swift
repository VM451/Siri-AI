import AppKit
import SwiftUI

struct ComposerTextView: NSViewRepresentable {
    @Binding var text: String
    let onSubmit: () -> Void

    func makeNSView(context: Context) -> ComposerNSTextView {
        let view = ComposerNSTextView()
        ComposerNSTextView.active = view
        view.delegate = context.coordinator
        view.onSubmit = onSubmit
        view.font = NSFont.systemFont(ofSize: 15)
        view.textColor = .labelColor
        view.drawsBackground = false
        view.isRichText = false
        view.importsGraphics = false
        view.usesFindPanel = false
        view.isAutomaticQuoteSubstitutionEnabled = false
        view.isAutomaticDashSubstitutionEnabled = false
        view.isAutomaticTextReplacementEnabled = false
        view.textContainerInset = .zero
        view.textContainer?.lineFragmentPadding = 0
        view.textContainer?.widthTracksTextView = true
        view.isVerticallyResizable = true
        view.isHorizontallyResizable = false
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return view
    }

    func updateNSView(_ view: ComposerNSTextView, context: Context) {
        view.onSubmit = onSubmit
        if view.string != text {
            view.string = text
            view.invalidateIntrinsicContentSize()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        @Binding var text: String

        init(text: Binding<String>) {
            _text = text
        }

        func textDidChange(_ notification: Notification) {
            guard let view = notification.object as? NSTextView else { return }
            text = view.string
            view.invalidateIntrinsicContentSize()
        }
    }
}

final class ComposerNSTextView: NSTextView {
    static weak var active: ComposerNSTextView?
    var onSubmit: (() -> Void)?

    override var intrinsicContentSize: NSSize {
        guard let layoutManager, let textContainer else { return super.intrinsicContentSize }
        layoutManager.ensureLayout(for: textContainer)
        let height = ceil(layoutManager.usedRect(for: textContainer).height)
        return NSSize(width: NSView.noIntrinsicMetric, height: max(19, height))
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        invalidateIntrinsicContentSize()
    }

    override func doCommand(by commandSelector: Selector) {
        if commandSelector == #selector(NSText.insertNewline(_:)) && !NSEvent.modifierFlags.contains(.shift) {
            onSubmit?()
            return
        }
        super.doCommand(by: commandSelector)
    }
}
