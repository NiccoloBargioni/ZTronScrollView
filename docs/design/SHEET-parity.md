# SHEET-parity · A ZTronScrollView in a sheet behaves like SwiftUI's ScrollView (SHEET-s4, spike + design, 2026-11-02)

DRAFT — measurements in progress.

**Requirement (D74, user, 2026-11-02).** Inside a SwiftUI `.sheet` a `ZTronScrollView` behaves exactly like SwiftUI's own `ScrollView`, on every OS,
detent and `presentationContentInteraction`, with the live top-edge behaviour included, and a native `TabView` page pager keeps behaving as with a
native `ScrollView`. If pure SwiftUI cannot do it, Introspect, reflection or UIKit may be evaluated, at 100 % test coverage and limited to this case.
SHEET-s3's exclusive pan from iOS 18 was refused because it stops a `TabView` pager from turning on 18.x.

Handoff: `docs/progress/SHEET-s4.md`. Branch `claude/sheet-s4-parity` (spike code: demo and tests only; the library is untouched).
