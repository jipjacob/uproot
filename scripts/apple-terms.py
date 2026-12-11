# Looks up how macOS itself translates an English UI term, from the .loctable
# files that ship with this Mac (Finder, System Settings, AppKit, …).
# Usage: python3 scripts/apple-terms.py "Full Disk Access" [de ja …]
# Exact matches are listed first; --contains also lists values containing the term.
import json, os, subprocess, sys, glob

ROOTS = [
    "/System/Library/CoreServices/Finder.app",
    "/System/Library/CoreServices/SystemFolderLocalizations",  # folder names: Applications, Library, …
    "/System/Applications/System Settings.app",
    "/System/Library/ExtensionKit/Extensions",
    "/System/Library/PrivateFrameworks/DesktopServicesPriv.framework",
    "/System/Library/PrivateFrameworks/TCC.framework",
    "/System/Library/Frameworks/AppKit.framework",
    "/System/Library/Frameworks/SwiftUI.framework",
]
CACHE = os.path.join(os.environ.get("TMPDIR", "/tmp"), "uproot-apple-terms.json")

def load():
    if os.path.exists(CACHE):
        return json.load(open(CACHE))
    rows = []  # (english, {lang: value}, file)
    def read(path):
        try:
            return json.loads(subprocess.run(["plutil", "-convert", "json", "-o", "-", path], capture_output=True, check=True).stdout)
        except Exception:
            return {}
    for root in ROOTS:
        tables = [(p, read(p)) for p in glob.glob(root + "/**/*.loctable", recursive=True)]
        # Older bundles keep one <lang>.lproj/<name>.strings per language instead.
        for en_path in glob.glob(root + "/**/en.lproj/*.strings", recursive=True):
            base, name = os.path.dirname(os.path.dirname(en_path)), os.path.basename(en_path)
            table = {os.path.basename(d)[:-6]: read(os.path.join(d, name)) for d in glob.glob(base + "/*.lproj")}
            tables.append((en_path, table))
        for path, table in tables:
            en = table.get("en") or table.get("en_US") or {}
            for key, value in en.items():
                if isinstance(value, str) and 0 < len(value) < 200:
                    rows.append((value, {l: t[key] for l, t in table.items() if isinstance(t, dict) and isinstance(t.get(key), str)}, path.split("/")[-1]))
    json.dump(rows, open(CACHE + ".tmp", "w"), ensure_ascii=False)
    os.replace(CACHE + ".tmp", CACHE)
    return rows

args = [a for a in sys.argv[1:] if not a.startswith("--")]
if not args:
    sys.exit(__doc__ or "usage: apple-terms.py TERM [lang …] [--contains]")
term, langs = args[0], args[1:]
contains = "--contains" in sys.argv
rows = load()
hits = [r for r in rows if r[0].lower() == term.lower()]
if contains:
    hits += [r for r in rows if term.lower() in r[0].lower() and r[0].lower() != term.lower()]
seen = set()
for en, values, file in hits[:40]:
    shown = {l: v for l, v in values.items() if not langs or l in langs or l.replace("_", "-") in langs}
    key = (en, json.dumps(shown, sort_keys=True, ensure_ascii=False))
    if key in seen:
        continue
    seen.add(key)
    print(f"{en!r}  [{file}]")
    for l, v in sorted(shown.items()):
        print(f"   {l}: {v}")
if not hits:
    print("no match; try --contains")
