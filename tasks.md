# Checklist de tareas — migración Ubuntu

Plan maestro y decisiones: [`PLAN.md`](PLAN.md) · Resumen y runbook:
[`Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md`](Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md).

Regla: este archivo es la **lista operativa** (hecho/pendiente). Las
decisiones, el estado verificado y los detalles viven en `PLAN.md`; al
cerrar una tarea, marcar aquí y actualizar `PLAN.md` si cambia el estado.

## Preparación Windows

- [x] Backup `F:` → `D:\Backup-F-PreDualBoot` (51 GB, 670.336 archivos, 0 errores)
- [x] Verificar BitLocker (nunca estuvo activo)
- [x] Desactivar Fast Startup
- [x] Liberar espacio (papelera, cursos, AVDs, `EMPRENDIMIENTOS`)
- [x] Encoger `F:` 120 GB con AOMEI (espacio sin asignar)
- [x] USB UEFI Ubuntu 26.04
- [x] Listados Yandex (1.565 URLs, 655 marcadores, HTML importable)

## Instalación

- [x] Ubuntu 26.04 dual boot, `/` solo en el espacio libre
- [x] EFI compartida sin formatear
- [x] Montaje fijo `D:` en `/mnt/Datos` (ntfs3)
- [x] Montaje fijo `F:` en `/mnt/Escritorio-F` (ntfs3)
- [x] VS Code, Chrome, Node, Git, OBS, OpenCode, OmniRoute instalados

## Migración y restauración

- [x] `Migracion/Migrar-A-Ubuntu.ps1` ejecutado (10 secciones)
- [x] `Migracion/Restaurar-En-Ubuntu.sh` ejecutado
- [x] Script endurecido (dry-run, backups, merge, guarda WAL)
- [x] Incidente 12-dic contenido (DB rescatada, settings restaurado)
- [x] Dedup ext4 clase A (~13 GB liberados)
- [x] Reconciliación por contenido de copias Windows/Ubuntu
- [x] Chrome Sync (marcadores/contraseñas)
- [x] Extensiones VS Code: 49 instaladas; las 4 restantes descartadas por el
      usuario (no se necesitan)
- [x] Rutas Windows residuales: DeepAI `statev2.sqlite` 0 reemplazos;
      OBS/Antigravity solo en logs históricos
- [x] `sincronizar-sesiones-opencode.py --apply`: 485 filas (452 + 33),
      0 rutas Windows y `quick_check` ok; DeepAI 0 reemplazos
- [x] OBS: rutas de grabación en `/mnt/Datos/grabaciones-obs` y plugins
      instalados
- [x] Respaldos `opencode.db-antessync-*`: borrado `-030407` (intermedio);
      se conserva `-030249` (646 MB, rollback completo). No hay rotación
      automática: cada `--apply` deja 646 MB más

## Repo y documentación

- [x] `.gitignore` de secretos + `eol=lf`
- [x] README real
- [x] `PLAN.md` actualizado (KVM, zram/swap, Docker, BitLocker, Chrome, Hermes)
- [x] Resumen actualizado + nota histórica de la sesión rescatada
- [x] `web-fondo-pantalla/` versionado
- [x] `sincronizar-sesiones-opencode.py` versionado
- [x] `limpiar-temas-win11.sh` versionado
- [x] Bug `%2C` del autostart corregido + `.desktop` local válido
- [x] Push a `origin/main`

## Sincronización Windows/Ubuntu (14-dic-2026)

Detalle y evidencias: [`PLAN.md`](PLAN.md) §11 «Sesión de sincronización».

- [x] Bare puentes `D:\Repositorios\motico-app.git` (`98d4e03`) y
      `rmind-studio.git` (`782893a`) + remoto `local` en cada clon
- [x] Repos publicados: `dubanfcc/rmind-studio` y `dubanfcc/motico-app`
      con `origin` en ext4 y en `F:`
- [x] `.gitattributes` (`text=auto`, `.ps1`/`.bat` en CRLF, binarios) en los
      6 repos de clase B
- [x] Clones de `F:` de `sdd`, `rmind-studio` y `motico-app` puestos en el
      mismo `HEAD` que ext4 (fast-forward vía `local`)
- [x] Push `thascont` `4a0b877` y `sdd-mi-fabrica-de-landings` `d38566a`
- [x] Push `rmind` `644eaeb` y `migracion-win-ubun` (`origin/main` al día)
- [x] Diagnostics del login: `ubuntu-laptop-dubanfcc` es un token, no un
      usuario; el login real es `duban.analyst@gmail.com`
- [x] Borrados los 4 tokens huérfanos `ubuntu-push*` creados durante las
      pruebas
- [x] Token `ubuntu-laptop-dubanfcc`: **obsoleto**, no se regenera. Todos
      los `origin` pasaron a SSH (`git@github.com:`) y la clave
      `~/.ssh/id_ed25519_github` responde *Hi dubanfcc!*; git ya no pide
      token. Solo haría falta uno para la API (p. ej. `gh`)
- [x] `vital-veterinaria`: CTA GHL → `api.leadconnectorhq.com/.../g2fnDwBvdaDMVgAcv5kn`
      confirmado como definitivo

## Proyectos descartados (14-dic-2026)

Decisión del usuario: no se trabaja más en estos; **no** se les crea bare ni
remoto y no se commitean sus cambios pendientes. Las copias se dejan como
están (sin borrar).

- [x] `forecasting-ventas` — descartado
- [x] `Rmind-070426` — descartado
- [x] `TRABAJO-REMOTO` (paraguas) — descartado como proyecto git
- [x] `CURSO` — descartado
- [x] `Headspace` — descartado

## Pendiente de commit

- [x] `sdd-mi-fabrica-de-landings`: `7559b01` (CTA GHL + `skills/` a
      `.opencode/skills/`); `dist-ghl/` añadido a `.gitignore`
- [x] `rmind-studio`: `782893a` (`loudness.mjs`, `smoke-engines.mjs`,
      `apply.mjs`, `src/render/`)
- [x] `proyecto-contabilidad`: `daab889` sin los 2 Excel (60 MB + 11 MB);
      `.gitignore` con `formatos-excel/`, `app/bases/aa-*.xlsm`
- [x] `hermes-contador-skills`: `092740a` solo EOL (`--ignore-cr-at-eol`
      vacío)
- [x] `mi-fabrica-de-landings`: `.opencode/` versionado (45 ficheros) con
      las mismas reglas que `sdd`

## Sistema pendiente

- [x] KVM: usuario en grupos `kvm,input`
- [x] Java 17 (`~/opt/jdk-17`)
- [x] zram 6 GB (zstd, prioridad 100) + swappiness 180 + page-cluster 0
- [x] Revisar swapfile: 4 GB, 2,6 GB usados sin presión (PSI 0) y zram 3,4×;
      se mantiene 4 GB, subir solo si zram se llena o aparece `full avg10>5`
- [x] Limpieza ejecutada (14-dic): 155 huérfanos KDE/KF6 (~200 MB)
      eliminados con `autoremove` y `/var/cache/apt` 284 MB → 56 KB;
      1 solo kernel y journal de 79 MB (nada que purgar)
- [x] Docker: sin Docker por ahora
- [x] Modelos de IA locales: no se usan (decisión 14-dic)

## Escritorio GNOME (14-dic-2026)

Detalle y evidencias: [`PLAN.md`](PLAN.md) §14.

- [x] Auditoría de sesiones: Wayland pura, sin sesión X11 alternativa,
      0 servicios fallidos (`PLAN.md` §14.1)
- [x] Inventario de 13 extensiones (6 usuario + 7 sistema) y estado
      (`PLAN.md` §14.2)
- [x] Evaluar medidores de recursos y elegir **`vitals widget`**
      (`PLAN.md` §14.3)
- [x] Descartar conky (incompatible con GNOME Wayland): desinstalado, purgado
      y eliminado su instalador (`PLAN.md` §14.1, §14.3)
- [x] Parchear detección de GPU en `vitals widget` (ruta sysfs obsoleta)
      (`PLAN.md` §14.4)
- [x] Silenciar aviso «Missing theme snaps» de `snapd-desktop-integration`
      (`PLAN.md` §14.5)
- [x] Limpiar 3 extensiones fantasma de `enabled-extensions`
      (`clipboard-indicator`, `blur-my-shell`, `Vitals@CoreCoding.com`)
- [x] Relogin para activar el parche de GPU de `vitals widget` (14-dic)
- [x] `ufw` activado (14-dic): `deny incoming`, `allow outgoing` y
      8081/19000/19001/tcp para Expo; verificado internet y loopback
- [x] GPU real vía `fdinfo`/`drm-client-id` en `vitals widget` (14-dic):
      busy-time por motor; la aproximación por frecuencia marcaba 0 %
      en reposo con ~13 % de render real. Backup `gpu.js.bak-freq-20261214`

## Proyectos y Android

- [x] Rmind: dependencias recreadas (`node_modules` 2,7 GB) y
      `android/local.properties`
- [x] `rmind-studio`: `npm ci` (81 paquetes, 144 MB) y venv del alineador
      en Python 3.14 (`faster-whisper` + `ctranslate2`, probado con audio
      real); `verify:env` 8/9. Queda el venv 3.12 completo (`skia`/Kokoro)
- [ ] Dependencias del resto de proyectos activos (landings, sdd, motico)
- [x] Bare puentes `D:\Repositorios\motico-app.git` y
      `D:\Repositorios\rmind-studio.git` creados
- [x] Repos publicados en GitHub: `dubanfcc/rmind-studio` (`782893a`)
      y `dubanfcc/motico-app` (`98d4e03`), con `origin` en ext4 y en `F:`
- [x] Remotos HTTPS migrados a SSH (`git@github.com:`); la clave
      `id_ed25519_github` responde *Hi dubanfcc!*
- [x] Android SDK mínimo (`cmdline-tools`, platforms 35/36, emulator)
- [x] AVD `rmind_api35` creado
- [x] Prueba web-first (`expo start --web`)
- [x] Prueba nativa en emulador KVM (APK debug generado)

Detalle Android: [`Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md`](Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md).

## Futuro

- [ ] Windows 10 → Win11 in-place (verificar TPM/PTT, `C:` >40 GB libres)
- [ ] Confirmar una semana de uso estable en Ubuntu antes del upgrade
