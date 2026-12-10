#!/usr/bin/env bash
# Regenerates the Xcode project that gets committed, then pins it to iOS. xtool's project is
# written for its own builder: Xcode reads SDKROOT=auto as a Mac app, and without ONLY_ACTIVE_ARCH
# the app target also links an x86_64 slice for which the package (arm64 only) has no objects,
# so the link fails with an undefined _main.
set -euo pipefail
cd "$(dirname "$0")"
# Linux Swift toolchain; set SWIFT_BIN to use another one.
export PATH="${SWIFT_BIN:-$HOME/.local/opt/swift-6.4.2-RELEASE-ubuntu24.04/usr/bin}:$HOME/.local/bin:$PATH"
xtool2 dev generate-xcode-project
python3 - xtool/.xtool-tmp/*.xcodeproj/project.pbxproj <<'EOF'
import re, sys
path = sys.argv[1]
s = open(path).read()
s = s.replace("SDKROOT = auto;", "ONLY_ACTIVE_ARCH = YES;\n\t\t\t\tSDKROOT = iphoneos;")
s = re.sub(r"SUPPORTED_PLATFORMS = \([^)]*\);",
           'SUPPORTED_PLATFORMS = "iphoneos iphonesimulator";', s)
open(path, "w").write(s)
EOF
