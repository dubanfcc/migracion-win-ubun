<img src="assets/icon.svg" width="64" height="64" alt="">

# ubuntu-windows

Documentación y scripts de la migración de Windows 10 a **Ubuntu 26.04 LTS en
dual boot**, más utilidades de escritorio creadas después. No es una
aplicación: es el registro operativo y las herramientas repetibles del cambio
de sistema.

- Plan maestro y estado real: [`PLAN.md`](PLAN.md).
- Resumen de la implementación y runbook: [`Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md`](Migracion/RESUMEN-IMPLEMENTACION-UBUNTU.md).

## Estructura

```
PLAN.md                        Plan completo: discos, particiones, migración,
                               reconciliación de copias y estado verificado.
tasks.md                       Checklist hecho/pendiente (se actualiza al cerrar tareas).
AGENTS.md                      Guía de lectura y reglas para agentes.
Migracion/
  Migrar-A-Ubuntu.ps1          Windows -> D:\Migracion-Ubuntu (carpetas 01-10).
  Restaurar-En-Ubuntu.sh       D:\Migracion-Ubuntu -> Ubuntu (con --dry-run).
  reparar-rutas-deepai.py      Remapea rutas Windows en statev2.sqlite (DeepAI).
  sincronizar-sesiones-opencode.py  Remapea directory/worktree en opencode.db.
  LEEME-DeepAI-Ubuntu.txt      Runbook específico de DeepAI Code.
  PLAN-RMIND-UBUNTU-EMULADOR.md  Android SDK mínimo + AVD con KVM.
  RESUMEN-IMPLEMENTACION-UBUNTU.md  Qué se hizo, qué falló y checklist.
  sesion-tema-win11-rescatada.md    Registro histórico de una sesión rescatada.
web-fondo-pantalla/
  web-fondo.py                 Web como fondo en GNOME/Wayland (modo foto o vivo).
  instalar-autostart.sh        Arranque automático al iniciar sesión.
  instalar-artificial-analysis.sh  Fondo oscuro del índice de Artificial Analysis.
  desinstalar.sh               Quita el autostart y restaura el fondo anterior.
limpiar-temas-win11.sh         Mueve temas/iconos Win11 no usados (simula por defecto).
assets/icon.svg                Icono del repo.
```

## Orden de uso (migración completa)

1. **Windows**: cerrar Chrome/VS Code/OpenCode (y apps con SQLite abierta) y
   ejecutar primero en simulación:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Migracion\Migrar-A-Ubuntu.ps1 -DryRun
   powershell -ExecutionPolicy Bypass -File .\Migracion\Migrar-A-Ubuntu.ps1
   ```

2. **Ubuntu**: montar `D:` en `/mnt/Datos` y **probar** la restauración:

   ```bash
   bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh --dry-run
   bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh
   ```

3. Post-migración: `npm/pnpm install`, recrear `.venv`, builds, re-login de
   navegadores y revisar rutas `D:\` → `/mnt/Datos`.

## Utilidades

```bash
# Web como fondo (gráfico/dashboard, captura cada 5 min)
python3 web-fondo-pantalla/web-fondo.py foto https://ejemplo/dashboard --intervalo 300

# Autostart de ese fondo
web-fondo-pantalla/instalar-autostart.sh https://ejemplo/dashboard 300

# Temas Win11: simulación por defecto; --aplicar mueve; --deshacer revierte
./limpiar-temas-win11.sh
```

## Seguridad

- `D:\Migracion-Ubuntu\` contiene secretos (`.env`, `auth.json`,
  `mcp-auth.json`, tokens). Es un disco local: **no** subir esa carpeta a la
  nube ni a git.
- Este repo ignora `.env`, `auth.json`, `mcp-auth.json`, `account.json` y los
  dumps de rescate de sesiones.
- Nunca re-ejecutar la restauración sobre un sistema ya restaurado; usar
  siempre `--dry-run` primero y verificar la ruta del script.
