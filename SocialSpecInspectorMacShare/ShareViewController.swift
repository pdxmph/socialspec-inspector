import AppKit
import SwiftUI

final class ShareViewController: NSViewController {
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 600))
        preferredContentSize = NSSize(width: 440, height: 600)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        Task { await present() }
    }

    private func present() async {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        let strings = await SharedInput.strings(in: items)
        host(InspectorView(model: InspectorModel(input: strings, loader: .live), onClose: close))
    }

    private func host<Content: View>(_ content: Content) {
        let hosting = NSHostingView(rootView: content)
        hosting.frame = view.bounds
        hosting.autoresizingMask = [.width, .height]
        view.subviews.forEach { $0.removeFromSuperview() }
        view.addSubview(hosting)
    }

    private func close() {
        extensionContext?.completeRequest(returningItems: nil, completionHandler: nil)
    }
}
