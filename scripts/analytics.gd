class_name Analytics
extends RefCounted

# Visit and play counts for the browser version, through GoatCounter (no
# cookies, nothing personal). The web export loads GoatCounter's script
# (html/head_include in export_presets.cfg), which counts each page visit;
# this adds events such as "a fight started". It does nothing in the desktop
# and Raspberry Pi builds, or if the script didn't load (blocked, offline).


static func event(name: String) -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(
		"window.goatcounter && window.goatcounter.count && window.goatcounter.count({path: %s, title: %s, event: true})"
		% [JSON.stringify(name), JSON.stringify(name)])
