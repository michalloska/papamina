#!/bin/bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "$0")" && pwd)
output_dir="$project_dir/build"
plist="$project_dir/Info.plist"
app_name=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleDisplayName' "$plist")
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$plist")
app="$output_dir/$app_name.app"

if [[ ! -d "$app" ]]; then
    printf 'Run ./build.sh first.\n' >&2
    exit 1
fi

app_plist="$app/Contents/Info.plist"
for key in CFBundleIdentifier CFBundleShortVersionString CFBundleVersion; do
    source_value=$(/usr/libexec/PlistBuddy -c "Print :$key" "$plist")
    built_value=$(/usr/libexec/PlistBuddy -c "Print :$key" "$app_plist")
    if [[ "$source_value" != "$built_value" ]]; then
        printf 'The built app is out of date. Run ./build.sh again.\n' >&2
        exit 1
    fi
done

staging_dir=$(mktemp -d "$output_dir/.package.XXXXXX")
trap 'rm -rf -- "$staging_dir"' EXIT

mkdir "$staging_dir/payload"
/usr/bin/ditto "$app" "$staging_dir/payload/$app_name.app"
/usr/bin/codesign --verify --strict "$staging_dir/payload/$app_name.app"
ln -s /Applications "$staging_dir/payload/Applications"

dmg_name="$app_name-$version.dmg"
/usr/bin/hdiutil create -volname "$app_name" -srcfolder "$staging_dir/payload" \
    -format UDZO -fs HFS+ "$staging_dir/$dmg_name"
/usr/bin/hdiutil verify "$staging_dir/$dmg_name"
mv "$staging_dir/$dmg_name" "$output_dir/$dmg_name"
printf '%s\n' "$output_dir/$dmg_name"
