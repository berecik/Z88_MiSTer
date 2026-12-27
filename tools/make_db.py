#!/usr/bin/env python3
# make_db.py: makes db.json for the MiSTer Downloader from the newest file in releases/ and the setup script.
# Run it after adding a release. The ID must never change. Never overwrite an old release: a new date is a new file.
import glob, hashlib, json, os, time

ID = "berecik/Z88_MiSTer"
URL = f"https://raw.githubusercontent.com/{ID}/main/"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def entry(path, **extra):
    data = open(os.path.join(ROOT, path), "rb").read()
    return {"hash": hashlib.md5(data).hexdigest(), "size": len(data), "url": URL + path, **extra}


core = os.path.basename(sorted(glob.glob(ROOT + "/releases/Z88_*.rbf"))[-1])
db = {
    "v": 1,
    "db_id": ID,
    "timestamp": int(time.time()),
    "files": {
        "_Computer/" + core: entry("releases/" + core, tangle=["z88_core"]),
        "Scripts/z88_setup.sh": entry("z88_setup.sh"),
    },
    "folders": {"_Computer": {}, "Scripts": {}, "games": {}, "games/Z88": {}},
}
with open(ROOT + "/db.json", "w") as f:
    f.write(json.dumps(db, indent=1) + "\n")
print(core)
