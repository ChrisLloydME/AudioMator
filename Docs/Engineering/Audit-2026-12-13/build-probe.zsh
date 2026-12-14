#!/bin/zsh
# Link the existing Debug test build's objects into an isolated CLI.
# Run from the repository root after the serial app-hosted build.
set -euo pipefail

audit_dir=Docs/Engineering/Audit-2026-12-13
scratch_dir=.tmp/audit-2026-12-13
products=.deriveddata-codex/Build/Products/Debug
intermediates=.deriveddata-codex/Build/Intermediates.noindex
architecture=$(uname -m)
app_objects="$intermediates/AudioMator.build/Debug/AudioMator.build/Objects-normal/$architecture"
bridge_headers=.deriveddata-codex/SourcePackages/checkouts/TagLibAudioMetadata/Sources/CTagLibBridge/include
objects=("$app_objects"/*.o)
package_frameworks=("$products"/PackageFrameworks/TagLibAudioMetadata_*_PackageProduct.framework)
package_framework_name=${package_frameworks[1]:t:r}
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
sdk=$(xcrun --sdk macosx --show-sdk-path)
profile_runtime=$(xcrun clang --print-file-name=libclang_rt.profile_osx.a)
mkdir -p "$scratch_dir/module-cache"

xcrun swiftc -sdk "$sdk" -target "$architecture-apple-macos15.0" -parse-as-library \
    -module-cache-path "$scratch_dir/module-cache" -I "$products" \
    -F "$products" -F "$products/PackageFrameworks" -Xcc "-I$bridge_headers" \
    -Xcc "-fmodule-map-file=$intermediates/GeneratedModuleMaps/CTagLibBridge.modulemap" \
    -Xcc "-fmodule-map-file=$intermediates/GeneratedModuleMaps/CTagLibBridgeInternalAPI.modulemap" \
    -framework "$package_framework_name" -framework Sparkle \
    -Xlinker -rpath -Xlinker "$PWD/$products" \
    -Xlinker -rpath -Xlinker "$PWD/$products/PackageFrameworks" \
    "$audit_dir/Probe.swift" ${objects:#*/AudioMatorApp.o} "$profile_runtime" \
    -o "$scratch_dir/probe"
