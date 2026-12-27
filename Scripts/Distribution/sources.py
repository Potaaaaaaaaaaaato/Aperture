#!/usr/bin/env python3
"""Fetch pinned source snapshots and construct an offline corresponding-source bundle."""
import argparse
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
LOCK = ROOT / 'Scripts/Distribution/sources.lock.json'

def run(*args, cwd=None):
    subprocess.run(args, cwd=cwd, check=True)

def digest(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1024 * 1024), b''): h.update(block)
    return h.hexdigest()

def source_files(base):
    snapshot = base / 'SNAPSHOT.json'
    if snapshot.exists():
        data = json.loads(snapshot.read_text())
        if data['lock_sha256'] != digest(LOCK): raise RuntimeError('Snapshot source lock mismatch')
        result = []
        for name, expected in data['files'].items():
            if Path(name).is_absolute() or '..' in Path(name).parts: raise RuntimeError('Unsafe source snapshot path')
            path = base / name
            if path.is_symlink():
                actual = 'symlink:' + os.readlink(path)
            else:
                actual = digest(path)
            if actual != expected: raise RuntimeError('Modified source snapshot: ' + name)
            result.append(path)
        return result
    lock = json.loads(LOCK.read_text())
    paths = set()
    for item in lock['repositories']:
        repo = base / item['path']
        tracked = subprocess.check_output(['git', 'ls-files', '-z'], cwd=repo).decode().split('\0')
        for name in tracked:
            path = repo / name
            if name and (path.is_file() or path.is_symlink()): paths.add(path)
    paths.update(base / item['path'] for item in lock.get('crates', []))
    return sorted(paths)

def fetch_repo(item, base):
    path = base / item['path']
    if not (path / '.git').exists():
        path.mkdir(parents=True, exist_ok=True)
        run('git', 'init', '-q', str(path))
        run('git', 'remote', 'add', 'origin', item['url'], cwd=path)
    current = subprocess.run(['git', 'rev-parse', 'HEAD'], cwd=path, text=True, capture_output=True)
    if current.stdout.strip() != item['revision']:
        run('git', '-c', 'advice.detachedHead=false', 'fetch', '--depth', '1', 'origin', item['revision'], cwd=path)
        run('git', '-c', 'advice.detachedHead=false', 'checkout', '--detach', item['revision'], cwd=path)
    dirty = subprocess.check_output(['git', 'diff', '--name-only', 'HEAD'], cwd=path, text=True)
    if dirty.strip(): raise RuntimeError(f'Modified source checkout: {item["path"]}')

def fetch(base):
    lock = json.loads(LOCK.read_text())
    # Parents first; submodule repositories are explicitly pinned too.
    for item in sorted(lock['repositories'], key=lambda x: (x['path'].count('/'), x['path'])):
        fetch_repo(item, base)
    def crate(item):
        target = base / item['path']
        if target.exists() and digest(target) == item['sha256']: return
        target.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(item['url'], timeout=120) as response, target.open('wb') as out:
            shutil.copyfileobj(response, out)
        if digest(target) != item['sha256']: raise RuntimeError(f'Crate checksum mismatch: {item["path"]}')
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(crate, lock.get('crates', [])))

def check(base):
    lock = json.loads(LOCK.read_text())
    if (base / 'SNAPSHOT.json').exists():
        source_files(base)
        print('Offline source snapshot verified.')
        return
    for item in lock['repositories']:
        path = base / item['path']
        revision = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=path, text=True).strip()
        if revision != item['revision']: raise RuntimeError(f'Wrong revision: {item["path"]}')
        changes = subprocess.check_output(['git', 'diff', '--name-only', 'HEAD'], cwd=path, text=True)
        if changes.strip(): raise RuntimeError(f'Modified source: {item["path"]}')
    for item in lock.get('crates', []):
        if digest(base / item['path']) != item['sha256']: raise RuntimeError(f'Wrong crate: {item["path"]}')
    print(f'Verified {len(lock["repositories"])} repositories and {len(lock.get("crates", []))} Rust source archives.')

def archive(base, destination):
    check(base)
    destination.parent.mkdir(parents=True, exist_ok=True)
    def filtered(info):
        if any(p in ('.git', '.DS_Store', '__pycache__') for p in Path(info.name).parts): return None
        info.uid = info.gid = 0
        info.uname = info.gname = ''
        return info
    with tarfile.open(destination, 'w:gz', compresslevel=3) as tar:
        files = source_files(base)
        snapshot = {'lock_sha256': digest(LOCK), 'files': {}}
        for path in files:
            name = str(path.relative_to(base))
            snapshot['files'][name] = 'symlink:' + os.readlink(path) if path.is_symlink() else digest(path)
            tar.add(path, arcname='third-party/' + name, recursive=False, filter=filtered)
        import io
        content = json.dumps(snapshot, sort_keys=True, indent=2).encode()
        entry = tarfile.TarInfo('third-party/SNAPSHOT.json')
        entry.size = len(content)
        tar.addfile(entry, io.BytesIO(content))
        tar.add(LOCK, arcname='third-party/sources.lock.json', filter=filtered)
    print(f'{destination.name}: {digest(destination)}')

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('command', choices=['fetch', 'check', 'archive'])
    parser.add_argument('--directory', type=Path, default=ROOT / '.local/distribution/sources')
    parser.add_argument('--output', type=Path, default=ROOT / '.local/distribution/third-party-sources.tar.gz')
    args = parser.parse_args()
    if args.command == 'fetch': fetch(args.directory)
    elif args.command == 'check': check(args.directory)
    else: archive(args.directory, args.output)
