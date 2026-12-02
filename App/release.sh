#!/bin/bash
# Archives Wortuhr (Release) and uploads it to App Store Connect / TestFlight, signed automatically
# with team H2TPCP2Q8W (Xcode must be signed in to that developer account: Settings › Accounts).
# Version and build number come from project.yml (MARKETING_VERSION, CURRENT_PROJECT_VERSION).
# Usage (from the repository root):
#   bash App/release.sh          macOS and iOS
#   bash App/release.sh mac      macOS only
#   bash App/release.sh ios      iOS only
set -euo pipefail
cd "$(dirname "$0")"
TEAM=H2TPCP2Q8W
WHICH="${1:-both}"

xcodegen generate > /dev/null
rm -rf build/release; mkdir -p build/release
cat > build/release/ExportOptions.plist <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>$TEAM</string>
  <key>signingStyle</key><string>automatic</string>
  <key>uploadSymbols</key><true/>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict></plist>
PLIST

release() {   # $1 = mac | ios, $2 = xcodebuild destination
  local archive="build/release/Wortuhr-$1.xcarchive"
  echo "▸ $1: archiving"
  xcodebuild -project Wortuhr.xcodeproj -scheme Wortuhr -configuration Release \
    -destination "$2" -archivePath "$archive" -allowProvisioningUpdates DEVELOPMENT_TEAM="$TEAM" archive 2>&1 \
    | grep -E "error:|warning: .*(sign|provision)|ARCHIVE" || true
  [ -d "$archive" ] || { echo "** $1: archive failed **"; exit 1; }
  plutil -p "$archive/Info.plist" | grep -E "CFBundleShortVersionString|CFBundleVersion" || true
  echo "▸ $1: uploading to App Store Connect"
  xcodebuild -exportArchive -archivePath "$archive" -exportPath "build/release/export-$1" \
    -exportOptionsPlist build/release/ExportOptions.plist -allowProvisioningUpdates 2>&1 \
    | grep -E "error|Upload|uploaded|EXPORT" | tail -15
}

case "$WHICH" in
  mac)  release mac "generic/platform=macOS" ;;
  ios)  release ios "generic/platform=iOS" ;;
  both) release mac "generic/platform=macOS"; release ios "generic/platform=iOS" ;;
  *)    echo "usage: bash App/release.sh [mac|ios]"; exit 1 ;;
esac
echo "▸ done – App Store Connect needs 5–30 minutes to process the build, then it appears in TestFlight."
