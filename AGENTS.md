# AGENTS.md — guía para agentes

Este repo **no es una aplicación**: es la documentación y las herramientas de
la migración Windows 10 → Ubuntu 26.04 (dual boot) y utilidades del escritorio.
Trátalo como runbook operativo: primero entender el estado, después tocar.

## Orden de lectura obligatorio

1. [`PLAN.md`](PLAN.md) — fuente de verdad: discos, particiones, decisiones,
   estado verificado y reconciliación de copias.
2. [`tasks.md`](tasks.md) — checklist hecho/pendiente. Es lo primero que se
   actualiza al cerrar una tarea.
3. [`Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md`](Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md)
   — qué se implementó, qué falló y runbook repetible.
4. El script o documento concreto que vayas a tocar (mapa abajo).

No deduzcas el estado del sistema desde los documentos: verifica con comandos
de solo lectura antes de proponer cambios.

## Mapa de archivos

| Archivo | Qué contiene | Cuándo mirarlo |
|---|---|---|
| `PLAN.md` | Plan completo y estado real (secciones 1–13) | Cualquier decisión de arquitectura, discos, rutas o dedup |
| `tasks.md` | Checklist operativa hecha/pendiente | Antes y después de ejecutar tareas |
| `Migracion/Migrar-A-Ubuntu.ps1` | Copia Windows → `D:\Migracion-Ubuntu` (01–10) | Cambios del lado Windows |
| `Migracion/Restaurar-En-Ubuntu.sh` | Restauración en Ubuntu, con `--dry-run` | Cambios de restauración |
| `Migracion/reparar-rutas-deepai.py` | Remapea rutas Windows en `statev2.sqlite` | Hilos DeepAI que no abren |
| `Migracion/sincronizar-sesiones-opencode.py` | Remapea `directory`/`worktree` en `opencode.db` | Sesiones OpenCode invisibles |
| `Migracion/LEEME-DeepAI-Ubuntu.txt` | Runbook DeepAI | Migrar/verificar DeepAI |
| `Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md` | SDK Android mínimo + AVD con KVM | Fases Android/Rmind |
| `Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md` | Resumen, incidente y checklist | Contexto histórico y runbook |
| `Migracion/sesion-tema-win11-rescatada.md` | Registro histórico (dic-13) | Solo contexto; no está actualizado |
| `web-fondo-pantalla/` | Web como fondo en GNOME/Wayland | Utilidad de escritorio |
| `limpiar-temas-win11.sh` | Mueve temas Win11 no usados | Limpieza de temas |

## Entorno actual (verificado 2026-12-14)

- Ubuntu 26.04, `/` ext4 118 GB; `D:` en `/mnt/Datos` y `F:` en
  `/mnt/Escritorio-F`, ambas ntfs3 rw.
- KVM: usuario en `kvm,input`; AVD `rmind_api35` creado y probado (web + nativa).
- Android: SDK mínimo en `~/Android/Sdk`; Rmind con `node_modules` y APK debug.
- zram 6 GB (zstd, prio 100) activo; swapfile 4 GB; swappiness 180.
- Docker no instalado y sin modelos de IA locales; Java 17 en `~/opt/jdk-17`.
- Windows queda para Photoshop/CapCut; el desarrollo vive en Ubuntu.

## Reglas duras

1. **Nunca** re-ejecutar `Restaurar-En-Ubuntu.sh` sobre un sistema ya
   restaurado. Probar siempre `--dry-run` y verificar la ruta del script.
2. **Nunca** commitear secretos ni dumps: `.env`, `auth.json`,
   `mcp-auth.json`, `account.json`, `*.sqlite-wal/shm` y
   `Migracion/rescate-accidente-2026-12-13/` (210 MB, solo local).
   No usar `git add -f` sobre rutas ignoradas.
3. **No** tocar `~/.config`, `~/proyectos`, `D:` ni `F:` salvo que la tarea lo
   pida explícitamente. `D:\Migracion-Ubuntu` contiene secretos.
4. No editar la misma copia del proyecto desde Windows y Linux sin
   commit/pull/push antes (modelo híbrido `PLAN.md` §11).
5. Scripts en español, UTF-8 y LF. Los `.ps1`/`.bat` se quedan en CRLF
   (`.gitattributes`). No introducir `node_modules`, `.venv`, builds ni
   binarios.
6. Rutas de usuario portables: usar `$HOME`/`os.path.expanduser("~")`, no
   `/home/hxc` fijo.
7. Commits: Conventional Commits, asunto en español, sin secretos. El repo
   canónico está en ext4; sincronizar con `origin` al cambiar de SO.

## Verificación mínima antes de terminar

```bash
# sintaxis de scripts
bash -n Migracion/Restaurar-En-Ubuntu.sh limpiar-temas-win11.sh web-fondo-pantalla/*.sh
for f in Migracion/*.py web-fondo-pantalla/*.py; do
  python3 -c "import sys; compile(open(sys.argv[1]).read(), sys.argv[1], 'exec')" "$f"; done

# repo limpio, sin secretos, eol correcto
git status --short --ignored
git grep -nIE 'sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|AKIA[0-9A-Z]{16}'
git ls-files --eol | awk '{print $1,$2}' | sort | uniq -c
```

Si el cambio toca autostart: `desktop-file-validate <archivo>.desktop`
(recordar que `%` debe ir como `%%` en `Exec=`).

## Cómo actualizar el estado

- Al cerrar una tarea: marcar `[x]` en `tasks.md` y, si cambia una decisión o
  un dato verificado, actualizar `PLAN.md` (tabla de estado y sección
  afectada) y `RESUMEN-IMPLEMENTACION-UBUNTU.md` si aplica.
- No crear documentos nuevos de estado: `PLAN.md` + `tasks.md` son las dos
  fuentes. `sesion-tema-win11-rescatada.md` es histórico y no se reescribe.
- Fechas en formato `AAAA-MM-DD`; cifras y rutas exactas, sin estimaciones.
