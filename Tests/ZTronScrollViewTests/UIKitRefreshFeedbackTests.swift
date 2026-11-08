import SwiftUI
import Testing
@testable import ZTronScrollView

/// The refresher's feedback on iOS 15–16 (SPEC S2 D93): every haptic and the announcement go through UIKit when
/// `.sensoryFeedback` is unavailable, here by its forced fallback on the 17+ simulators; on the preferred path nothing
/// reaches UIKit. The coverage gate (`scripts/coverage-uikit.sh`) counts these calls for `Refresh/UIKit/`.
@MainActor
@Suite(.serialized)
struct UIKitRefreshFeedbackTests {
    static let all: [ZTronRefreshHaptic] = [.impact(weight: .light), .impact(weight: .medium, intensity: 0.5),
                                            .impact(weight: .heavy, intensity: 2), .selection, .success, .warning, .error]

    @Test func theForcedFallbackRoutesEveryHapticAndAnnouncementThroughUIKit() {
        withOSPath(.forcedFallback) {
            #expect(RefreshFeedbackPlayer.usesUIKit)
            ZTronRenderCounters.reset()
            for haptic in Self.all { RefreshFeedbackPlayer.play(haptic) }
            RefreshFeedbackPlayer.prepare()                          // the crossing: a prepared light impact is reused
            RefreshFeedbackPlayer.play(.impact(weight: .light))
            RefreshFeedbackPlayer.announce("Refresh cancelled")
            #expect(ZTronRenderCounters.value("refresh.uikit.haptic") == Self.all.count + 1)
            #expect(ZTronRenderCounters.value("refresh.uikit.announce") == 1)
        }
    }

    @Test func thePreferredPathNeverTouchesUIKit() {
        withOSPath(.preferred) {
            guard #available(iOS 17, *) else { return }
            #expect(!RefreshFeedbackPlayer.usesUIKit)
            ZTronRenderCounters.reset()
            RefreshFeedbackPlayer.announce("Refreshing")
            #expect(ZTronRenderCounters.value("refresh.uikit.announce") == 0)
        }
    }

    @Test func theCoordinatorPlaysThroughUIKitWithoutAPulseOnTheFallback() {
        let r = RefreshRig(.forcedFallback, delays: [.top: .delayed(.milliseconds(300))])
        withOSPath(.forcedFallback) {
            ZTronRenderCounters.reset()
            r.touchDown()
            r.finger(toPull: 50)
            r.finger(toPull: 120)                                    // the crossing: `.selection`, prepared light impact
            #expect(ZTronRenderCounters.value("refresh.uikit.haptic") == 1)
            #expect(r.refresh.hapticPulse == RefreshHapticPulse(), "no sensoryFeedback pulse below 17")
        }
        withOSPath(.preferred) {
            guard #available(iOS 17, *) else { return }
            r.finger(toPull: 50)                                     // a cancel: no haptic in the table
            r.finger(toPull: 120)
            #expect(r.refresh.hapticPulse.serial == 1 && r.refresh.hapticPulse.haptic == .selection)
        }
    }

    @Test func theHapticsMapOntoSensoryFeedback() {
        guard #available(iOS 17, *) else { return }
        #expect(ZTronRefreshHaptic.impact(weight: .light).sensory == .impact(weight: .light, intensity: 1))
        #expect(ZTronRefreshHaptic.impact(weight: .medium, intensity: 0.4).sensory == .impact(weight: .medium, intensity: 0.4))
        #expect(ZTronRefreshHaptic.impact(weight: .heavy).sensory == .impact(weight: .heavy, intensity: 1))
        #expect(ZTronRefreshHaptic.selection.sensory == .selection && ZTronRefreshHaptic.success.sensory == .success)
        #expect(ZTronRefreshHaptic.warning.sensory == .warning && ZTronRefreshHaptic.error.sensory == .error)
    }
}
