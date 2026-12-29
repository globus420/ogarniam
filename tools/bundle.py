#!/usr/bin/env python3
"""Pakuje folder web do jednego pliku dla automatycznych aktualizacji."""
import base64, hashlib, json, os, pathlib, sys
build = int(sys.argv[1])
repo = os.environ.get('GITHUB_REPOSITORY', 'globus420/ogarniam')
root = pathlib.Path(__file__).resolve().parent.parent
web = root / 'web'
files = {p.relative_to(web).as_posix(): base64.b64encode(p.read_bytes()).decode() for p in sorted(web.rglob('*')) if p.is_file()}
assert 'index.html' in files and 'js/app.js' in files
data = json.dumps({'build': build, 'files': files}, separators=(',', ':')).encode()
name = f'web-{build}.json'
(root / name).write_bytes(data)
(root / 'update.json').write_text(json.dumps({
    'build': build, 'native': int((root / 'native-level').read_text()),
    'sha256': hashlib.sha256(data).hexdigest(),
    'url': f'https://github.com/{repo}/releases/download/web/{name}'}))
print(name, len(files), 'plikow', len(data), 'bajtow')
