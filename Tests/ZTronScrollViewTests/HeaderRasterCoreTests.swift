import CoreGraphics
import Testing
@testable import ZTronScrollView

/// D76 (SPEC S14 section 3, header raster core): the pure arithmetic of the crisp magnified header.
struct HeaderRasterCoreTests {
    @Test func theFactorIsTheDrawnScaleWhileMagnifiedAndExactlyOneOtherwise() {
        #expect(HeaderRasterMath.factor(1) == 1)
        #expect(HeaderRasterMath.factor(1.000_01) == 1, "within the 1e-5 band of rest")
        #expect(HeaderRasterMath.factor(1.000_011) == 1.000_011)
        #expect(HeaderRasterMath.factor(1.25) == 1.25)
        #expect(HeaderRasterMath.factor(0.5) == 1, "collapse is rest")
        #expect(HeaderRasterMath.factor(0) == 1)
        #expect(HeaderRasterMath.factor(.nan) == 1 && HeaderRasterMath.factor(.infinity) == 1 && HeaderRasterMath.factor(-2) == 1)
    }

    @Test func oneToOneIsWithinOnePercentOnBothAxes() {
        #expect(HeaderRasterMath.isOneToOne(onScreenX: 3.75, onScreenY: 3.75, density: 3.75))
        #expect(HeaderRasterMath.isOneToOne(onScreenX: 3.75 * 1.009, onScreenY: 3.75 * 0.991, density: 3.75))
        let wide: CGFloat = 3.75 * 1.011, short: CGFloat = 3.75 * 0.98
        #expect(HeaderRasterMath.isOneToOne(onScreenX: wide, onScreenY: 3.75, density: 3.75) == false)
        #expect(HeaderRasterMath.isOneToOne(onScreenX: 3.75, onScreenY: short, density: 3.75) == false, "an extra user scale on one axis")
        #expect(HeaderRasterMath.isOneToOne(onScreenX: 3, onScreenY: 3, density: 0) == false, "a zero density never maps 1:1")
        #expect(HeaderRasterMath.isOneToOne(onScreenX: .nan, onScreenY: 3, density: 3) == false)
    }

    @Test func theTieBiasIsAQuarterPixelOnlyWithinTheWindowOfAHalfPixelTie() {
        #expect(HeaderRasterMath.tieBias(originPx: 10.5) == 0.25)
        #expect(HeaderRasterMath.tieBias(originPx: 10.46) == 0.25 && HeaderRasterMath.tieBias(originPx: 10.54) == 0.25)
        #expect(HeaderRasterMath.tieBias(originPx: 10.44) == 0 && HeaderRasterMath.tieBias(originPx: 10.56) == 0)
        #expect(HeaderRasterMath.tieBias(originPx: 10) == 0 && HeaderRasterMath.tieBias(originPx: 10.99) == 0)
        #expect(HeaderRasterMath.tieBias(originPx: -3.5) == 0.25, "negative origins: the fractional part of -3.5 is 0.5")
        #expect(HeaderRasterMath.tieBias(originPx: -3.25) == 0)
    }

    @Test func theContentsRectShiftsByTheBiasOverTheStoreSizeAndFollowsTheFlip() {
        let size = CGSize(width: 100, height: 50)
        let r = HeaderRasterMath.contentsRect(originPx: CGPoint(x: 20.5, y: 30.5), sizePx: size, flipped: false)
        #expect(r == CGRect(x: 0.25 / 100, y: 0.25 / 50, width: 1, height: 1))
        let f = HeaderRasterMath.contentsRect(originPx: CGPoint(x: 20.5, y: 30.5), sizePx: size, flipped: true)
        #expect(f == CGRect(x: 0.25 / 100, y: -0.25 / 50, width: 1, height: 1), "a flipped layer's y shift has the opposite sign")
        #expect(HeaderRasterMath.contentsRect(originPx: CGPoint(x: 20, y: 30), sizePx: size, flipped: true)
                == CGRect(x: 0, y: 0, width: 1, height: 1), "no tie: the unit rect, exactly")
    }

    @Test func theStoreHasAtLeastOnePixelPerAxisAndRoundsUp() {
        #expect(HeaderRasterMath.storePixels(size: CGSize(width: 10.2, height: 4), density: 3) == CGSize(width: 31, height: 12))
        #expect(HeaderRasterMath.storePixels(size: .zero, density: 3) == CGSize(width: 1, height: 1))
        #expect(HeaderRasterMath.storePixels(size: CGSize(width: 0.1, height: 0.1), density: 3) == CGSize(width: 1, height: 1))
    }
}
