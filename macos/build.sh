#!/bin/bash
# Builds the macOS GDExtension of the plugin: the same StoreKit 2 code as the iOS plugin
# (../godot_ios_plugin_iap/godot_plugin/SwiftClass.swift) behind the same singleton,
# "IOSInAppPurchase", as a universal (arm64 and x86_64) dylib in addon/ios_in_app_purchase_macos/bin/.
#
#   macos/build.sh            fetch godot-cpp (once), build it, then the extension
#
# Needs Xcode and scons. Copy addon/ios_in_app_purchase_macos into your project's addons/.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
GODOT_CPP_TAG="${GODOT_CPP_TAG:-godot-4.5-stable}"
MIN_MACOS="${MIN_MACOS:-12.0}"
SWIFT_SRC="$HERE/../godot_ios_plugin_iap/godot_plugin/SwiftClass.swift"
OUT="$HERE/addon/ios_in_app_purchase_macos/bin/libios_in_app_purchase.macos.dylib"
WORK="$HERE/build"

if [ ! -d "$HERE/godot-cpp" ]; then
    git clone --depth 1 -b "$GODOT_CPP_TAG" https://github.com/godotengine/godot-cpp "$HERE/godot-cpp"
fi
CPP_LIB="$HERE/godot-cpp/bin/libgodot-cpp.macos.template_release.universal.a"
if [ ! -f "$CPP_LIB" ]; then
    (cd "$HERE/godot-cpp" && scons platform=macos arch=universal target=template_release \
        macos_deployment_target="$MIN_MACOS" -j"$(sysctl -n hw.ncpu)")
fi

SDK="$(xcrun --sdk macosx --show-sdk-path)"
rm -rf "$WORK"
mkdir -p "$WORK" "$(dirname "$OUT")"
slices=()
for arch in arm64 x86_64; do
    target="$arch-apple-macos$MIN_MACOS"
    dir="$WORK/$arch"
    mkdir -p "$dir"
    xcrun swiftc -sdk "$SDK" -target "$target" -O -parse-as-library -module-name godot_plugin \
        -emit-object -o "$dir/SwiftClass.o" \
        -emit-objc-header-path "$dir/godot_plugin-Swift.h" -emit-clang-header-min-access internal "$SWIFT_SRC"
    for src in in_app_purchase register_types; do
        xcrun clang++ -isysroot "$SDK" -target "$target" -std=c++17 -O2 -fobjc-arc -fPIC \
            -DNDEBUG -DTHREADS_ENABLED -DGDEXTENSION -DMACOS_ENABLED -DUNIX_ENABLED -fno-exceptions -I"$HERE/godot-cpp/include" -I"$HERE/godot-cpp/gen/include" \
            -I"$HERE/godot-cpp/gdextension" -I"$dir" -c "$HERE/src/$src.mm" -o "$dir/$src.o"
    done
    xcrun swiftc -sdk "$SDK" -target "$target" -emit-library -o "$dir/lib.dylib" \
        -Xlinker -install_name -Xlinker @rpath/libios_in_app_purchase.macos.dylib \
        "$dir/SwiftClass.o" "$dir/in_app_purchase.o" "$dir/register_types.o" "$CPP_LIB" \
        -lc++ -framework Foundation -framework StoreKit
    slices+=("$dir/lib.dylib")
done
lipo -create "${slices[@]}" -output "$OUT"
codesign --force --sign - "$OUT"
echo "Built $OUT"
lipo -info "$OUT"
