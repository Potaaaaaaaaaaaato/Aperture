#!/usr/bin/env python3
"""Preserve upstream legal notices, without changing their copyrights or terms."""
import argparse,io,json,re,subprocess,tarfile
from pathlib import Path
from sources import ROOT
parser=argparse.ArgumentParser(description=__doc__)
parser.add_argument('--sources',type=Path,required=True)
args=parser.parse_args()
lock=json.loads((ROOT/'Scripts/Distribution/sources.lock.json').read_text())
output=ROOT/'Licenses/ThirdParty'
pattern=re.compile(r'^(copying|licen[cs]e|copyright|notice|authors|ofl|ftl|gplv[23]|lgplv[23]|patents|unlicense)([.\-_].*)?$',re.I)
count=0
for item in lock['repositories']:
    repo=args.sources/item['path']
    files=subprocess.check_output(['git','ls-files','-z'],cwd=repo).decode().split('\0')
    for name in files:
        src=repo/name
        if not name or not pattern.match(src.name) or not src.is_file():continue
        encoding_note = ''
        try:text=src.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            text=src.read_bytes().decode('iso-8859-1')
            encoding_note='Original encoding: ISO-8859-1; converted to UTF-8.\n'
        dst=output/item['path']/(name+'.txt')
        dst.parent.mkdir(parents=True,exist_ok=True)
        dst.write_text('Source: '+item['url']+'\nRevision: '+item['revision']+'\nFile: '+name+'\n'+encoding_note+'\n'+text)
        count+=1
for item in lock['crates']:
    with tarfile.open(args.sources/item['path']) as tar:
        for member in tar.getmembers():
            if not member.isfile() or not pattern.match(Path(member.name).name):continue
            text=tar.extractfile(member).read().decode('utf-8')
            dst=output/'Rust'/(member.name+'.txt');dst.parent.mkdir(parents=True,exist_ok=True)
            dst.write_text('Source: '+item['url']+'\nArchive SHA-256: '+item['sha256']+'\nFile: '+member.name+'\n\n'+text)
            count+=1
print(f'Preserved {count} upstream license, notice and author files.')
