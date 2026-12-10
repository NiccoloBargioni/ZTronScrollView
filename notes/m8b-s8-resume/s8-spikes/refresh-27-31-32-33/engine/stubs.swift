import SwiftUI
enum SpikeFlags { nonisolated(unsafe) static var look = true }
enum ZTronScrollAnimation: Equatable { case swiftUI(Animation), uikit }
enum ZTronRefreshTriggerMode: Equatable { case whilePulling, onRelease }
struct ZTronRefreshState { enum Mode: Equatable { case notRefreshing, pulling, refreshing } }
struct ZTronRefreshConfiguration: Equatable {
    var triggerDistance: CGFloat = 100, indicatorHeight: CGFloat = 60, holdOffset: CGFloat? = nil
    var triggerMode: ZTronRefreshTriggerMode = .whilePulling, minimumVisibleTime: TimeInterval = 0.5
    var resetAnimation: ZTronScrollAnimation? = .swiftUI(.easeOut(duration: 0.3))
    var loadMorePadding: CGFloat = 0
}
