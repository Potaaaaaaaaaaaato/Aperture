#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
archive_url='https://github.com/streamyfin/MPVKit/releases/download/0.41.0-av5/MPVKit.xcframework.zip'
archive_sha='80a79fbb34b1a3ae84744fe7bb9d365d2a006a5f617460933b7ce777251d3618'
archive_dir=$(mktemp -d "${TMPDIR:-/tmp}/aperture-mpv.XXXXXX")
trap 'rm -rf "$archive_dir"' EXIT
curl --fail --location --retry 2 --connect-timeout 20 --max-time 300 "$archive_url" -o "$archive_dir/mpv.zip"
actual_sha=$(shasum -a 256 "$archive_dir/mpv.zip" | cut -d ' ' -f 1)
if [[ "$actual_sha" != "$archive_sha" ]]; then
    echo 'MPVKit checksum mismatch; the dependency was not installed.' >&2
    exit 1
fi
mkdir -p Vendor
unzip -qo "$archive_dir/mpv.zip" 'MPVKit.xcframework/tvos-*/*' 'MPVKit.xcframework/ios-*/*' 'MPVKit.xcframework/Info.plist' -d Vendor
python3 - <<'PY'
from pathlib import Path
import plistlib
p = Path('Vendor/MPVKit.xcframework/Info.plist')
info = plistlib.loads(p.read_bytes())
info['AvailableLibraries'] = [x for x in info['AvailableLibraries'] if x['SupportedPlatform'] in ('tvos', 'ios')]
p.write_bytes(plistlib.dumps(info))
PY
echo 'MPVKit 0.41.0-av5: iOS and tvOS device and simulator slices ready (local development only; not redistributable).'
