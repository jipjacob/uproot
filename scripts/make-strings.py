# Checks the translations in Localization/ and writes the string catalogs.
# Localization/en.json is the source: key -> English, or {"one", "other"} for
# keys with one number. Every other <language>.json maps the same keys to its
# translation; plural keys map to the plural forms that language needs.
# Usage: python3 scripts/make-strings.py [--check [lang …]]   (--check writes nothing)
import json, re, sys, glob, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOC = os.path.join(ROOT, "Localization")
OUT = os.path.join(ROOT, "Uproot", "Resources")
INFO_KEYS = {"NSAppleEventsUsageDescription"}
# CLDR plural categories a translation must give; "many" is optional where a language has it.
NEEDS = {"ja": {"other"}, "ko": {"other"}, "zh-Hans": {"other"}, "zh-Hant": {"other"},
         "ru": {"one", "few", "many", "other"}, "pl": {"one", "few", "many", "other"}}
CATEGORIES = {"zero", "one", "two", "few", "many", "other"}
SPEC = re.compile(r"%(?:\d+\$)?(@|lld|d)")
KEEP = ["Uproot"]  # never translated

def specs(text):
    return sorted(SPEC.findall(text))

def check(lang, source, table):
    errors = []
    for key in source.keys() - table.keys():
        errors.append(f"missing: {key!r}")
    for key in table.keys() - source.keys():
        errors.append(f"unknown key: {key!r}")
    for key in source.keys() & table.keys():
        en, value = source[key], table[key]
        if isinstance(en, dict):
            if not isinstance(value, dict):
                errors.append(f"needs plural forms: {key!r}")
                continue
            need = NEEDS.get(lang, {"one", "other"})
            if not need <= value.keys() or not value.keys() <= CATEGORIES:
                errors.append(f"plural forms {sorted(value)} must include {sorted(need)}: {key!r}")
            forms, want = value.values(), specs(key)
        else:
            if not isinstance(value, str):
                errors.append(f"must be a string: {key!r}")
                continue
            forms, want = [value], specs(en)
        for form in forms:
            if not form.strip():
                errors.append(f"empty: {key!r}")
            elif specs(form) != want:
                errors.append(f"placeholders {specs(form)} should be {want}: {key!r}")
            for word in KEEP:
                if word in (key if isinstance(en, dict) else en) and word not in form:
                    errors.append(f"keep the name {word}: {key!r}")
    return errors

unit = lambda v: {"stringUnit": {"state": "translated", "value": v}}
plural = lambda forms: {"variations": {"plural": {c: unit(v) for c, v in forms.items()}}}

source = json.load(open(os.path.join(LOC, "en.json")))
only = [a for a in sys.argv[1:] if not a.startswith("--")]
langs = only or [os.path.basename(p)[:-5] for p in sorted(glob.glob(os.path.join(LOC, "*.json"))) if not p.endswith("/en.json")]
tables = {l: json.load(open(os.path.join(LOC, l + ".json"))) for l in langs}
failed = False
for lang, table in tables.items():
    for error in check(lang, source, table):
        print(f"{lang}: {error}")
        failed = True
if failed:
    sys.exit(1)
if "--check" in sys.argv or only:  # never write catalogs from a subset
    print(f"{len(tables)} languages complete:", " ".join(tables))
    sys.exit(0)

def catalog(keys):
    strings = {}
    for key in keys:
        en = source[key]
        locs = {lang: plural(t[key]) if isinstance(en, dict) else unit(t[key]) for lang, t in tables.items()}
        if isinstance(en, dict):
            locs["en"] = plural(en)
        elif key in INFO_KEYS:
            locs["en"] = unit(en)
        strings[key] = {"localizations": locs}
    return {"sourceLanguage": "en", "strings": strings, "version": "1.0"}

for name, keys in (("Localizable", source.keys() - INFO_KEYS), ("InfoPlist", INFO_KEYS)):
    with open(os.path.join(OUT, name + ".xcstrings"), "w") as f:
        json.dump(catalog(keys), f, ensure_ascii=False, indent=2, sort_keys=True)
print(len(source) - len(INFO_KEYS), "keys,", len(tables) + 1, "languages:", "en", " ".join(tables))
