#!/bin/zsh
# Builds the release archive for the App Store, as Xcode's Organizer shows it:
# ~/Library/Developer/Xcode/Archives/<date>/Leser <version> (<build>).xcarchive
# Runs the tests first and checks version, architectures, and entitlements of the result.
# Uploading stays with Xcode's Organizer.
set -euo pipefail
cd "${0:A:h}/.."

./test.sh

version=$(sed -n 's/^MARKETING_VERSION = \(.*\)$/\1/p' Config/Leser.xcconfig)
build=$(sed -n 's/^CURRENT_PROJECT_VERSION = \([0-9][0-9]*\)$/\1/p' Config/Leser.xcconfig)
archive="$HOME/Library/Developer/Xcode/Archives/$(date +%Y-%m-%d)/Leser $version ($build).xcarchive"
if [[ -e "$archive" ]]; then
    echo "Das Archiv gibt es schon: $archive" >&2
    echo "Für einen neuen Upload erst ./scripts/bump-build.sh ausführen." >&2
    exit 1
fi

log=.build/archive.log
if ! xcodebuild -project Leser.xcodeproj -scheme Leser -configuration Release \
    -archivePath "$archive" -allowProvisioningUpdates archive > "$log" 2>&1; then
    grep -E "error:" "$log" >&2 || tail -20 "$log" >&2
    echo "Archiv fehlgeschlagen, vollständiges Protokoll: $PWD/$log" >&2
    exit 1
fi

app="$archive/Products/Applications/Leser.app"
# The app in the archive must not show up in "Open With" next to the installed app.
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$lsregister" -u "$app" 2>/dev/null || true

echo "Archiv: $archive"
echo "Version: $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")" \
     "($(/usr/libexec/PlistBuddy -c 'Print CFBundleVersion' "$app/Contents/Info.plist"))," \
     "$(lipo -archs "$app/Contents/MacOS/Leser"),"\
     "$(codesign -dv "$app" 2>&1 | sed -n 's/^TeamIdentifier=//p')"
echo "Berechtigungen:"
codesign -d --entitlements - "$app" 2>/dev/null | grep -oE "com\.apple\.[a-z.-]+" | sed 's/^/  /'
if [[ -n "$(find "$app" -name '*.xctest' -print -quit)" ]]; then
    echo "Achtung: Das Archiv enthält Tests." >&2
    exit 1
fi
