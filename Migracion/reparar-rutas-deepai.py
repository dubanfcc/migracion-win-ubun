#!/usr/bin/env python3
"""
Repara las rutas Windows de los hilos/proyectos de DeepAI tras migrar a Ubuntu.

Contexto (ver LEEME-DeepAI-Ubuntu.txt y PLAN.md secc. 10.5/11):
los hilos restaurados desde Windows pueden guardar el workspace en
formas no validas en Linux (`F:\\...`, `/f/...`, `\\home\\hxc\\...`).
Este script remapea SOLO campos cuyo nombre indica ruta
(workspace/cwd/path/dir/root/repo...) hacia la copia en ext4
recomendada por el PLAN: ~/proyectos/<misma ruta relativa>.

VERIFICADO 2026-12-12 sobre la BD restaurada: los campos-ruta ya
guardan la forma `/home/hxc/proyectos/...` (revisado a nivel de
bytes: segmento de 9 letras, separador '/') y las sesiones pi en
disco usan la misma forma. El dry-run da 0 reemplazos: las unicas
rutas Windows restantes estan dentro del texto historico de
mensajes/herramientas, que NO se debe reescribir. Este script
queda como red de seguridad por si una BD restaurada trajera
formas `F:\\`, `/f/` o `\\home\\hxc\\` en campos-ruta.

Uso:
  1. Cierra DeepAI Code por completo si puedes; si no, reinicialo
     inmediatamente despues de aplicar y antes de abrir hilos viejos.
  2. python3 reparar-rutas-deepai.py            # dry-run (no escribe)
  3. python3 reparar-rutas-deepai.py --apply    # aplica + backup previo

Hace backup con la API `backup` de sqlite3 en
~/.deepai-code/userdata/backups/ antes de escribir nada.
No toca el texto de los mensajes (claves como content/text/message
no se modifican), solo campos de ruta.
"""
import argparse
import datetime
import json
import os
import re
import sqlite3
import sys

DB = os.path.expanduser("~/.deepai-code/userdata/statev2.sqlite")
H = "/home/hxc/proyectos"          # segmento de 9 letras (verificado)
ESC = "escritorio"                  # carpeta real en NTFS F:
BS = "\\"

# prefijo origen -> prefijo Linux (orden: especifico primero)
REPLACEMENTS = [
    ("F:" + BS + "proyectos" + BS + "1-PROYECTOS-VSCODE" + BS + "ubuntu-windows", f"{H}/1-PROYECTOS-VSCODE/ubuntu-windows"),
    ("F:" + BS + "proyectos" + BS + "revelaciones-mentales" + BS + "rmind-app" + BS + "Rmind", f"{H}/revelaciones-mentales/rmind-app/Rmind"),
    ("F:" + BS + "proyectos" + BS, f"{H}/"),
    ("F:/proyectos/", f"{H}/"),
    ("F:" + BS + ESC + BS, f"{H}/"),
    ("F:/" + ESC + "/", f"{H}/"),
    ("/f/proyectos/1-PROYECTOS-VSCODE/ubuntu-windows", f"{H}/1-PROYECTOS-VSCODE/ubuntu-windows"),
    ("/f/proyectos/revelaciones-mentales/rmind-app/Rmind", f"{H}/revelaciones-mentales/rmind-app/Rmind"),
    ("/f/proyectos/", f"{H}/"),
    ("/f/" + ESC + "/", f"{H}/"),
    ("/mnt/f/proyectos/", f"{H}/"),
    ("/mnt/f/" + ESC + "/", f"{H}/"),
    (BS + "home" + BS + "hxc" + BS + "proyectos" + BS, f"{H}/"),
    ("/run/media/hxc/M.2 Prog-Proy-Cod-Escr/" + ESC + "/", f"{H}/"),
    ("C:" + BS + "Users" + BS + "hxc" + BS + ".deepai-code" + BS + "projects" + BS + "ubuntu-windows",
     f"{H}/1-PROYECTOS-VSCODE/ubuntu-windows"),
]
PATTERNS = [(re.compile(re.escape(a), re.IGNORECASE), b) for a, b in REPLACEMENTS]

PATH_KEY_HINTS = ("workspace", "cwd", "workingdir", "working_dir", "workdir",
                  "repo", "directory", "folder", "rootpath", "root_path")
PATH_KEY_EXACT = {"path", "dir", "root", "location", "home", "currentdirectory"}


def is_path_key(key: str) -> bool:
    k = key.lower()
    if k in PATH_KEY_EXACT:
        return True
    if any(h in k for h in PATH_KEY_HINTS):
        return True
    return k.endswith("path") or k.endswith("dir") or k.endswith("root")


def replace_prefixes(value: str):
    for pat, repl in PATTERNS:
        nv, cnt = pat.subn(lambda m, r=repl: r, value)
        if cnt:
            return nv, cnt
    return value, 0


def fix_obj(obj, stats):
    """Recorre JSON; reemplaza solo en valores de campos-ruta."""
    total = 0
    if isinstance(obj, dict):
        for k, v in list(obj.items()):
            if is_path_key(k) and isinstance(v, str):
                nv, n = replace_prefixes(v)
                if n:
                    obj[k] = nv
                    total += n
                    stats["fields"][k] = stats["fields"].get(k, 0) + n
            elif is_path_key(k) and isinstance(v, list):
                for i, item in enumerate(v):
                    if isinstance(item, str):
                        nv, n = replace_prefixes(item)
                        if n:
                            v[i] = nv
                            total += n
                            stats["fields"][k] = stats["fields"].get(k, 0) + n
                    else:
                        total += fix_obj(item, stats)
            else:
                total += fix_obj(v, stats)
    elif isinstance(obj, list):
        for v in obj:
            total += fix_obj(v, stats)
    return total


def has_origin_marker(raw: str) -> bool:
    low = raw.lower()
    return ("proyectos" in low or ESC in low or "m.2 prog" in low
            or ".deepai-code/projects" in low or ".deepai-code\\projects" in low)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true", help="escribir cambios (defecto: dry-run)")
    ap.add_argument("--db", default=DB)
    args = ap.parse_args()

    if not os.path.exists(args.db):
        sys.exit(f"No existe la BD: {args.db}")

    con = sqlite3.connect(args.db)
    tables = [r[0] for r in con.execute(
        "SELECT name FROM sqlite_master WHERE type='table' ORDER BY name")]

    changes = []
    per_table = {}
    field_names = {}

    for t in tables:
        cols = [c[1] for c in con.execute(f"PRAGMA table_info('{t}')")]
        jcols = [c for c in cols if "json" in c.lower() or "payload" in c.lower()]
        for col in jcols:
            rows = con.execute(
                f'SELECT rowid, "{col}" FROM "{t}" WHERE "{col}" IS NOT NULL').fetchall()
            for rid, raw in rows:
                if not isinstance(raw, str) or not has_origin_marker(raw):
                    continue
                try:
                    obj = json.loads(raw)
                except Exception:
                    continue
                stats = {"fields": {}}
                n = fix_obj(obj, stats)
                if n:
                    per_table[t] = per_table.get(t, 0) + n
                    for k, v in stats["fields"].items():
                        field_names[k] = field_names.get(k, 0) + v
                    changes.append((t, col, rid, json.dumps(obj, ensure_ascii=False)))

    proj_updates = []
    if "projection_projects" in tables:
        for pid, root in con.execute("SELECT project_id, workspace_root FROM projection_projects"):
            if root:
                nv, n = replace_prefixes(root)
                if n:
                    proj_updates.append((pid, root, nv))

    print(f"BD: {args.db}")
    print(f"Reemplazos en campos-ruta (JSON): {sum(per_table.values())} en {len(changes)} filas")
    for t in sorted(per_table):
        print(f"  {t}: {per_table[t]}")
    print("Campos afectados:", dict(sorted(field_names.items(), key=lambda x: -x[1])))
    print(f"Proyectos a re-apuntar (workspace_root): {len(proj_updates)}")
    for pid, old, new in proj_updates:
        print(f"  {pid[:8]}  ->  {new}")

    if not args.apply:
        print("\nDry-run: no se escribio nada. Usa --apply.")
        return

    ts = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
    bdir = os.path.join(os.path.dirname(args.db), "backups")
    os.makedirs(bdir, exist_ok=True)
    bpath = os.path.join(bdir, f"statev2-pre-rutas-linux-{ts}.sqlite")
    out = sqlite3.connect(bpath)
    with out:
        con.backup(out)
    out.close()
    print(f"\nBackup: {bpath}")

    with con:
        for t, col, rid, val in changes:
            con.execute(f'UPDATE "{t}" SET "{col}" = ? WHERE rowid = ?', (val, rid))
        for pid, old, new in proj_updates:
            con.execute("UPDATE projection_projects SET workspace_root = ? WHERE project_id = ?",
                        (new, pid))
    print(f"Aplicado: {len(changes)} filas JSON + {len(proj_updates)} proyectos.")
    print("Integridad:", con.execute("PRAGMA integrity_check").fetchone()[0])
    con.close()
    print("Reinicia DeepAI Code y verifica los hilos de Rmind y ubuntu-windows.")


if __name__ == "__main__":
    main()
