#!/usr/bin/env python3
"""Build the pinned GPL engine; no release upload or signing operation."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tempfile
import urllib.request
import zipfile
from sources import ROOT, check, digest, run, source_files

parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--sources',type=Path,default=ROOT/'.local/distribution/sources')
parser.add_argument('--work',type=Path)
parser.add_argument('--dovi-build',type=Path,help='Reuse a verified libdovi build produced by build_dovi.py')
parser.add_argument('--output',type=Path,default=ROOT/'.local/dependencies/MPVKit-0.41.0-av5-gpl.zip')
args=parser.parse_args()
if args.work is None: args.work=Path(tempfile.mkdtemp(prefix='aperture-mpv-gpl-',dir='/tmp'))
print('Engine build directory:', args.work, flush=True)
args.sources=args.sources.resolve();args.work=args.work.resolve();args.output=args.output.resolve()
lock=json.loads((ROOT/'Scripts/Distribution/engine.lock.json').read_text())
check(args.sources)
source_paths=source_files(args.sources)

def copy_source(name,destination):
    if destination.exists(): raise RuntimeError(f'Build directory already exists: {destination}. Use a fresh --work directory.')
    destination.mkdir(parents=True)
    for path in source_paths:
        try: relative=path.relative_to(args.sources/name)
        except ValueError: continue
        target=destination/relative;target.parent.mkdir(parents=True,exist_ok=True)
        shutil.copy2(path,target,follow_symlinks=False)

def seed(recipe,source,target,patch_name):
    destination=recipe/'dist'/target
    copy_source(source,destination)
    patchdir=recipe/'Sources/BuildScripts/patch'/patch_name
    for patch in sorted(patchdir.glob('*.patch')):
        run('/usr/bin/patch','-p1','-N','-i',str(patch.resolve()),cwd=destination)

# libdovi embeds Rust's runtime; rebuild both with a dated compiler.
dovi_work=args.dovi_build.resolve() if args.dovi_build else args.work/'libdovi-build'
if not args.dovi_build:
    run('python3',str(ROOT/'Scripts/Distribution/build_dovi.py'),'--sources',str(args.sources),'--work',str(dovi_work))
dovi_receipt=json.loads((dovi_work/'build.json').read_text())
assert dovi_receipt['source']==lock['libdovi']['source']
assert lock['libdovi']['rust_revision'] in dovi_receipt['rustc']
assert dovi_receipt['cargo_c']==lock['libdovi']['cargo_c']
assert dovi_receipt['sha256']==digest(dovi_work/'recipe/dist/release/libdovi-all.zip'), 'libdovi checksum mismatch'

# uavs3d's original binary did not identify a retrievable public commit.
# Build it from the pinned source instead of silently using that archive.
uavs=args.work/'uavs3d-build'
copy_source('recipes/libuavs3d-build',uavs)
seed(uavs,'libraries/uavs3d','libuavs3d-1.0','libuavs3d')
# Preserve the upstream version header's exact source revision without depending
# on .git metadata (the corresponding-source archive contains source files only).
version_script=uavs/'dist/libuavs3d-1.0/version.sh'
v=version_script.read_text()
uavs_revision=next(x['revision'] for x in json.loads((ROOT/'Scripts/Distribution/sources.lock.json').read_text())['repositories'] if x['path']=='libraries/uavs3d')
v=v.replace('`git rev-list origin/master | sort | wc -l | awk \'{print $1}\'`','1').replace('`git rev-list HEAD | sort | wc -l | awk \'{print $1}\'`','1').replace('`git log -n 1 | head -n 1 | cut -d \' \' -f 2`',uavs_revision)
version_script.write_text(v)
run('make','build','platform=ios,tvos','version=1.2.1-aperture-gpl',cwd=uavs)

engine=args.work/'MPVKit'
copy_source('recipes/MPVKit',engine)
main=engine/'Sources/BuildScripts/XCFrameworkBuild/main.swift'
text=main.read_text()
assert text.count('"--enable-nonfree",')==1
text=text.replace('"--enable-nonfree",','')
main.write_text(text)
# Do not permit upstream download fallbacks in this controlled build.
base=engine/'Sources/BuildScripts/XCFrameworkBuild/base.swift'
text=base.read_text()
line='try! Utility.launch(path: "wget", arguments: ["-O", outputFileName, library.url], currentDirectoryURL: directoryURL)'
assert text.count(line)==1
base.write_text(text.replace(line,'fatalError("Missing verified dependency archive; refusing network fallback")'))
seed(engine,'libraries/FFmpeg','FFmpeg-n8.1','FFmpeg')
seed(engine,'libraries/mpv','libmpv-v0.41.0','libmpv')
cache=args.work/'downloads';cache.mkdir(parents=True,exist_ok=True)
receipts=[]
for item in lock['archives']:
    destination=engine/'dist'/item['directory'];destination.mkdir(parents=True,exist_ok=True)
    archive=cache/(item['name']+'.zip')
    if not archive.exists():
        with urllib.request.urlopen(item['url'],timeout=300) as response,archive.open('wb') as out: shutil.copyfileobj(response,out)
    if digest(archive)!=item['sha256']: raise RuntimeError('Dependency checksum mismatch: '+item['name'])
    receipts.append({'name':item['name'],'sha256':item['sha256']})
    with zipfile.ZipFile(archive) as z:
        if any(Path(x).is_absolute() or '..' in Path(x).parts for x in z.namelist()): raise RuntimeError('Unsafe dependency archive')
        z.extractall(destination)
    shutil.copy2(archive,destination/(item['name']+'.zip'))
item=lock['libdovi']
destination=engine/'dist'/item['directory'];destination.mkdir(parents=True,exist_ok=True)
archive=dovi_work/'recipe/dist/release/libdovi-all.zip'
with zipfile.ZipFile(archive) as z:z.extractall(destination)
shutil.copy2(archive,destination/'libdovi.zip')
receipts.append({'name':'libdovi','sha256':digest(archive),'source':item['source'],'rust_toolchain':item['rust_toolchain'],'rust_revision':item['rust_revision']})
item=lock['uavs3d']
destination=engine/'dist'/item['directory'];destination.mkdir(parents=True,exist_ok=True)
archive=uavs/'dist/release/libuavs3d-all.zip'
with zipfile.ZipFile(archive) as z:z.extractall(destination)
shutil.copy2(archive,destination/'libuavs3d.zip')
receipts.append({'name':'libuavs3d','sha256':digest(archive),'source':uavs_revision})
run('make','build','enable-gpl','platform=ios,tvos','version=0.41.0-av5-aperture-gpl',cwd=engine)
product=engine/'dist/MPVKit-combined/MPVKit.xcframework.zip'
args.output.parent.mkdir(parents=True,exist_ok=True)
shutil.copy2(product,args.output)
receipt={'sha256':digest(args.output),'gpl':True,'nonfree':False,'recipe':lock['recipe'],'sources_lock_sha256':digest(ROOT/'Scripts/Distribution/sources.lock.json'),'engine_lock_sha256':digest(ROOT/'Scripts/Distribution/engine.lock.json'),'dependencies':receipts,'xcode':subprocess.check_output(['xcodebuild','-version'],text=True).strip()}
receipt_path=Path(str(args.output)+'.json');receipt_path.write_text(json.dumps(receipt,indent=2)+'\n')
run('python3',str(ROOT/'Scripts/Distribution/verify_mpv.py'),str(args.output),str(receipt_path))
print('GPL engine built and verified. No publication performed.')
