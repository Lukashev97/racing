"""Описание выпуска для игры: manifest.py ВЕРСИЯ ДВИЖОК ФАЙЛ_С_ЗАМЕТКАМИ OS=файл.pck ..."""
import hashlib, json, os, sys
version, engine, notes, *packs = sys.argv[1:]
files = {}
for p in packs:
    system, path = p.split("=", 1)
    files[system] = {"name": os.path.basename(path), "size": os.path.getsize(path),
                     "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest()}
json.dump({"version": version, "engine": engine, "notes": open(notes, encoding="utf-8").read().strip(), "files": files},
          sys.stdout, ensure_ascii=False, indent=1)
