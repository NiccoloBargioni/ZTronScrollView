import SwiftUI

// Conversions between ZTronScrollGeometry and SwiftUI's ScrollGeometry (SPEC S8-4, design M7 §2). Geometry only in M7
// session 1; the phase types follow in session 2. (Named apart from Targets/NativeBridges.swift: one module, one file name.)

@available(iOS 18, *)
extension ZTronScrollGeometry {
    /// A value geometry from SwiftUI's, its `visibleRect` included (which SwiftUI's memberwise init would not reproduce).
    /// Native has no zoom, so `zoomScale` is 1.
    public init(_ native: ScrollGeometry) {
        self.init(snapshot: Self.snapshot(contentOffset: native.contentOffset, contentSize: native.contentSize,
                                          contentInsets: native.contentInsets, containerSize: native.containerSize, zoomScale: 1),
                  alignment: nil, nativeVisibleRect: native.visibleRect)
    }

    /// SwiftUI's geometry for these values (`zoomScale` is dropped: native has none; its `visibleRect` spans
    /// `containerSize`, as SwiftUI's memberwise init computes it).
    public var native: ScrollGeometry {
        ScrollGeometry(contentOffset: contentOffset, contentSize: contentSize, contentInsets: contentInsets,
                       containerSize: containerSize)
    }
}
