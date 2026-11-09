#if canImport(UIKit) && os(iOS)
import SwiftUI
import UIKit

// Scroll-pocket mirror for iOS 26+ (M8-5 option (c), user 2026-11-09; SPEC S2 amendment draft, D98). UIKit draws the scroll
// edge effect with a private filter, so the container lays an empty, disabled `UIScrollView` over its viewport and keeps it
// at the scrolled distances of `EdgeDistances`: UIKit draws its own pocket over our content where and when it would over a
// native scroll view. A UIKit scroll view is not one of SwiftUI's, so the native `onScrollGeometryChange` /
// `onScrollPhaseChange` / `scrollPosition` written above the container never see it (they saw a SwiftUI mirror, measured
// 27.0). Public API only, no walk of the view tree. Every line is a straight forward or a one-branch guard (100 % line
// coverage gate, scripts/coverage-uikit.sh).

/// The mirror's scroll view: its own type, so a test helper that looks for the app's scroll view can skip it.
@available(iOS 26, *)
final class EdgePocketScrollView: UIScrollView {}

/// Holds the mirror's scroll view, created at the first measured mirror: a scroll view laid out before the safe area settles
/// starts "scrolled" by the inset that arrives, and a hard pocket, once shown, stays shown (measured, 27.0).
@available(iOS 26, *)
final class EdgePocketMirrorView: UIView {
    private(set) var scrollView: EdgePocketScrollView?
    /// The content inset written and UIKit's adjusted inset that resulted (set by `apply`).
    private var insets: (content: UIEdgeInsets, adjusted: UIEdgeInsets)?
    /// Where each distance stops (set by `apply`).
    private var caps = UIEdgeInsets.zero
    /// The content size and offset last written.
    private var written = (size: CGSize.zero, offset: CGPoint.zero)
    /// A change of the distances alone moves the scroll view from the cached insets, reading nothing from UIKit.
    var mirror = EdgeDistances() {
        didSet {
            guard mirror != oldValue else { return }
            if mirror.inset == oldValue.inset, insets != nil { applyDistances() } else { apply() }
        }
    }
    var resolved = EdgeEffectResolution(style: EdgeSlots(), hidden: EdgeSlots()) { didSet { if resolved != oldValue { applyStyles() } } }

    /// SwiftUI lays the host out on every frame of a scroll: only a new size re-applies (UIKit's safe area is re-read only
    /// then and in `safeAreaInsetsDidChange`; reading it per frame cost ~30 µs a step, measured 27.0).
    override func layoutSubviews() {
        super.layoutSubviews()
        if scrollView?.frame != bounds { apply() }
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        apply()
    }

    /// Our insets go to the scroll view as its content inset (its own UIKit safe area is 0 in the overlay, measured 27.0),
    /// so its adjusted inset, pocket region and bar threshold equal a native `ScrollView`'s (EdgeEffectTests).
    private func apply() {
        guard mirror.measured else { return }
        let sv = scrollView ?? makeScrollView()
        sv.frame = bounds
        let s = sv.safeAreaInsets, i = mirror.inset, w = window?.safeAreaInsets ?? .zero
        let inset = UIEdgeInsets(top: max(0, i.top - s.top), left: max(0, i.leading - s.left),
                                 bottom: max(0, i.bottom - s.bottom), right: max(0, i.trailing - s.right))
        if sv.contentInset != inset { sv.contentInset = inset }
        // The pocket turns on once the content passes under UIKit's chrome at that edge (status bar, navigation bar; a
        // SwiftUI bar does not count: a 30 pt `safeAreaBar` shows it from 31 pt, measured). That chrome reaches at least
        // the window's safe area, so the threshold is at most our inset minus it.
        caps = UIEdgeInsets(top: max(0, i.top - w.top) + 2, left: max(0, i.leading - w.left) + 2,
                            bottom: max(0, i.bottom - w.bottom) + 2, right: max(0, i.trailing - w.right) + 2)
        insets = (inset, sv.adjustedContentInset)
        written = (sv.contentSize, sv.contentOffset)
        applyDistances()
    }

    /// Past its threshold a distance no longer changes the native pocket (its whole layer tree is the same at 1, 20, 60,
    /// 100 and 300 pt, measured 27.0, soft and hard), so each distance stops at its cap and the scroll view is written
    /// only while one changes below it (an offset write costs ~25 µs, measured 27.0).
    private func applyDistances() {
        guard let sv = scrollView, let (_, a) = insets else { return }
        let top = min(mirror.top, caps.top), bottom = min(mirror.bottom, caps.bottom)
        let leading = min(mirror.leading, caps.left), trailing = min(mirror.trailing, caps.right)
        let size = CGSize(width: max(0, bounds.width - a.left - a.right + leading + trailing),
                          height: max(0, bounds.height - a.top - a.bottom + top + bottom))
        let offset = CGPoint(x: leading - a.left, y: top - a.top)
        guard size != written.size || offset != written.offset else { return }
        written = (size, offset)
        #if DEBUG
        ZTronRenderCounters.increment("edgeMirror.write")
        #endif
        sv.contentSize = size
        sv.contentOffset = offset
    }

    private func makeScrollView() -> EdgePocketScrollView {
        let sv = EdgePocketScrollView(frame: bounds)
        sv.isScrollEnabled = false
        sv.isUserInteractionEnabled = false
        sv.showsVerticalScrollIndicator = false
        sv.showsHorizontalScrollIndicator = false
        sv.scrollsToTop = false
        sv.accessibilityElementsHidden = true
        addSubview(sv)
        scrollView = sv
        applyStyles()
        return sv
    }

    private func applyStyles() {
        guard let sv = scrollView else { return }
        Self.style(sv.topEdgeEffect, resolved, .top)
        Self.style(sv.leftEdgeEffect, resolved, .leading)
        Self.style(sv.bottomEdgeEffect, resolved, .bottom)
        Self.style(sv.rightEdgeEffect, resolved, .trailing)
    }

    static func style(_ effect: UIScrollEdgeEffect, _ resolved: EdgeEffectResolution, _ edge: Edge) {
        effect.style = (resolved.style[edge] ?? .automatic).uiKit
        effect.isHidden = resolved.hidden[edge] ?? false
    }
}

@available(iOS 26, *) @MainActor
extension ZTronScrollEdgeEffectStyle {
    /// What SwiftUI writes on a native `ScrollView`'s `UIScrollView` (measured): `.automatic` stays `.automatic` on 27.0
    /// and becomes `.soft` on 26.5.
    var uiKit: UIScrollEdgeEffect.Style {
        switch self {
        case .automatic: return Self.automaticStyle
        case .soft: return .soft
        case .hard: return .hard
        }
    }

    static var automaticStyle: UIScrollEdgeEffect.Style {
        if #available(iOS 27, *) { return .automatic }
        return .soft
    }
}

/// The mirror in the viewport overlay; `box` hands it each changed `EdgeDistances` from the hot leaf, with no SwiftUI update.
@available(iOS 26, *)
struct EdgePocketMirror: UIViewRepresentable {
    let observer: EdgePocketObserver
    let resolved: EdgeEffectResolution

    func makeUIView(context: Context) -> EdgePocketMirrorView {
        let view = EdgePocketMirrorView()
        view.isUserInteractionEnabled = false
        view.accessibilityElementsHidden = true
        view.resolved = resolved
        observer.connect { [weak view] in view?.mirror = $0 }
        return view
    }

    func updateUIView(_ view: EdgePocketMirrorView, context: Context) {
        view.resolved = resolved
    }
}
#endif
