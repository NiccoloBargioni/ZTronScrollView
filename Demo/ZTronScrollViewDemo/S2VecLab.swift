import SwiftUI
import QuartzCore
import os

/// cost2-S (scratch): the first animation of an Animatable modifier, by animatable-data kind, in plain SwiftUI.
/// `-ZTronScreen s2vec -S2Kind cg|vec|pair|vec2 [-S2N <modifiers>]`: rows offset by `-S2N` (default 1) DISTINCT modifier
/// types animated 1 s after appear (`-ZTronSpikePullDelay`), 1 s long, back after 2 s. cg = CGFloat, vec = a 7-scalar custom
/// VectorArithmetic (ContentTransform's shape), pair = AnimatablePair<CGFloat, CGFloat>.
struct S2Vec: VectorArithmetic {
    var a: CGFloat = 0, b: CGFloat = 0, c: CGFloat = 0, d: CGFloat = 0, e: CGFloat = 0, f: CGFloat = 0, g: CGFloat = 0
    static var zero: S2Vec { S2Vec() }
    static func + (l: Self, r: Self) -> Self { Self(a: l.a + r.a, b: l.b + r.b, c: l.c + r.c, d: l.d + r.d, e: l.e + r.e, f: l.f + r.f, g: l.g + r.g) }
    static func - (l: Self, r: Self) -> Self { Self(a: l.a - r.a, b: l.b - r.b, c: l.c - r.c, d: l.d - r.d, e: l.e - r.e, f: l.f - r.f, g: l.g - r.g) }
    mutating func scale(by k: Double) { let k = CGFloat(k); a *= k; b *= k; c *= k; d *= k; e *= k; f *= k; g *= k }
    var magnitudeSquared: Double { Double(a * a + b * b + c * c + d * d + e * e + f * f + g * g) }
}
struct S2CG<Tag>: GeometryEffect {
    var y: CGFloat
    var animatableData: CGFloat { get { y } set { y = newValue } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 0, y: y)) }
}
struct S2V<Tag>: GeometryEffect {
    var y: CGFloat
    var animatableData: S2Vec { get { S2Vec(a: y) } set { y = newValue.a } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 0, y: y)) }
}
struct S2P<Tag>: GeometryEffect {
    var y: CGFloat
    var animatableData: AnimatablePair<CGFloat, CGFloat> { get { .init(y, 0) } set { y = newValue.first } }
    func effectValue(size: CGSize) -> ProjectionTransform { ProjectionTransform(CGAffineTransform(translationX: 0, y: y)) }
}
enum T1 {}; enum T2 {}; enum T3 {}; enum T4 {}

struct S2VecScreen: View {
    let kind = Spike28Lab.arg("-S2Kind") ?? "cg"
    let n = Int(Spike28Lab.arg("-S2N") ?? "1") ?? 1
    @State private var y: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<12, id: \.self) { i in
                Text("Row \(i)").frame(maxWidth: .infinity, minHeight: 60).background(i % 2 == 0 ? Color.yellow : Color.green)
            }
        }
        .modifier(Mod(kind: kind, n: n, y: y))
        .task {
            VerifyLab.start()
            let delay = Spike28Lab.arg("-ZTronSpikePullDelay").flatMap(Double.init) ?? 1
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            print(String(format: "SPIKE28 pull start t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) { y = 100 }
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            print(String(format: "SPIKE28 release start t=%.4f", CACurrentMediaTime()))
            withAnimation(.easeInOut(duration: 1)) { y = 0 }
        }
    }

    struct Mod: ViewModifier {
        let kind: String, n: Int, y: CGFloat
        @ViewBuilder func body(content: Content) -> some View {
            switch kind {
            case "vec": content.modifier(S2V<T1>(y: y)).modifier(S2V<T2>(y: n > 1 ? y : 0)).modifier(S2V<T3>(y: n > 2 ? y : 0)).modifier(S2V<T4>(y: n > 3 ? y : 0))
            case "pair": content.modifier(S2P<T1>(y: y)).modifier(S2P<T2>(y: n > 1 ? y : 0)).modifier(S2P<T3>(y: n > 2 ? y : 0)).modifier(S2P<T4>(y: n > 3 ? y : 0))
            default: content.modifier(S2CG<T1>(y: y)).modifier(S2CG<T2>(y: n > 1 ? y : 0)).modifier(S2CG<T3>(y: n > 2 ? y : 0)).modifier(S2CG<T4>(y: n > 3 ? y : 0))
            }
        }
    }
}
