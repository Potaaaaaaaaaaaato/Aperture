#!/usr/bin/env python3
"""Build unsigned IPA files and their complete source bundle. Never upload."""
import argparse,hashlib,json,os,plistlib,shutil,subprocess,tarfile,tempfile,zipfile
from pathlib import Path
from sources import ROOT,check,digest,run
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--sources',type=Path,required=True)
parser.add_argument('--engine',type=Path,default=ROOT/'.local/dependencies/MPVKit-0.41.0-av5-gpl.zip')
parser.add_argument('--third-party-archive',type=Path)
parser.add_argument('--output',type=Path,default=ROOT/'.local/distribution/output')
args=parser.parse_args();args.sources=args.sources.resolve();args.engine=args.engine.resolve();args.output=args.output.resolve()
if args.output.exists() and any(args.output.iterdir()):raise RuntimeError('Output directory must be empty; existing artifacts are preserved.')
check(args.sources)
receipt=Path(str(args.engine)+'.json')
run('python3',str(ROOT/'Scripts/Distribution/verify_mpv.py'),str(args.engine),str(receipt))
engine_receipt=json.loads(receipt.read_text())
assert engine_receipt['sources_lock_sha256']==digest(ROOT/'Scripts/Distribution/sources.lock.json'),'Engine/source lock mismatch'
assert engine_receipt['engine_lock_sha256']==digest(ROOT/'Scripts/Distribution/engine.lock.json'),'Engine build lock mismatch'
# Deterministic generated legal resources must match the source being packaged.
before=(ROOT/'Sources/Aperture/Resources/ApplicationCredits.txt').read_bytes()
run('python3',str(ROOT/'Scripts/Distribution/generate_inventory.py'))
run('python3',str(ROOT/'Scripts/Distribution/generate_credits.py'))
assert (ROOT/'Sources/Aperture/Resources/ApplicationCredits.txt').read_bytes()==before,'Regenerated credits differ; review and rerun packaging'
args.output.mkdir(parents=True,exist_ok=True)
with tempfile.TemporaryDirectory(prefix='aperture-gpl-package-',dir='/tmp') as tmp:
    stage=Path(tmp);app_source=stage/'Aperture';app_source.mkdir()
    # Explicit portable source inputs: never copy .local, sessions, signing data,
    # personal Xcode settings, instruction files or unrelated workspace material.
    for name in ['Sources','Tests','Configuration','Scripts','Licenses','Aperture-Icons.xcassets','.github']:
        src=ROOT/name
        if src.exists():shutil.copytree(src,app_source/name,ignore=shutil.ignore_patterns('.DS_Store','__pycache__','*.pyc'))
    (app_source/'docs').mkdir()
    for doc in (ROOT/'docs').glob('*.md'):
        shutil.copy2(doc,app_source/'docs'/doc.name)
    for name in ['Package.swift','README.md','LICENSE','THIRD_PARTY_NOTICES.md','DEPENDENCIES.md','.gitignore']:
        shutil.copy2(ROOT/name,app_source/name)
    run('python3','Scripts/generate_project.py',cwd=app_source)
    env=os.environ.copy();env['APERTURE_MPV_ARCHIVE']=str(args.engine);env['APERTURE_MPV_RECEIPT']=str(receipt)
    subprocess.run(['bash','Scripts/prepare_mpv.sh'],cwd=app_source,env=env,check=True)
    run('swift','test','--disable-sandbox','--scratch-path',str(stage/'core-tests'),cwd=app_source)
    shutil.copy2(receipt,args.output/'MPVKit-build.json')
    info=plistlib.loads((app_source/'Configuration/Info-iOS.plist').read_bytes())
    version=info['CFBundleShortVersionString'];build=info['CFBundleVersion']
    television_info=plistlib.loads((app_source/'Configuration/Info.plist').read_bytes())
    assert (television_info['CFBundleShortVersionString'],television_info['CFBundleVersion'])==(version,build), 'Platform versions differ'
    for platform,scheme,sdk in [('iOS','Aperture-iOS','iphoneos'),('tvOS','Aperture','appletvos')]:
        derived=stage/('build-'+platform)
        run('xcodebuild','-project','Aperture.xcodeproj','-scheme',scheme,'-configuration','Release','-sdk',sdk,
            '-destination','generic/platform='+platform,'-derivedDataPath',str(derived),
            'CODE_SIGNING_ALLOWED=NO','CODE_SIGNING_REQUIRED=NO','CODE_SIGN_IDENTITY=','LD_GENERATE_MAP_FILE=YES','build',cwd=app_source)
        app=derived/('Build/Products/Release-'+sdk)/(scheme+'.app')
        assert (app/'ApplicationCredits.txt').read_bytes()==before,'Missing or stale bundled credits'
        assert digest(app/'sample.mp4')==digest(app_source/'Sources/Aperture/Resources/sample.mp4'),'Demo video mismatch'
        app_info=plistlib.loads((app/'Info.plist').read_bytes())
        assert (app_info['CFBundleShortVersionString'],app_info['CFBundleVersion'])==(version,build), 'Built application version mismatch'
        executable=(app/app_info['CFBundleExecutable']).read_bytes()
        assert b'nonfree and unredistributable' not in executable and b'--enable-nonfree' not in executable,'Nonfree application rejected'
        if Path.home().name not in ('runner','runneradmin'):
            assert str(Path.home()).encode() not in executable, 'Personal home directory embedded in application; rebuild engine in /tmp'
        maps=list(derived.rglob(scheme+'-LinkMap-normal-*.txt'))
        assert maps and all('MPVKit.framework/MPVKit' in path.read_text(errors='replace') for path in maps), 'Verified engine missing from application link maps'
        # Release dead-stripping may remove unused configuration strings.
        # GPL options are checked in every engine slice before installation;
        # these link maps confirm that this engine supplied the application code.
        assert not (app/'embedded.mobileprovision').exists(),'Unexpected signing profile'
        payload=stage/('payload-'+platform);(payload/'Payload').mkdir(parents=True)
        shutil.copytree(app,payload/'Payload'/app.name)
        filename=f'Aperture-{platform}-{version}-{build}-unsigned.ipa'
        run('/usr/bin/zip','-qry',str(args.output/filename),'Payload',cwd=payload)
    # Engine binaries are supplied inside the IPA; source snapshots remain separate.
    shutil.rmtree(app_source/'Vendor')
    with tarfile.open(args.output/'Aperture-sources.tar.gz','w:gz') as tar:
        def filtered(item):
            parts=Path(item.name).parts
            if any(x in ('.git','.swiftpm','.build','xcuserdata','project.xcworkspace','.DS_Store','__pycache__') for x in parts):return None
            if item.name.endswith('.xcuserstate'):return None
            item.uid=item.gid=0;item.uname=item.gname='';return item
        tar.add(app_source,arcname='Aperture',filter=filtered)
    with tarfile.open(args.output/'Licenses.tar.gz','w:gz') as tar:
        tar.add(app_source/'Licenses',arcname='Licenses',filter=filtered)
    third_party=args.output/'ThirdParty-sources.tar.gz'
    if args.third_party_archive:
        shutil.copy2(args.third_party_archive,third_party)
    else:
        run('python3',str(ROOT/'Scripts/Distribution/sources.py'),'archive','--directory',str(args.sources),'--output',str(third_party))
    run('python3',str(ROOT/'Scripts/Distribution/verify_sources.py'),str(third_party))
    shutil.copy2(ROOT/'docs/DISTRIBUTION.md',args.output/'DISTRIBUTION.md')
    shutil.copy2(ROOT/'THIRD_PARTY_NOTICES.md',args.output/'THIRD_PARTY_NOTICES.md')
    shutil.copy2(ROOT/'LICENSE',args.output/'LICENSE')
    shutil.copy2(ROOT/'Sources/Aperture/Resources/ApplicationCredits.txt',args.output/'CREDITS.txt')
    checksums=''.join(digest(p)+'  '+p.name+'\n' for p in sorted(args.output.iterdir()) if p.is_file())
    (args.output/'SHA256SUMS').write_text(checksums)
run('python3',str(ROOT/'Scripts/Distribution/verify_distribution.py'),str(args.output))
print('Unsigned IPA files and complete sources prepared together. Nothing published.')
