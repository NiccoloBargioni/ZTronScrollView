#!/usr/bin/env python3
"""d76:swiftui lead 1: every public SwiftUI / SwiftUICore declaration (Xcode 27.0 iOS SDK) that could change the raster
density of a subtree or re-rasterize it under a transform, with its availability (nearest @available above it)."""
import re, sys
files = sys.argv[1:3]
pats = [r'func drawingGroup\(', r'func compositingGroup\(', r'func geometryGroup\(', r'func visualEffect\(',
        r'func layerEffect\(', r'func distortionEffect\(', r'func colorEffect\(', r'struct Canvas<', r'public struct GraphicsContext',
        r'func drawLayer\(', r'func resolve\(_ text', r'func resolveSymbol', r'final public class ImageRenderer', r'var scale: ',
        r'func render\(rasterizationScale', r'protocol TextRenderer', r'func textRenderer', r'var displayPadding',
        r'func contentTransition\(', r'static var interpolate', r'func allowedDynamicRange', r'public struct Shader ',
        r'public struct ShaderLibrary', r'var displayScale: ', r'var pixelLength', r'func scaleEffect\(', r'func transformEffect\(',
        r'func projectionEffect\(', r'func rotation3DEffect\(', r'protocol GeometryEffect', r'struct _RendererConfiguration',
        r'var drawsPlatformViews', r'var _rendererConfiguration', r'func dynamicTypeSize\(', r'func textScale\(',
        r'func minimumScaleFactor\(', r'var fontResolutionContext', r'struct Context', r'func interpolation\(', r'func antialiased\(',
        r'func symbolEffect\(', r'func imageScale\(', r'func blur\(radius', r'func shadow\(color', r'func mask<', r'func mask\(',
        r'func luminanceToAlpha', r'func clipShape', r'func _scaleEffect', r'func scaledToFit', r'func matchedGeometryEffect',
        r'func containerRelativeFrame\(', r'protocol VisualEffect', r'func layerEffect<', r'func _drawingGroup']
for f in files:
    lines = open(f, encoding='utf-8', errors='replace').read().split('\n')
    mod = 'SwiftUICore' if 'SwiftUICore' in f else 'SwiftUI'
    seen = set()
    for i, l in enumerate(lines):
        for p in pats:
            if re.search(p, l):
                av = ''
                for j in range(i, max(0, i - 40), -1):
                    m = re.search(r'@available\(([^)]*)\)', lines[j])
                    if m and 'iOS' in m.group(1):
                        av = re.search(r'iOS[ ,][^,]*', m.group(1)).group(0); break
                    if m and 'unavailable' in m.group(1):
                        continue
                key = (p, l.strip()[:150])
                if key in seen: continue
                seen.add(key)
                print(f"{mod}:{i+1}\t[{av}]\t{l.strip()[:170]}")
