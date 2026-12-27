#!/usr/bin/env python3
"""Verify a complete unsigned IPA delivery before uploading its single artifact."""
import argparse
import hashlib
import json
from pathlib import Path
import plistlib
import tarfile
import zipfile

from sources import ROOT, digest


def verify(directory):
    info = plistlib.loads((ROOT / 'Configuration/Info-iOS.plist').read_bytes())
    version, build = info['CFBundleShortVersionString'], info['CFBundleVersion']
    ipas = [f'Aperture-{platform}-{version}-{build}-unsigned.ipa' for platform in ('iOS', 'tvOS')]
    required = set(ipas + ['Aperture-sources.tar.gz', 'ThirdParty-sources.tar.gz',
                          'Licenses.tar.gz', 'MPVKit-build.json', 'CREDITS.txt',
                          'THIRD_PARTY_NOTICES.md', 'LICENSE', 'DISTRIBUTION.md'])
    actual = {p.name for p in directory.iterdir()}
    if actual != required | {'SHA256SUMS'}:
        raise RuntimeError(f'Incomplete or unexpected delivery: missing={sorted(required-actual)}, extra={sorted(actual-required-{"SHA256SUMS"})}')
    expected = {}
    for line in (directory / 'SHA256SUMS').read_text().splitlines():
        checksum, name = line.split('  ', 1)
        if name in expected or name not in required or len(checksum) != 64:
            raise RuntimeError('Invalid checksum manifest')
        expected[name] = checksum
    if set(expected) != required:
        raise RuntimeError('Checksum manifest does not cover every delivered file')
    for name, checksum in expected.items():
        path = directory / name
        if path.is_symlink() or not path.is_file() or digest(path) != checksum:
            raise RuntimeError('Checksum mismatch: ' + name)
    credits = (ROOT / 'Sources/Aperture/Resources/ApplicationCredits.txt').read_bytes()
    if (directory / 'CREDITS.txt').read_bytes() != credits:
        raise RuntimeError('Stale credits')
    for name, source in [('LICENSE', ROOT / 'LICENSE'),
                         ('THIRD_PARTY_NOTICES.md', ROOT / 'THIRD_PARTY_NOTICES.md'),
                         ('DISTRIBUTION.md', ROOT / 'docs/DISTRIBUTION.md')]:
        if (directory / name).read_bytes() != source.read_bytes():
            raise RuntimeError('Stale legal document: ' + name)
    provenance = json.loads((ROOT / 'Licenses/demo-provenance.json').read_text())
    demo_hash = digest(ROOT / 'Sources/Aperture/Resources/sample.mp4')
    if provenance['embedded']['sha256'] != demo_hash:
        raise RuntimeError('Demo provenance does not match the embedded media')
    receipt = json.loads((directory / 'MPVKit-build.json').read_text())
    if not receipt.get('gpl') or receipt.get('nonfree') is not False:
        raise RuntimeError('Unverified GPL engine')
    for name, key in [('sources.lock.json', 'sources_lock_sha256'), ('engine.lock.json', 'engine_lock_sha256')]:
        if receipt[key] != digest(ROOT / 'Scripts/Distribution' / name):
            raise RuntimeError('Engine receipt/source lock mismatch')
    for name in ipas:
        with zipfile.ZipFile(directory / name) as archive:
            if archive.testzip() is not None:
                raise RuntimeError('Damaged IPA: ' + name)
            members = archive.namelist()
            if any(Path(n).is_absolute() or '..' in Path(n).parts for n in members):
                raise RuntimeError('Unsafe IPA path')
            roots = {n.split('/')[1] for n in members if n.startswith('Payload/') and len(n.split('/')) > 2}
            if len(roots) != 1:
                raise RuntimeError('IPA must contain exactly one application')
            prefix = 'Payload/' + next(iter(roots)) + '/'
            if prefix + 'embedded.mobileprovision' in members:
                raise RuntimeError('Unexpected personal provisioning profile')
            if archive.read(prefix + 'ApplicationCredits.txt') != credits:
                raise RuntimeError('IPA credits mismatch')
            if hashlib.sha256(archive.read(prefix + 'sample.mp4')).hexdigest() != demo_hash:
                raise RuntimeError('IPA demonstration mismatch')
            app_info = plistlib.loads(archive.read(prefix + 'Info.plist'))
            platform = 'AppleTVOS' if '-tvOS-' in name else 'iPhoneOS'
            if (app_info['CFBundleShortVersionString'], app_info['CFBundleVersion']) != (version, build):
                raise RuntimeError('IPA version mismatch')
            if app_info['CFBundleSupportedPlatforms'] != [platform]:
                raise RuntimeError('IPA platform mismatch')
    # Source and license archives must contain exactly the current portable inputs.
    # The complete third-party source snapshot is checked by verify_sources.py
    # during packaging; its archive digest is checked above.
    with tarfile.open(directory / 'Aperture-sources.tar.gz') as archive:
        for member in archive.getmembers():
            parts = Path(member.name).parts
            if Path(member.name).is_absolute() or '..' in parts or any(
                p in ('.git', '.local', '.build', 'xcuserdata', 'project.xcworkspace', 'AGENTS.md', 'CADRAGE-GITHUB-LOCAL.md') or p.startswith('TRANSMISSION') for p in parts
            ):
                raise RuntimeError('Private or unsafe application source path: ' + member.name)
        for name in ['Sources/Aperture/Resources/sample.mp4', 'Sources/Aperture/Resources/ApplicationCredits.txt',
                     'Licenses/Pexels-demo.md', 'Licenses/demo-provenance.json', 'LICENSE',
                     'Scripts/Distribution/sources.lock.json', 'Scripts/Distribution/engine.lock.json']:
            if archive.extractfile('Aperture/' + name).read() != (ROOT / name).read_bytes():
                raise RuntimeError('Stale application source: ' + name)
        project = archive.extractfile('Aperture/Aperture.xcodeproj/project.pbxproj').read()
        if b'DEVELOPMENT_TEAM' in project:
            raise RuntimeError('Personal signing team in portable project')
    with tarfile.open(directory / 'Licenses.tar.gz') as archive:
        members = {m.name: m for m in archive.getmembers() if m.isfile()}
        local = {str(p.relative_to(ROOT)): p for p in (ROOT / 'Licenses').rglob('*') if p.is_file()}
        if set(members) != set(local):
            raise RuntimeError('Incomplete license archive')
        for name, path in local.items():
            if archive.extractfile(members[name]).read() != path.read_bytes():
                raise RuntimeError('License archive mismatch: ' + name)
    print(f'Complete unsigned delivery verified: {version} ({build}), two IPA files, two source archives and all licenses.')
    return version, build, expected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--summary', type=Path)
    args = parser.parse_args()
    version, build, checksums = verify(args.directory)
    if args.summary:
        with args.summary.open('a') as summary:
            summary.write(f'## Aperture {version} ({build}) — paquet vérifié\n\n')
            summary.write('IPA iPhone/iPad et Apple TV **non signés**, sources correspondantes et licences réunis dans un seul artefact. Aucun certificat Apple nécessaire à cette compilation.\n\n')
            summary.write('| Fichier | SHA-256 |\n| --- | --- |\n')
            for name, checksum in sorted(checksums.items()):
                summary.write(f'| {name} | `{checksum}` |\n')
            summary.write('\nConserver les sources et licences avec les IPA lors de toute redistribution. Cet artefact expire après la durée configurée (90 jours maximum, selon la politique du dépôt). Aucune Release créée par ce workflow.\n')


if __name__ == '__main__':
    main()
