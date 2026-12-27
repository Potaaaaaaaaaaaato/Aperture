#!/usr/bin/env python3
"""Reject nonfree, incomplete or unrecorded engine archives before installation."""
import hashlib,json,plistlib,sys,zipfile
from pathlib import Path
archive,receipt=map(Path,sys.argv[1:])
info=json.loads(receipt.read_text())
assert info['sha256']==hashlib.sha256(archive.read_bytes()).hexdigest(), 'MPV archive checksum mismatch'
assert info['gpl'] is True and info['nonfree'] is False, 'Invalid GPL build receipt'
expected={'ios-arm64','ios-arm64_x86_64-simulator','tvos-arm64_arm64e','tvos-arm64_x86_64-simulator'}
with zipfile.ZipFile(archive) as z:
    for name in z.namelist():
        assert not name.startswith('/') and '..' not in Path(name).parts, 'Unsafe archive path'
        assert name.startswith('MPVKit.xcframework/'), 'Unexpected archive content'
    plist=plistlib.loads(z.read('MPVKit.xcframework/Info.plist'))
    libs=plist['AvailableLibraries']
    assert {x['LibraryIdentifier'] for x in libs}==expected, 'Incomplete engine slices'
    for item in libs:
        data=z.read(f'MPVKit.xcframework/{item["LibraryIdentifier"]}/MPVKit.framework/MPVKit')
        assert b'nonfree and unredistributable' not in data and b'--enable-nonfree' not in data, 'Nonfree engine rejected'
        assert b'--enable-gpl' in data and b'--enable-version3' in data, 'GPLv3 configuration missing'
print('GPL archive: checksum, four slices and FFmpeg options verified.')
