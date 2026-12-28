class_name Cheats
extends RefCounted

# Codes typed on the CHEAT CODE screen. Only their fingerprints are kept
# here, so reading this file doesn't give any of them away.

const LONGEST := 12
const GUEST := {
	"7e7a96fa0f1398b08106117c42b53f287f8c56dc551f53ef12c27a1543b276dd": "captain",
	"eb4404688bf26d028f0ae5dd33651119b1ec82ffa1705f918681bddc8a4dc7ab": "rex",
	"a4c7594992e5845c8aa1cd61e9fe586d515b4d58e1dd5128ca6890794164b2b4": "princess",
	"5ca83994c9e355b160ac873375b24081a60bae545fb591154f0bbe48bae12f01": "nurse",
}


static func fingerprint(code: String) -> String:
	var h := "olive:" + code.strip_edges().to_lower()
	for k in 3000:
		h = h.sha256_text()
	return h


# Tries a code. Returns the id of the fighter it invites, or "".
static func try_code(code: String) -> String:
	var id: String = GUEST.get(fingerprint(code), "")
	if id != "":
		Progress.invite(id)
	return id
