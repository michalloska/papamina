#!/bin/bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "$0")" && pwd)
output_dir="$project_dir/build"
plist="$project_dir/Info.plist"
app_name=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$plist")
executable=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$plist")
mkdir -p "$output_dir"
staging_dir=$(mktemp -d "$output_dir/.build.XXXXXX")
trap 'rm -rf -- "$staging_dir"' EXIT

app="$staging_dir/$app_name.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$plist" "$app/Contents/Info.plist"
cp "$project_dir"/Resources/{Pope.png,AppIcon.icns} "$app/Contents/Resources"
/usr/bin/plutil -lint "$app/Contents/Info.plist"

sdk=$(xcrun --sdk macosx --show-sdk-path)
for architecture in arm64 x86_64; do
    xcrun swiftc -swift-version 6 -O -sdk "$sdk" \
        -target "$architecture-apple-macosx13.0" \
        -module-cache-path "$staging_dir/module-cache-$architecture" \
        -import-objc-header "$project_dir/Sources/PowerConstants.h" \
        -framework IOKit -framework ServiceManagement \
        "$project_dir"/Sources/*.swift -o "$staging_dir/$executable-$architecture"
done

xcrun lipo -create "$staging_dir/$executable-arm64" "$staging_dir/$executable-x86_64" \
    -output "$app/Contents/MacOS/$executable"
/usr/bin/codesign --force --sign - --timestamp=none "$app"
/usr/bin/codesign --verify --strict "$app"

if [[ -e "$output_dir/$app_name.app" ]]; then
    mv "$output_dir/$app_name.app" "$staging_dir/previous.app"
fi
mv "$app" "$output_dir/$app_name.app"
printf '%s\n' "$output_dir/$app_name.app"
