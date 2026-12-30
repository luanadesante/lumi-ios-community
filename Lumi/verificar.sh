#!/bin/sh
set -eu
cd "$(dirname "$0")"
sdk="$(xcrun --sdk iphonesimulator --show-sdk-version)"
if [ "${sdk%%.*}" -ge 27 ]; then
  set -- 'SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) LUMI_XL'
else
  set --
fi
xcodebuild -project Lumi.xcodeproj -target Lumi -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO "$@" build
