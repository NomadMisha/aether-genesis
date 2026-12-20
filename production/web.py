"""Rebuild the single-threaded Godot export, keeping the launch UI and case study."""
from pathlib import Path
import gzip
import re
import shutil
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
game = root / 'game'
web = root / 'docs'
subprocess.run(['godot','--headless','--path',str(game),'--import'],check=True)
with tempfile.TemporaryDirectory() as work:
    src = Path(work)
    subprocess.run(['godot','--headless','--path',str(game),'--export-release',
                    'Web',str(src/'engine.html')],check=True)
    js = (src/'engine.js').read_text(encoding='utf8')
    hook = 'return fetch(file).then(function (response)'
    stream = 'WebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done);'
    if js.count(hook) != 1 or js.count(stream) != 1:
        raise RuntimeError('Unexpected web template. Use Godot 4.8 stable or review the loader hooks.')
    js = js.replace(hook,hook.replace('fetch(file)','window.aetherFetch(file)'))
    js = js.replace(stream,stream[:-1]+'.catch(window.aetherFailure);')
    loader = (web/'start.js').read_text(encoding='utf8')
    for kind in ('wasm','pck'):
        data = (src/('engine.'+kind)).read_bytes()
        if not data.startswith({'wasm':b'\x00asm','pck':b'GDPC'}[kind]):
            raise RuntimeError('Wrong export format: '+kind)
        loader, n = re.subn(r"('engine\."+kind+r"':)\d+",lambda m:m[1]+str(len(data)),loader)
        if n!=1:
            raise RuntimeError('Cannot update the loader file sizes')
        (src/(kind+'.bin')).write_bytes(gzip.compress(data,compresslevel=7,mtime=0))
    (src/'start.js').write_text(loader,encoding='utf8')
    (src/'engine.js').write_text(js,encoding='utf8')
    for name in ['wasm.bin','pck.bin','engine.js','engine.audio.worklet.js',
                 'engine.audio.position.worklet.js','start.js']:
        shutil.copyfile(src/name,web/name)
    for name in ['NOTICE.txt','art/icon.png','art/foreground.png','art/dome.jpg',
                 'fonts/OFL.txt','fonts/Manrope_400Regular.ttf']:
        shutil.copyfile(game/name,web/Path(name).name)
print('Web export ready in docs/. Run python3 -m http.server 8000 --directory docs')
