"""Match day and night renders at identical magnification and preserve original PNGs."""
from pathlib import Path
from hashlib import sha256
from struct import unpack
from shutil import copyfile
import json

pairs=[["01-street","92-night","街景全貌"],["93-entry","94-entry","酒吧门头"],["02-bar","11-bar-night","酒吧全景"],["95-music","96-music","吧台与唱机"],["97-stage","98-stage","乐队舞台"]]
source=Path('build/evidence')
web=Path('build/sailom')
preview=Path('build/pairs')
for folder in (web,preview):
    folder.mkdir(exist_ok=True)

page="""<!doctype html><html lang="zh-Hans"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>十七巷 · สายลม</title>
<style>
body{background:#101b1b;color:#f3dfb7;font:17px/1.6 system-ui;margin:3vw auto;width:94%;max-width:1920px}
h1{font-size:clamp(1.5rem,4vw,4rem);font-weight:500;margin:0}
h2{font-weight:500;margin:2em 0 .45em}
img{width:100%;height:auto;display:block}
section{display:grid;grid-template-columns:1fr 1fr;gap:.8em}
a{color:#a0dfc1;text-decoration:none}
@media(max-width:900px){section{grid-template-columns:1fr}}
</style><h1>SOI 17　สายลม</h1>曼谷，2010 年　·　选择画面查看 1920 × 1080 原图"""
hashes={}
for day,night,title in pairs:
    page+=f'<h2>{title}</h2><section>'
    for key,phase in [(day,"日景"),(night,"夜景")]:
        name='1920-'+key+'.png'
        raw=(source/name).read_bytes()
        assert raw[:8]==bytes.fromhex('89504e470d0a1a0a') and unpack('>II',raw[16:24])==(1920,1080)
        hashes[name]=sha256(raw).hexdigest()
        (web/name).write_bytes(raw)
        shot=source/('sailom-'+key+'.jpg')
        data=shot.read_bytes()
        assert data.startswith(b'\xff\xd8') and data.endswith(b'\xff\xd9') and 9000<len(data)<=93600
        copyfile(shot,preview/shot.name)
        page+=f'<a href="{name}">{phase}<img alt="{title} · {phase}" width="1920" height="1080" src="{name}"></a>'
    page+='</section>'
assert len(set(hashes.values()))==2*len(pairs)
(web/'index.html').write_text(page+'</html>',encoding='utf8')
(web/'checksums.json').write_text(json.dumps(hashes,indent=2))
print("SAILOM_PAIRS_OK",len(hashes))
