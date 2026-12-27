#!/usr/bin/env python3
"""Rebuild libdovi and its Rust runtime with a dated compiler and locked sources."""
import argparse,hashlib,json,os,platform,shutil,subprocess,urllib.request
from pathlib import Path
from sources import ROOT,run,digest,source_files,check
p=argparse.ArgumentParser(description=__doc__);p.add_argument('--sources',type=Path,required=True);p.add_argument('--work',type=Path,required=True);args=p.parse_args()
args.sources=args.sources.resolve();args.work=args.work.resolve();args.work.mkdir(parents=True,exist_ok=True)
check(args.sources)
tools=args.work/'rust-tools';cargo=tools/'cargo';rustup=tools/'rustup'
env=os.environ.copy();env.update(CARGO_HOME=str(cargo),RUSTUP_HOME=str(rustup),RUSTUP_TOOLCHAIN='nightly-2025-12-22',CARGO_TARGET_DIR=str(args.work/'rust-target'))
env['PATH']=str(cargo/'bin')+':'+env.get('PATH','')
if not (cargo/'bin/rustup').exists():
    host='aarch64' if platform.machine()=='arm64' else 'x86_64'
    url=f'https://static.rust-lang.org/rustup/dist/{host}-apple-darwin/rustup-init'
    installer=args.work/'rustup-init'
    with urllib.request.urlopen(url,timeout=180) as response,installer.open('wb') as out:shutil.copyfileobj(response,out)
    expected=urllib.request.urlopen(url+'.sha256',timeout=60).read().decode().split()[0]
    assert digest(installer)==expected,'Rustup installer checksum mismatch'
    installer.chmod(0o755)
    subprocess.run([str(installer),'-y','--no-modify-path','--default-toolchain','none','--profile','minimal'],env=env,check=True)
subprocess.run([str(cargo/'bin/rustup'),'toolchain','install','nightly-2025-12-22','--profile','minimal','--component','rust-src'],env=env,check=True)
version=subprocess.check_output([str(cargo/'bin/rustc'),'-vV'],env=env,text=True)
assert 'commit-hash: a6525d5264da34f51ad48c178281d3c6323dbfcf' in version,'Unexpected Rust compiler'
if not (cargo/'bin/cargo-cinstall').exists():subprocess.run([str(cargo/'bin/cargo'),'install','cargo-c','--version','0.10.17','--locked'],env=env,check=True)
recipe=args.work/'recipe'
if recipe.exists():raise RuntimeError('Use a fresh libdovi build work directory.')
paths=source_files(args.sources)
def copy(name,destination):
 destination.mkdir(parents=True,exist_ok=True)
 for src in paths:
  try:relative=src.relative_to(args.sources/name)
  except ValueError:continue
  target=destination/relative;target.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(src,target,follow_symlinks=False)
copy('recipes/libdovi-build',recipe)
destination=recipe/'dist/libdovi-libdovi-3.3.2';copy('libraries/dovi_tool',destination)
for patch in sorted((recipe/'Sources/BuildScripts/patch/libdovi').glob('*.patch')):run('/usr/bin/patch','-p1','-N','-i',str(patch.resolve()),cwd=destination)
main=recipe/'Sources/BuildScripts/XCFrameworkBuild/main.swift';text=main.read_text();text=text.replace('["cinstall", "-Zbuild-std=std,panic_abort",','["cinstall", "--locked", "-Zbuild-std=std,panic_abort",');text=text.replace('        return env', '        for key in ["CARGO_HOME", "RUSTUP_HOME", "RUSTUP_TOOLCHAIN", "CARGO_TARGET_DIR"] {\n            env[key] = ProcessInfo.processInfo.environment[key]\n        }\n        return env')
main.write_text(text)
subprocess.run(['make','build','platform=ios,tvos','version=3.3.2-aperture-gpl'],cwd=recipe,env=env,check=True)
archive=recipe/'dist/release/libdovi-all.zip'
(args.work/'build.json').write_text(json.dumps({'source':'4fd2b2235c9f93582dd4a00e65ee34a07800afd7','rustc':version,'cargo_c':'0.10.17','sha256':digest(archive)},indent=2)+'\n')
print('libdovi and Rust runtime rebuilt from locked inputs.')
