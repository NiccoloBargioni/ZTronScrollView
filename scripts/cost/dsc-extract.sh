#!/bin/bash
# dsc-extract.sh <RuntimeRoot> <out dir>
# The images of a simulator runtime's dyld shared cache as files under <out dir> (same paths as under the RuntimeRoot), so
# that `atos` can name their functions (attribute.py --dsc). Needed for the runtimes that keep their frameworks only in the
# cache: iOS 27.0 has no SwiftUI / UIKitCore / QuartzCore / CoreFoundation binary on disk (17.5 has them all).
# Uses Xcode's dsc_extractor.bundle (dyld_shared_cache_extract_dylibs_progress) through a ten-line driver built here.
# Several GB and minutes; done once: <out dir>/.extracted marks a finished copy. Host tooling only, nothing in the app.
set -u
root="${1:?RuntimeRoot}"; out="${2:?out dir}"
[ -f "$out/.extracted" ] && exit 0
cache="$root/System/Library/Caches/com.apple.dyld/dyld_sim_shared_cache_arm64"
[ -f "$cache" ] || { echo "dsc-extract: no shared cache at $cache" >&2; exit 2; }
bundle="$(xcode-select -p)/Platforms/iPhoneOS.platform/usr/lib/dsc_extractor.bundle"
[ -f "$bundle" ] || bundle=/usr/lib/dsc_extractor.bundle
[ -f "$bundle" ] || { echo "dsc-extract: no dsc_extractor.bundle" >&2; exit 2; }
mkdir -p "$out" || exit 1
cat > "$out/.dsc_extract.c" <<'EOF'
#include <dlfcn.h>
#include <stdio.h>
int main(int argc, char **argv) {
    if (argc < 4) return 2;
    void *h = dlopen(argv[1], RTLD_LAZY);
    if (!h) { fprintf(stderr, "dsc-extract: dlopen: %s\n", dlerror()); return 2; }
    int (*extract)(const char *, const char *, void (^)(unsigned, unsigned)) =
        (int (*)(const char *, const char *, void (^)(unsigned, unsigned)))dlsym(h, "dyld_shared_cache_extract_dylibs_progress");
    if (!extract) { fprintf(stderr, "dsc-extract: no dyld_shared_cache_extract_dylibs_progress in %s\n", argv[1]); return 2; }
    return extract(argv[2], argv[3], ^(unsigned c, unsigned t) { if (c % 250 == 0) fprintf(stderr, "dsc-extract: %u of %u\n", c, t); });
}
EOF
xcrun clang -fblocks -o "$out/.dsc_extract" "$out/.dsc_extract.c" || exit 1
"$out/.dsc_extract" "$bundle" "$cache" "$out" || { echo "dsc-extract: extraction failed" >&2; exit 1; }
touch "$out/.extracted"
