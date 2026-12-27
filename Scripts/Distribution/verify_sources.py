#!/usr/bin/env python3
"""Verify every file in an offline source bundle against its snapshot manifest."""
import argparse,hashlib,json
from pathlib import Path
import tarfile
from sources import ROOT,digest
p=argparse.ArgumentParser(description=__doc__);p.add_argument('archive',type=Path);args=p.parse_args()
actual={};snapshot=None;lock=None;seen=set()
with tarfile.open(args.archive,'r|gz') as tar:
    for member in tar:
        name=member.name
        assert name.startswith('third-party/') and '..' not in Path(name).parts, 'Unsafe source archive path'
        assert name not in seen,'Duplicate source path';seen.add(name)
        relative=name[len('third-party/'):]
        if member.issym():actual[relative]='symlink:'+member.linkname
        elif member.isfile():
            stream=tar.extractfile(member)
            if relative=='SNAPSHOT.json':snapshot=json.load(stream)
            elif relative=='sources.lock.json':lock=json.load(stream)
            else:
                h=hashlib.sha256()
                for block in iter(lambda:stream.read(1024*1024),b''):h.update(block)
                actual[relative]=h.hexdigest()
        else:raise RuntimeError('Unexpected source archive entry: '+name)
assert snapshot is not None and lock is not None,'Missing source manifests'
assert lock==json.loads((ROOT/'Scripts/Distribution/sources.lock.json').read_text()),'Source lock mismatch'
assert snapshot['lock_sha256']==digest(ROOT/'Scripts/Distribution/sources.lock.json'),'Snapshot lock mismatch'
assert actual==snapshot['files'],'Missing, modified or unexpected source files'
for item in lock['repositories']:
    assert any(name.startswith(item['path'] + '/') for name in actual), 'Missing source project: ' + item['path']
for item in lock['crates']:
    assert actual.get(item['path']) == item['sha256'], 'Missing or incorrect Rust source archive: ' + item['path']
print(f'Offline source archive verified: {len(actual)} files and links.')
