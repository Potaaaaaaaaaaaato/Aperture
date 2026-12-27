#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Never download the historical nonfree MPVKit release.
archive_path="${APERTURE_MPV_ARCHIVE:-.local/dependencies/MPVKit-0.41.0-av5-gpl.zip}"
receipt="${APERTURE_MPV_RECEIPT:-${archive_path}.json}"
if [[ ! -f "$archive_path" || ! -f "$receipt" ]]; then
    echo 'GPL engine missing. Run python3 Scripts/Distribution/build_mpv.py first.' >&2
    exit 1
fi
python3 Scripts/Distribution/verify_mpv.py "$archive_path" "$receipt"
mkdir -p Vendor
unzip -qo "$archive_path" -d Vendor
printf '%s\n' 'MPVKit GPL: verified iOS/tvOS device and simulator slices installed.'
