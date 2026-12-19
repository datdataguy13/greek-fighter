#!/usr/bin/env python3
"""Builds a log of the prompts used to make Greek Fighter, and which Claude
models answered them, from Claude Code's saved session transcripts
(~/.claude/projects/<folder>/*.jsonl).

    python3 tools/prompt_log.py            -> docs/prompt-log.md (everything, for you)
    python3 tools/prompt_log.py --share    -> docs/prompt-log-share.md (personal
        details masked: MAC addresses, home-network IPs, email addresses, your
        Mac username; read it over before sending it to anyone)
    python3 tools/prompt_log.py --html     -> docs/prompt-log.html (the styled,
        searchable Build Log page in the game's colors, masked like --share,
        made from tools/prompt_log_page.html)

All three are kept out of git (.gitignore): they quote everything typed.

Claude Code deletes old transcripts after a while, so every session read is
also saved to docs/prompt-archive.json (also out of git). A session whose
transcript is gone is taken from there, so the log never loses one.

Sessions are found by project folder: this one, plus the folder the project
lived in before it moved (see FOLDERS). Sessions started from the parent
MyBuildPlate folder (see SHARED_FOLDERS) count only when their first prompt
is about Greek Fighter or they work in the game's folder throughout (see
works_on_game), since that folder holds other projects too. Run it
again any time to refresh.
"""
import collections
import glob
import json
import os
import re
import sys

FOLDERS = [
    "-Users-thomasmatthews-Desktop-Greek-Fighter",               # where the game was first built
    "-Users-thomasmatthews-Desktop-MyBuildPlate-Greek-Fighter",  # where it lives now
]
# Folders shared with other projects: a session there is included only when
# its first prompt mentions the game.
SHARED_FOLDERS = [
    "-Users-thomasmatthews-Desktop-MyBuildPlate",
]
# Chapter titles and blurbs for the --html page, by session id (the first 8
# characters of the transcript's file name). A new session without an entry
# gets a plain "Session N" heading: add a line here to name it.
CHAPTERS = {
    "09e685c7": ("Building the game", "From the first idea to 14 fighters, eight stages, story mode and a chiptune soundtrack, in Godot 4."),
    "dc420385": ("Fixing lag on GitHub Pages", "The web build stuttered; the fix was pre-rendering the music at build time."),
    "e702b489": ("Porting to a Raspberry Pi 4", "A fresh 64-bit RetroPie, a Bluetooth speaker, ROM transfers, taking the game from 2 fps to about 55 on the Pi, an arcade-pad button layout, and the first release with a one-line Pi install."),
    "893feb56": ("Story endings, costumes, controllers and analytics", "Three new arenas with their own music, Jason as Medea's final fight, end-of-story conversations for every fighter, two extra costumes each, a Pi \"crash\" that turned out to be the TV's screen saver, the version number on the title screen, remappable keyboard keys, drawn layouts and remapping for Xbox, PlayStation, Switch, GameCube and arcade controllers, pairing Xbox and PS5 pads to the Pi over Bluetooth, menus that pick with the bottom button, and GoatCounter visit counts for the browser version."),
    "485425f2": ("Labours, beasts and tournaments", "Versions 1.8 to 1.9.2. Richer fights with sound effects, banter and victory poses, and smoother play on the Pi. The twelve Labours of Heracles, with boss fights against the Nemean Lion, Hydra, Erymanthian Boar, Cretan Bull and Cerberus, Artemis defending her hind and a swarm of Stymphalian crows. A knockout tournament where everyone keeps their own controller, with brackets of up to 16 and beasts as entrants. Gods and arena hazards, training mode, Persephone and Kronos to unlock, epic-poem Chronicles, fairer draws, Arcade and Versus menus and a balance pass."),
}
ABOUT_GAME = re.compile(r"greek", re.I)
PROJECTS = os.path.expanduser("~/.claude/projects")
ARCHIVE = "docs/prompt-archive.json"
FRIENDLY = {
    "claude-fable-5-2": "Fable 5.2",
    "claude-opus-5-5": "Opus 5.5",
    "claude-opus-4-8": "Opus 4.8",
    "claude-sonnet-5-5": "Sonnet 5.5",
    "claude-haiku-5-5": "Haiku 5.5",
}


MASKS = [
    # Hardware (MAC) addresses, whole or partial, with : or _ between bytes.
    # Requiring a letter A-F skips clock times like 14:02:44.
    (re.compile(r"(?<![0-9A-Fa-f])(?=[0-9:_]*[A-Fa-f])([0-9A-Fa-f]{2}[:_]){2,5}[0-9A-Fa-f]{2}(?![0-9A-Fa-f])"), "XX:XX:XX:XX:XX:XX"),
    (re.compile(r"\b(192\.168|10)\.\d{1,3}\.\d{1,3}(\.\d{1,3})?\b"), "192.168.x.x"),
    (re.compile(r"\b172\.(1[6-9]|2\d|3[01])\.\d{1,3}\.\d{1,3}\b"), "172.16.x.x"),
    (re.compile(r"[A-Za-z0-9._%+-]+@(?!retropie\b)[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}"), "[email]"),
    (re.compile(r"https://claude\.ai/\S*artifact/\S+"), "[private link]"),
    (re.compile(re.escape(os.path.basename(os.path.expanduser("~")))), "me"),
]


def mask(text):
    for pattern, repl in MASKS:
        text = pattern.sub(repl, text)
    return text


def name(model):
    return FRIENDLY.get(model, model)


def prompt_text(entry):
    """The words the person typed, or None for tool results and system notes."""
    if entry.get("type") != "user" or entry.get("isMeta") or entry.get("isCompactSummary"):
        return None
    content = entry.get("message", {}).get("content")
    if isinstance(content, list):
        if any(isinstance(x, dict) and x.get("type") == "tool_result" for x in content):
            return None
        content = " ".join(x.get("text", "") for x in content if isinstance(x, dict) and x.get("type") == "text")
    if not isinstance(content, str):
        return None
    # Notes the editor and tools add (an opened file, a finished background
    # task) aren't the person's words; paste markers go, the pasted text stays.
    text = re.sub(r"<(ide_[a-z_]+|task-notification|system-reminder)>.*?</\1>", "", content, flags=re.S)
    text = re.sub(r"</?pasted_content[^>]*>", "", text).strip()
    if not text or text.startswith("<command") or text.startswith("<local-command"):
        return None
    return text


def read_session(path):
    prompts = []  # [timestamp, text, set of models that answered]
    models = collections.Counter()
    for line in open(path, encoding="utf-8"):
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        text = prompt_text(entry)
        if text is not None:
            prompts.append([entry.get("timestamp", ""), text, set()])
        elif entry.get("type") == "assistant":
            model = entry.get("message", {}).get("model")
            if model and model != "<synthetic>":
                models[model] += 1
                if prompts:
                    prompts[-1][2].add(model)
    return prompts, models


# A session in a shared folder whose first prompt doesn't name the game still
# counts when it spends its time in the game's folder (reading and editing
# files there), which a session about another project never does.
def works_on_game(path, enough=100):
    hits = 0
    for line in open(path, encoding="utf-8"):
        if "Greek_Fighter/" in line:
            hits += 1
            if hits >= enough:
                return True
    return False


def archive(found):
    """Merges the sessions just read with the saved archive, saves it, and
    returns every session. A transcript that got shorter (or vanished) never
    replaces a longer saved copy."""
    saved = {}
    if os.path.exists(ARCHIVE):
        for sid, a in json.load(open(ARCHIVE, encoding="utf-8")).items():
            prompts = [[ts, text, set(models)] for ts, text, models in a["prompts"]]
            saved[sid] = (a["start"], a["folder"], prompts, collections.Counter(a["models"]))
    for sid, session in found.items():
        if sid not in saved or len(session[2]) >= len(saved[sid][2]):
            saved[sid] = session
    os.makedirs(os.path.dirname(ARCHIVE), exist_ok=True)
    with open(ARCHIVE, "w", encoding="utf-8") as f:
        json.dump({sid: {"start": start, "folder": folder, "models": dict(models),
                         "prompts": [[ts, text, sorted(used)] for ts, text, used in prompts]}
                   for sid, (start, folder, prompts, models) in saved.items()},
                  f, ensure_ascii=False, indent=1)
    return saved


def main():
    page = "--html" in sys.argv
    share = page or "--share" in sys.argv
    out = "docs/prompt-log.html" if page else "docs/prompt-log-share.md" if share else "docs/prompt-log.md"
    found = {}
    for folder in FOLDERS + SHARED_FOLDERS:
        for path in glob.glob(os.path.join(PROJECTS, folder, "*.jsonl")):
            prompts, models = read_session(path)
            if folder in SHARED_FOLDERS and not (prompts and (ABOUT_GAME.search(prompts[0][1]) or works_on_game(path))):
                continue
            if prompts:
                found[os.path.basename(path)[:8]] = (prompts[0][0], folder, prompts, models)
    sessions = []
    for sid, (start, folder, prompts, models) in archive(found).items():
        if share:
            for p in prompts:
                p[1] = mask(p[1])
        sessions.append((start, sid, folder, prompts, models))
    sessions.sort()
    if page:
        return write_page(sessions, out)

    lines = ["# Greek Fighter prompt log", "",
             "Every prompt typed into Claude Code while making the game, oldest first, with the",
             "models that answered. Made by `tools/prompt_log.py` from the saved session transcripts.", "",
             "| Session | Dates | Prompts | Models (replies) |", "| --- | --- | --- | --- |"]
    total = collections.Counter()
    for start, sid, folder, prompts, models in sessions:
        total.update(models)
        used = ", ".join(f"{name(m)} ({n})" for m, n in models.most_common())
        lines.append(f"| {sid} | {start[:10]} to {prompts[-1][0][:10]} | {len(prompts)} | {used} |")
    lines += ["", "All sessions: " + ", ".join(f"{name(m)} {n} replies" for m, n in total.most_common()) + ".", ""]

    for start, sid, folder, prompts, models in sessions:
        lines += [f"## Session {sid} ({start[:10]})", ""]
        for ts, text, used in prompts:
            who = ", ".join(sorted(name(m) for m in used)) or "no reply"
            quoted = "\n".join("> " + l if l else ">" for l in text.splitlines())
            lines += [f"**{ts[:16].replace('T', ' ')} UTC** · {who}", "", quoted, ""]

    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"Wrote {out}: {sum(len(s[3]) for s in sessions)} prompts from {len(sessions)} sessions.")


def write_page(sessions, out):
    data = []
    for i, (start, sid, folder, prompts, models) in enumerate(sessions):
        title, blurb = CHAPTERS.get(sid, (f"Session {i + 1}", ""))
        data.append({
            "id": sid, "start": start, "title": title, "blurb": blurb,
            "models": [[name(m), n] for m, n in models.most_common()],
            "prompts": [{"t": ts, "text": text, "models": sorted(name(m) for m in used)} for ts, text, used in prompts],
        })
    # "</" would end the <script> the data sits in.
    blob = json.dumps(data, ensure_ascii=False).replace("</", "<\\/")
    template = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "prompt_log_page.html"), encoding="utf-8").read()
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    with open(out, "w", encoding="utf-8") as f:
        f.write(template.replace("__DATA__", blob))
    print(f"Wrote {out}: {sum(len(s[3]) for s in sessions)} prompts from {len(sessions)} sessions.")


if __name__ == "__main__":
    main()
