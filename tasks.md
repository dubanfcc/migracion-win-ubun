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
- [ ] 4 extensiones VS Code faltantes (`blackboxapp.blackbox`,
      `blackboxapp.blackboxagent`, `codeium.codeium`,
      `rooveterinaryinc.roo-cline`)
- [ ] Revisar rutas Windows residuales en DeepAI/OpenCode/OBS/Antigravity
- [ ] Verificar en dry-run/apply `sincronizar-sesiones-opencode.py` y
      `reparar-rutas-deepai.py`
- [ ] Ajustar OBS a `/mnt/Datos/grabaciones-obs` y reinstalar plugins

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

## Sistema pendiente

- [x] KVM: usuario en grupos `kvm,input`
- [x] Java 17 (`~/opt/jdk-17`)
- [ ] zram (`systemd-zram-generator`) + swappiness ~180
- [ ] Revisar swap: 4 GB (2,3 GB usados); el plan pedía 8 GB
- [ ] Limpieza periódica: kernels viejos, `journalctl --vacuum`, cachés
- [x] Docker: sin Docker por ahora
- [ ] Decidir modelos de IA locales (si sí: objetivo 150 GB)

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
- [ ] Relogin para activar el parche de GPU de `vitals widget`
- [ ] Decidir si se activa `ufw` (ahora desactivado)
- [ ] Opcional: GPU real vía `fdinfo`/`drm-client-id` (sin root) en lugar de
      la aproximación por frecuencia

## Proyectos y Android

- [ ] Recrear dependencias por proyecto (`node_modules`, `.venv`, builds)
- [ ] Crear bare puentes `D:\Repositorios\motico-app.git` y
      `D:\Repositorios\rmind-studio.git`
- [ ] Android SDK mínimo (`cmdline-tools`, platform 35, emulator)
- [ ] Crear AVD `rmind_api35`
- [ ] `npm ci` + `android/local.properties` en Rmind
- [ ] Prueba web-first (`npx expo start --web --port 8082`)
- [ ] Prueba nativa en emulador KVM

Detalle Android: [`Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md`](Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md).

## Futuro

- [ ] Windows 10 → Win11 in-place (verificar TPM/PTT, `C:` >40 GB libres)
- [ ] Confirmar una semana de uso estable en Ubuntu antes del upgrade
