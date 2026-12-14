#!/usr/bin/env python3
"""
Sincroniza las sesiones de OpenCode de Windows con el OpenCode de Ubuntu.

Problema: la BD opencode.db se copio desde Windows, y las sesiones guardan
`directory` con rutas de Windows (F:/escritorio/...). OpenCode lista las
sesiones por directorio EXACTO, asi que al abrir el proyecto en Linux
(/home/hxc/proyectos/...) no aparece ninguna sesion, aunque esten en la BD.

Solucion: reescribir SOLO los campos de ruta (directory / worktree) de las
tablas de sesiones y proyectos, cambiando el prefijo Windows por el de Linux.
No se toca el texto de los mensajes (ahi las rutas viejas son historial).

Uso:
    python3 sincronizar-sesiones-opencode.py            # dry-run (no escribe)
    python3 sincronizar-sesiones-opencode.py --apply    # respalda y aplica

Recomendado: cerrar OpenCode antes de --apply y reabrirlo despues.
El respaldo se guarda en ~/.local/share/opencode/backups/ con la API backup
de sqlite3 (copia consistente aunque haya WAL).
"""
import argparse
import datetime
import os
import sqlite3
import sys

DB = os.path.expanduser("~/.local/share/opencode/opencode.db")
BACKUP_DIR = os.path.expanduser("~/.local/share/opencode/backups")
HOME = os.path.expanduser("~")
PROY = f"{HOME}/proyectos"

# Prefijo Windows -> prefijo Linux (el mas especifico primero).
MAPS = [
    ("F:/escritorio/1-PROYECTOS-VSCODE/", f"{PROY}/1-PROYECTOS-VSCODE/"),
    ("F:/escritorio/revelaciones-mentales/", f"{PROY}/revelaciones-mentales/"),
    ("F:/escritorio/TRABAJO REMOTO/", f"{PROY}/TRABAJO-REMOTO/"),
    ("F:/escritorio/TRABAJO-REMOTO/", f"{PROY}/TRABAJO-REMOTO/"),
    ("F:/escritorio/", f"{PROY}/"),
    ("F:/documentos/", f"{HOME}/Documentos/"),
    # Carpetas temporales de agentes (OpenCode/Hermes en Windows).
    ("F:/AppData/Local/", f"{HOME}/.local/share/"),
    ("C:/Users/hxc/AppData/Local/", f"{HOME}/.local/share/"),
    ("F:/", f"{PROY}/"),
    # Raices de trabajo temporales de Windows: no tienen equivalente (la
    # carpeta /tmp de Linux es efimera). Apuntan a ~/proyectos para que
    # OpenCode las agrupe en el proyecto de trabajo, donde si abren.
    ("C:/tmp/", f"{PROY}/"),
    ("C:/tmp", f"{PROY}"),
    ("C:/Users/hxc/AppData/Local", f"{HOME}/.local/share"),
    ("C:/Users/hxc/", f"{HOME}/"),
    ("C:/Users/hxc", f"{HOME}"),
]

# (tabla, columna)
FIELDS = [
    ("session", "directory"),
    ("session_v2", "directory"),
    ("project", "worktree"),
    ("project_directory", "directory"),
    ("worktree", "directory"),
]

BS = "\\"


def to_linux(value):
    """Devuelve la ruta Linux equivalente, o None si no hay regla."""
    if not value:
        return None
    v = value.replace(BS, "/")
    for src, dst in MAPS:
        if v.lower().startswith(src.lower()):
            return dst + v[len(src):]
    return None


def table_exists(cur, table):
    return cur.execute(
        "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (table,)
    ).fetchone() is not None


def plan(cur):
    """Lista de (tabla, columna, viejo, nuevo, filas)."""
    cambios = []
    for table, col in FIELDS:
        if not table_exists(cur, table):
            continue
        for viejo, n in cur.execute(
            f"SELECT {col}, COUNT(*) FROM {table} "
            f"WHERE {col} LIKE 'F:/%' OR {col} LIKE 'F:%' "
            f"OR {col} LIKE 'C:/%' OR {col} LIKE 'C:%' "
            f"GROUP BY {col} ORDER BY 2 DESC"
        ):
            nuevo = to_linux(viejo)
            if nuevo and nuevo != viejo:
                cambios.append((table, col, viejo, nuevo, n))
    return cambios


def aplicar(cur, cambios):
    total = 0
    for table, col, viejo, nuevo, _ in cambios:
        cur.execute(
            f"UPDATE {table} SET {col}=? WHERE {col}=?", (nuevo, viejo)
        )
        total += cur.rowcount
    return total


def resumen(cur, cambios):
    print("\n-- Estado por tabla --")
    for table, col in FIELDS:
        if not table_exists(cur, table):
            continue
        tot = cur.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        # Mismo criterio que plan(): una ruta cuenta solo si to_linux la traduce.
        win = sum(n for t, c, _, _, n in cambios if (t, c) == (table, col))
        print(f"  {table}.{col}: total={tot}  con_ruta_windows={win}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--apply", action="store_true", help="escribe cambios (con respaldo)")
    ap.add_argument("--db", default=DB)
    args = ap.parse_args()

    if not os.path.exists(args.db):
        sys.exit(f"No existe la BD: {args.db}")

    con = sqlite3.connect(args.db)
    cur = con.cursor()
    print(f"BD: {args.db}")
    print(f"Modo: {'APLICAR' if args.apply else 'DRY-RUN (no escribe)'}")

    cambios = plan(cur)
    resumen(cur, cambios)
    if not cambios:
        print("\nNada que remapear: todas las rutas ya son de Linux.")
        con.close()
        return

    print("\n-- Remapeos previstos --")
    total_filas = 0
    for table, col, viejo, nuevo, n in cambios:
        total_filas += n
        marca = "" if os.path.isdir(nuevo) else "  [OJO: la carpeta no existe]"
        print(f"  {n:4d}  {table}.{col}")
        print(f"        {viejo}")
        print(f"     -> {nuevo}{marca}")
    print(f"\nFilas a actualizar: {total_filas}")

    if args.apply:
        os.makedirs(BACKUP_DIR, exist_ok=True)
        sello = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
        destino = os.path.join(BACKUP_DIR, f"opencode.db-antessync-{sello}")
        respaldo = sqlite3.connect(destino)
        with respaldo:
            con.backup(respaldo)
        respaldo.close()
        print(f"\nRespaldo: {destino}")

        with con:
            n = aplicar(cur, cambios)
        print(f"Actualizadas {n} filas.")

        restantes = plan(cur)
        resumen(cur, restantes)
        huerfanos = sum(n for t, _, _, _, n in restantes if t == "session")
        print(f"\nSesiones (v1) que siguen con ruta Windows: {huerfanos}")
        print("Reabre OpenCode para que refresque la lista de sesiones.")
    else:
        print("\nDry-run: no se escribio nada. Ejecuta con --apply para aplicar.")

    con.close()


if __name__ == "__main__":
    main()
