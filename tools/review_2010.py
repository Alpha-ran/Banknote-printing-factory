"""Publish the unedited 1280x720 game screenshots as an offline contact sheet."""
import hashlib
from pathlib import Path
from html import escape

frames = [
  [
    "84-street",
    "街头 · 店门箭头"
  ],
  [
    "85-bar",
    "酒吧 · 整体动线"
  ],
  [
    "86-cellar-door",
    "酒柜与木作 · 入口细节"
  ],
  [
    "54-cake",
    "第一夜 · 小梅到店"
  ],
  [
    "89-box",
    "蛋糕盒 · 盒盖、缎带和双手"
  ],
  [
    "55-meet",
    "第一夜 · 阿猜出来见小梅"
  ],
  [
    "87-floor",
    "地下室 · 会客区与三个预留机位"
  ],
  [
    "90-lounge",
    "第六夜 · 阿莲与坤哥入座"
  ],
  [
    "91-partners",
    "茶几 · 合作委托与报价"
  ],
  [
    "88-lane",
    "横向后巷 · 宿舍后门与车"
  ],
  [
    "51-lease",
    "新租约 · 月租与订金"
  ],
  [
    "80-book",
    "当夜账目 · 固定费用和加单"
  ],
  [
    "66-sign",
    "签约 · 抵扣和入股"
  ],
  [
    "62-song",
    "停电之后 · 歌手留在舞台"
  ]
]
out = Path("build/review")
out.mkdir(exist_ok=True)
doc = """<!doctype html><html lang="zh-Hans"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>地下印钞工厂 · 曼谷 2010</title>
<style>
body{font:16px system-ui,sans-serif;background:#1e1624;color:#fff3db;max-width:1280px;margin:2em auto;padding:0 4%}
img{width:100%;height:auto;display:block;border-radius:9px}
figure{margin:1em 0 3em;scroll-margin-top:4em}
strong{color:#ff8ca7;display:inline-block;margin-right:1em}
nav{position:sticky;top:0;background:#1e1624ed;padding:.8em 0}
a{color:#8be2cf;margin-right:1em;display:inline-block;line-height:1.7}
figcaption{padding:.7em 0;font-size:1.15em}
</style><h1>地下印钞工厂 · 曼谷 2010</h1>
<p>0.4.1　/　Godot 4.4.1　/　14 张游戏画面。第 13 张包含签约条件。</p>
<nav><a href="#p1">街头和酒吧</a><a href="#p4">小梅来访</a><a href="#p7">地下室和后巷</a><a href="#p11">泰铢与结算</a><a href="#p14">恢复供电</a></nav>"""
seen=set()
for i,(key,title) in enumerate(frames,1):
    name="1280-"+key+".jpg"
    raw=(Path("build/evidence")/name).read_bytes()
    assert raw[:3]==bytes.fromhex("ffd8ff") and raw[-2:]==bytes.fromhex("ffd9")
    seen.add(hashlib.sha256(raw).digest())
    (out/name).write_bytes(raw)
    doc+=f'<figure id="p{i}"><figcaption><strong>{i:02}</strong>{escape(title)}</figcaption><img width="1280" height="720" src="{name}" alt="{escape(title)}"></figure>'
assert len(seen)==len(frames)
(out/"index.html").write_text(doc+"</html>",encoding="utf-8")
print("Verified",len(seen),"distinct gameplay images")
