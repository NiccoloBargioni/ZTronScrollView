#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// D87's occlusion mark (design docs/design/SHEET-parity.md §5 item 9, build plan §14.2 step 7). From iOS 18 a recognizer from
// `UIGestureRecognizerRepresentable` sits on the viewport, where SwiftUI hit-tests it for us: a drag that starts on an overlay drawn
// above the viewport never reaches it. It reports the touch's timestamp to the view's `SheetProxyBinding`, which hands it to the proxy
// pan's gate (`SheetTouchGate.shouldBegin`: the pan begins when a touch the stamp accepted has a mark with the same time (0.1 ms) and window place), and it
// fails at once, so it never cancels, delays or waits for any other recognizer. A SwiftUI gesture cannot be the mark: a 0 s
// `LongPressGesture` claims the touch (§5 item 9). The recognizer is enabled only while the path is the proxy's, so outside sheets
// it never sees a touch. Public UIKit only. Nothing per frame: one callback per touch sequence.

/// Marks the first touch(es) of a sequence and fails at touch-down, inside `touchesBegan`: it cancels nothing, delays nothing, and
/// nothing can wait on it. It sets no delegate; how SwiftUI relates a representable's recognizer to its own is SwiftUI's. A touch that
/// SwiftUI does not route to the viewport gets no mark, so the proxy's pan refuses it (fail-closed: that touch does not scroll).
final class SheetTouchMarkRecognizer: UIGestureRecognizer {
    /// One call per touch that went down on the viewport: its timestamp and its place in window coordinates (the stamp reads the
    /// same two values from the same `UITouch`, so a touch is known by both, M3a / M3b).
    var onMark: ((TimeInterval, CGPoint) -> Void)?

    override init(target: Any?, action: Selector?) {
        super.init(target: target, action: action)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
    }

    convenience init() { self.init(target: nil, action: nil) }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        for touch in touches { onMark?(touch.timestamp, touch.location(in: nil)) }
        state = .failed
    }
}

/// The mark on the viewport (iOS 18+). Its recognizer exists once per view that holds a proxy route; `isEnabled` follows the path, so a
/// view outside a sheet (or yielding to one) is never marked. `uikit.sheet.mark.made` counts the recognizers (DEBUG).
@available(iOS 18.0, *)
struct SheetTouchMarkGesture: UIGestureRecognizerRepresentable {
    let binding: SheetProxyBinding
    let isEnabled: Bool

    func makeUIGestureRecognizer(context: Context) -> SheetTouchMarkRecognizer {
        let g = SheetTouchMarkRecognizer()
        g.onMark = { [weak binding] time, point in
            MainActor.assumeIsolated { binding?.mark(touchDownAt: time, at: point) }
        }
        g.isEnabled = isEnabled
        #if DEBUG
        ZTronRenderCounters.increment("uikit.sheet.mark.made")
        #endif
        return g
    }

    func updateUIGestureRecognizer(_ g: SheetTouchMarkRecognizer, context: Context) {
        // Written inside SwiftUI's update, not one main-queue hop later (a documented exception to §14.1, as UIKitPanGesture's).
        g.isEnabled = isEnabled
    }
}
#endif
