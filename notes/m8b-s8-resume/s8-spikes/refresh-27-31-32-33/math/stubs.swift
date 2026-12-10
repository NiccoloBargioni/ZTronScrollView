import SwiftUI
enum ZTronRefreshStyle: Equatable { case system, `default` }
struct ZTronRefreshState { enum Mode: Equatable { case notRefreshing, pulling, refreshing } }
enum RefreshEngine { enum RetractLook: Equatable { case pull, spinner } }
// The current holdsPlacement (HEAD 09226f4)
func holdsOld(mode: ZTronRefreshState.Mode, retract: RefreshEngine.RetractLook?, overlay: Bool, band: Bool, style: ZTronRefreshStyle) -> Bool {
    mode == .refreshing || (retract == .spinner && (!overlay || (band && style == .system)))
}
