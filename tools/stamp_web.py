#!/usr/bin/env python3
"""Tags the web build's big files with their contents, so browsers can't mix
up releases.

Godot gives index.js, index.pck and index.wasm the same names in every build,
and phones happily keep the old ones. This makes index.html ask for
index.pck?v=<hash> and so on: a changed file has a new address, while an
unchanged one (usually the 40 MB engine) stays saved. The files themselves
keep their names. tools/export.sh runs it after the web export.
  python3 tools/stamp_web.py build/web
"""
import hashlib
import json
import pathlib
import sys

FETCHED = ["index.pck", "index.wasm"]
SCRIPT = '<script src="index.js"></script>'

web = pathlib.Path(sys.argv[1])


def tag(name):
    return hashlib.sha256((web / name).read_bytes()).hexdigest()[:12]


page = web / "index.html"
html = page.read_text(encoding="utf-8")
if html.count(SCRIPT) != 1:
    sys.exit("stamp_web: expected one %s in index.html; has Godot's page changed?" % SCRIPT)
js = (web / "index.js").read_text(encoding="utf-8")
if "fetch(file)" not in js:
    sys.exit("stamp_web: Godot's index.js no longer loads files with fetch(file)")

tags = json.dumps({name: tag(name) for name in FETCHED})
wrapper = (
    "<script>(function(){const tags=%s,get=window.fetch;"
    "window.fetch=function(file,opts){"
    "if(typeof file==='string'&&Object.hasOwn(tags,file))file+='?v='+tags[file];"
    "return get.call(window,file,opts);};})();</script>"
) % tags
html = html.replace(SCRIPT, '%s\n\t\t<script src="index.js?v=%s"></script>' % (wrapper, tag("index.js")))
page.write_text(html, encoding="utf-8")
print("stamp_web:", tags)
