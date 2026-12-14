# Resumen de implementación: migración Windows 10 → Ubuntu 26.04 (dual boot)

Documento de sesión: qué se planeó en Windows, qué se implementó en Ubuntu,
qué falló, qué se corrigió y qué queda pendiente. Es además un **runbook**
repetible paso a paso (sección 12).

- Origen del plan: `PLAN.md` (secciones 1–12) en la raíz del repo.
- Scripts: `Migracion/Migrar-A-Ubuntu.ps1`, `Migracion/Restaurar-En-Ubuntu.sh`.
- Convención: ✅ verificado en disco/sistema · 📋 planeado, no ejecutado/verificado · ⚠️ divergencia.
- Actualizado 2026-12-14: KVM en grupos `kvm,input`, Java 17, Chrome Sync
  resuelto, Docker cerrado de facto, zram 6 GB activo y swap real
  (2,6 GB usados).

---

## 0. Resumen ejecutivo

| Fase | Estado |
|---|---|
| Plan y diseño (PLAN.md) | ✅ |
| Backup Windows `F:\` → `D:\` | ✅ 51 GB, 670.336 archivos, 0 errores |
| Liberación de espacio + partición 120 GB Ubuntu | ✅ (AOMEI) |
| USB booteable Ubuntu 26.04 LTS | ✅ |
| Scripts de migración (PS1 + SH) | ✅ creados y ejecutados dic-2026 |
| Instalación Ubuntu 26.04 dual boot | ✅ |
| Montaje fijo `D:` en `/mnt/Datos` (ntfs3) | ✅ |
| Restauración de config/datos | ✅ con salvedades (extensiones, ver §6) |
| Endurecimiento del script restore | ✅ probado en dry-run, desplegado en D: |
| Incidente re-ejecución script viejo | ⚠️ contenido; db de sesiones dic perdida (§8) |
| Repo git + push GitHub | ✅ `55cf890` en `dubanfcc/migracion-win-ubun` |
| Post-instalación §8 (zram, KVM grupos, Android) | ✅ KVM, Android y zram; swapfile 4 GB por revisar (§10) |
| Actualización Windows → Win11 | 📋 pendiente (PLAN §12) |

---

## 1. Punto de partida (Windows, PLAN.md §1–2)

- Equipo: laptop i5-8365U (8.ª gen), Intel UHD 620, 16 GB RAM.
- Carga simultánea: Chrome (~50 pestañas), VS Code, DeepAI Code, OpenCode,
  Hermes Agent, Android Studio (AVD), OBS Studio.
- Photoshop/CapCut se quedan en Windows (sin nativo Linux); en Ubuntu,
  alternativas (GIMP/Krita/Kdenlive/Photopea web).
- Discos: SSD M.2 500 GB (`C:` Win10 ~292 GB casi lleno, 18,8 GB libres;
  `F:` NTFS 184 GB con proyectos) + HDD 1 TB (`D:` 507 GB libres).

## 2. Diseño y decisiones (PLAN.md §3, §6, §11, §12)

1. **Ubuntu 120 GB ext4** en el SSD, `/` solo en espacio libre creado desde
   `F:`; EFI compartida **sin formatear**.
2. **HDD `D:` se mantiene NTFS** compartido: Ubuntu lo lee/escribe con
   `ntfs3` nativo. Solo archivos estáticos (descargas, grabaciones OBS,
   assets); nada de `node_modules`/ejecutables Linux allí.
3. **Modelo híbrido de proyectos**: código activo → copia en ext4
   (`~/proyectos`), sin `node_modules`/`.venv`/`build` (~27,4 GB
   regenerables); sincronización entre SOs por Git; Windows conserva su
   copia para Photoshop/CapCut. Nunca editar la misma copia en ambos SO
   sin sincronizar antes.
4. **Ubuntu = entorno principal de código**; Windows 10 no se mantiene
   (fin de soporte oct-2025): se actualiza a **Win11 in-place** tras probar
   Ubuntu ~1 semana y con `C:` >40 GB libres, verificando TPM/PTT antes.

## 3. Preparación en Windows — paso a paso (PLAN.md §5)

1. ✅ Backup completo `F:\escritorio` → `D:\Backup-F-PreDualBoot\`
   (robocopy, 51.000 GB, 670.336 archivos, **0 errores**, ~51 min).
2. ✅ BitLocker verificado con `manage-bde`: C: y F: **descifrados por
   completo**; no aplicaba clave de recuperación.
3. ✅ Inicio rápido: `HiberbootEnabled=1` pero hibernación deshabilitada
   (`powercfg /a`: sin `hiberfil.sys`); apagado completo en la práctica.
   Usuario lo marcó hecho igualmente.
4. ✅ Liberar/mover antes de tocar particiones:
   papelera vaciada (4,7 GB), `descargas` → `D:\guitarra-cursos`, AVDs →
   `D:\Android`, `EMPRENDIMIENTOS` → `D:\EMPRENDIMIENTOS`.
   Resultado: `F:` con **133,0 GB libres**.
5. ✅ Encoger `F:` en 120 GB con **AOMEI Partition Assistant** (el
   Administrador de discos solo dejaba 43.000 MB por archivos
   inamovibles): `F:` quedó en 63,87 GB (13,0 GB libres) y **120,00 GB sin
   asignar** al final del SSD. No se creó volumen nuevo: lo usó el
   instalador de Ubuntu.
6. ✅ USB booteable UEFI (GPT) con Ubuntu 26.04 LTS (Rufus/Ventoy).
7. ✅ Listados generados el 10-dic en `D:\Backup-F-PreDualBoot\Listados\`:
   pestañas Yandex (1.565 URLs), marcadores Yandex (655 + HTML
   importable a Chrome) y programas instalados (238 entradas).

## 4. Scripts de migración (PLAN.md §10–11)

Dos scripts, uno por SO, en `Migracion/`:

### 4.1 `Migrar-A-Ubuntu.ps1` (Windows, ejecutado 10-dic-2026 ✅)

Copia a `D:\Migracion-Ubuntu\` (carpetas `01`–`10`), con opciones
`-DryRun`, `-IncludeChatState`, `-ExcludeSecrets`, `-SkipProjects`, `-Force`:

1. **Navegadores**: archivos clave de Chrome/Yandex (sin contraseñas:
   cifrado DPAPI no transferible a Linux; método principal = Chrome Sync).
2. **VS Code**: `settings.json`, `keybindings.json`, `snippets\`,
   `profiles\` (+ `globalStorage`/`workspaceStorage` solo con
   `-IncludeChatState`) y **`extensions.txt`** (`code --list-extensions`).
3. **OpenCode**: `.config\opencode` completo + `.local\share\opencode`
   (`opencode.db`, `storage\`, `snapshot\`) — rutas XDG ya portables.
4. **Hermes**: `.hermes\config.yaml` y `.env` (secretos, medio seguro).
   *(Histórico: Hermes se desinstaló después desde Windows y ya no se usa.)*
5. **DeepAI Code**: `userdata` (settings/keybindings; hilos con rutas
   Windows no garantizados).
6. **Proyectos** `F:\escritorio` **excluyendo** `node_modules`, `.venv`,
   `build`, `dist` y cachés (~27,4 GB), conservando `.git`.
7. **OmniRoute**: binario pinneado por versión + `~/.omniroute`.
8. **Antigravity**: `.gemini` y roaming (sin `browser-profile`).
9. **Git**: `.gitconfig` + ignore global.
10. **OBS**: perfiles `basic/` + `global.ini`/`user.ini` (sin
    `plugin_config`: binarios Windows).

Genera además `LEEME-Migracion.txt`. Cierre real dic-2026: las 10
secciones sin error + advertencia de secretos.

### 4.2 `Restaurar-En-Ubuntu.sh` (este Ubuntu)

Inverso del PS1: fusiona cada carpeta en su destino XDG, respeta
destinos que ya existen (Chrome, OmniRoute, Antigravity, OBS: avisa y no
pisa), instala OmniRoute con `npm i -g` y las extensiones con
`code --install-extension`. Su endurecimiento completo va en §7.

## 5. Instalación de Ubuntu y montaje de D: (PLAN.md §6–7)

1. ✅ Instalación manual: `/` ext4 **solo** en los 120 GB libres del SSD;
   EFI existente montada en `/boot/efi` **sin formatear** (dual boot
   GRUB intacto). Sin partición swap separada.
2. ⚠️ Swap resultante: `/swap.img` de **4 GB** (no los 8 GB planeados);
   con zram de 6 GB por delante, 2,6 GB usados en el swapfile.
3. ✅ `D:` (HDD NTFS, sin cambiar formato) montado fijo en `/mnt/Datos`
   con driver `ntfs3`, `defaults,noatime,nofail,uid=1000,gid=1000`
   (verificado: `rw,noatime,uid=1000,gid=1000,acl,iocharset=utf8`).
   Rutas fijas para Chrome (descargas) y OBS (grabaciones
   `/mnt/Datos/grabaciones-obs`, MKV recomendado).

## 6. Restauración en Ubuntu — qué hizo y qué no

Al ejecutar el restore (dic-2026), por bloques:

- ✅ **OpenCode**: config fusionada en `~/.config/opencode`; `account.json`,
  `auth.json`, `mcp-auth.json`, `opencode.db`, `storage/` y `snapshot/`
  en `~/.local/share/opencode`. Sesiones legibles; reanudar depende de
  rutas de proyecto.
- ✅ **Hermes** (histórico): `config.yaml` + `.env` en `~/.hermes`.
  Hoy retirado: no reinstalar (ver §10).
- ✅ **VS Code**: settings/keybindings/snippets/perfiles/chat models
  fusionados. Perfiles regenerados en Linux (extensiones con binarios
  nativos se reinstalan, no se copian).
- ⚠️ **Extensiones: el loop falló en silencio.** `extensions.txt` venía de
  PowerShell 5.1 con **BOM UTF-8 + CRLF**; cada ID llegaba con `\r` (y el
  primero con BOM) y `code --install-extension` rechazaba todos.
  Mitigación posterior: Settings Sync dejó **49 extensiones instaladas**;
  faltan 4 de la lista de 52 (`blackboxapp.blackbox`,
  `blackboxapp.blackboxagent`, `codeium.codeium`,
  `rooveterinaryinc.roo-cline`).
- ✅ **Chrome**: no pisó el perfil existente (aviso); contraseñas/cookies
  exigen Sync o re-login (DPAPI). Yandex no tiene Linux: marcadores por
  HTML importado.
- ✅ **DeepAI**: copia manual de `userdata` (las rutas de `userData`
  varían por versión; no se pisa a ciegas).
- ✅ **Proyectos** → `~/proyectos/` fusionados sin regenerables (hoy
  ~19 GB, incl. este repo `ubuntu-windows`).
- ✅ **OmniRoute**: instalado vía npm (`omniroute 3.8.50` verificado) y
  datos en `~/.omniroute` sin pisar instalación existente.
- ✅ **Antigravity**: datos `~/.gemini` y roaming → `~/.config/Antigravity`
  sin pisar lo existente; re-login Google y rutas Windows en
  `mcp_config.json` quedan como revisión manual.
- ✅ **Git**: `.gitconfig` + ignore global (credenciales HTTPS no migran:
  re-login/`gh auth login`; clave `windows.appendatomically` inofensiva).
- ✅ **OBS**: perfiles e ini sin pisar `basic/` existente; plugins se
  reinstalan en Linux y rutas `D:\` → `/mnt/Datos` se ajustan a mano.

## 7. Endurecimiento del script restore (dic-2026, verificado)

Problemas del script original y su corrección en `Migracion/Restaurar-En-Ubuntu.sh`:

1. **Sin dry-run**: cualquier argumento se ignoraba y ejecutaba. Ahora
   `--dry-run`/`-n` no escribe nada (probado con HOME falso y real:
   0 archivos, 0 backups) y opción desconocida sale con código 2.
2. **Anidación `cp -a`**: copiar carpeta sobre carpeta existente creaba
   `destino/destino`. Ahora fusiona `origen/. → destino/`.
3. **Sin red de seguridad**: antes de sobrescribir un destino existente,
   copia fechada en `~/.local/state/restaurar-ubuntu/<AAAAmmdd-HHMMSS>/`.
4. **DB insegura**: si existe `opencode.db-wal` (OpenCode abierto o
   cierre sucio), **omite** copiar `opencode.db` (pisar el `.db` deja el
   wal huérfano e incompatible).
5. **Proyectos**: si `~/proyectos` ya tiene contenido, no fusiona encima.
6. **Extensiones**: limpia BOM y CR por línea (+ última línea sin `\n`);
   el PS1 productor ahora escribe sin BOM con
   `[IO.File]::WriteAllLines` (UTF-8 sin BOM, PS 5.1 compatible).
7. **Despliegue**: script endurecido copiado a ambas ubicaciones en D:
   (`/mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh` y su gemela en
   `Migracion/`), hashes idénticos al repo; `extensions.txt` de D:
   reescrito sin BOM/CR (52 entradas).
8. `--help` imprime la cabecera de seguridad del propio script.
9. Roaming de Antigravity: backup previo del destino antes de fusionar.

## 8. Incidente 12-dic-2026: re-ejecución del script viejo (análisis)

**Qué pasó:** se ejecutó por error la copia **vieja** de D: (sin
`--dry-run`) sobre el Ubuntu ya restaurado; el `head` del pipe cortó la
salida y el script murió por SIGPIPE en el bucle de extensiones, tras
pisar los bloques de OpenCode, Hermes y VS Code.

**Detección (evidencia, no suposición):** ctimes de destino (el `cp -a`
conserva mtime pero no ctime) + hashes contra el origen en D: +
directorios anidados creados.

**Daño y recuperación:**

| Elemento | Resultado |
|---|---|
| `opencode.db` | Sobrescrita con copia Windows (tabla `session` hasta 17-oct). Rescate dic-13 (replay wal `repair-backups/` 910 frames + `.recover`, 95.430 filas): `tema-win11`/subagentes dic sí están en `session_v2` viva; `migracion` (`ses_d9c5…`) sin filas de mensaje recuperables — contenido perdido, productos intactos. Local: `Migracion/rescate-accidente-2026-12-13/` (no pusheado) |
| VS Code `settings.json` | Sobrescrita → **restaurada** desde Local History (`User/History`, versión Ubuntu 11-dic; diferencia: 4 claves) |
| Hermes, `auth.json`, `account/mcp-auth`, `chatLanguageModels` | Sobrescritos pero **idénticos** a D: (sin pérdida) |
| Carpetas anidadas (`storage/storage`, `snapshot/snapshot`, `snippets/snippets`, `profiles/profiles`, `config-opencode/`) | Borradas; originales intactos |
| `~/proyectos`, Git, OBS, Antigravity, Chrome | No alcanzados (script muerto antes); git limpio |
| Extensiones | Ninguna instalada (loop roto por BOM/CR) |

**Lecciones:** (1) no re-ejecutar el restore sobre un sistema ya
restaurado — de ahí las guardas de §7; (2) verificar ruta y contenido
del script antes de ejecutar; (3) una db SQLite en WAL no se copia
pisando solo el `.db`: wal/shm forman un conjunto inconsistente si el
main cambia por debajo.

## 9. Git y GitHub

- ✅ Repo `ubuntu-windows` con `PLAN.md` + `Migracion/` versionados.
- ✅ Commit `55cf890` *"feat(migracion): endurecer restauracion Ubuntu y
  registrar PLAN dual-boot"* (7 archivos; dumps de rescate excluidos vía
  `.gitignore`).
- ✅ Push a `github.com/dubanfcc/migracion-win-ubun` por SSH: clave
  dedicada `~/.ssh/id_ed25519_github` (pública agregada en GitHub),
  `core.sshCommand` local; `origin/main` sincronizado y verificado.

## 10. Estado actual verificado en este Ubuntu (dic-2026)

| Pieza | Estado |
|---|---|
| SO / kernel | Ubuntu 26.04.1 LTS · 7.0.0-48-generic |
| VS Code | 1.150.0 · 49 extensiones instaladas |
| OpenCode | v2.5.1 · config/datos en rutas XDG |
| Chrome | 159.0.8154.58 · perfil propio con Chrome Sync (marcadores/contraseñas ok) |
| OBS | 33.0.2 · rutas de grabación en `/mnt/Datos/grabaciones-obs` · plugins ok |
| Node / npm / Python / Git | v22.24.0 / 10.9.9 / 3.14.4 / 2.53.0 |
| Java | OpenJDK 17 en `~/opt/jdk-17` |
| Android | SDK mínimo + AVD `rmind_api35` · pruebas web y nativa hechas |
| OmniRoute | 3.8.50 (npm global) · datos en `~/.omniroute` |
| Hermes | **Retirado**: desinstalado desde Windows (dic-2026), ya no se usa ni se reinstala; queda solo el dir local histórico `~/.hermes` |
| Antigravity/DeepAI | dirs presentes (`~/.gemini`, `~/.config/Antigravity`) |
| `D:` montado | `/mnt/Datos` ntfs3 rw uid=1000 ✅ |
| `~/proyectos` | ~19 GB (código activo sin regenerables) |
| Swap | ✅ `/swap.img` 4 GB (2,6 GB usados); zram por delante de disco |
| zram | ✅ `/dev/zram0` 6 GB zstd, prioridad 100; swappiness 180, page-cluster 0 |
| KVM | ✅ usuario en grupos `kvm,input`; `/dev/kvm` accesible; AVD probado |
| Docker / IA local | sin Docker y sin modelos locales (decisión 14-dic) |

## 11. Análisis: qué funcionó, qué falló, riesgos

**Funcionó:** backup robocopy íntegro antes de tocar particiones;
decisión NTFS-para-estáticos + ext4-para-código; exclusión de
regenerables (~27 GB ahorrados); no-pisar perfiles existentes; Settings
Sync como segunda vía de extensiones/ajustes; Local History de VS Code
como recuperación de settings; git como sincronizador entre SOs.

**Falló y por qué:**
- `extensions.txt` BOM/CR del PS 5.1 → loop bash inútil en silencio.
- `cp -a` dir→dir anida (semántica GNU cp): sin fusión explícita ni
  backups, un re-run pisa archivos sueltos y anida carpetas.
- Copia de `opencode.db` sin su wal coherente: pérdida silenciosa de
  sesiones recientes (el wal quedó de otra generación e SQLite lo
  descartó).
- Ejecución sin verificación de ruta/script (error humano) amplificó
  todo lo anterior.
- Post-instalación §8: KVM y Android resueltos el 14-dic; zram activo (6 GB,
  zstd). Swapfile de 4 GB se queda justo bajo carga (2,6 GB usados).

**Riesgos abiertos:** secretos solo en `.env`/`auth.json` locales (bien,
nunca al repo); dumps de rescate con texto de sesiones fuera de git a
propósito; doble copia de código Windows/Ubuntu exige disciplina git
(nunca editar la misma copia en ambos SO sin sincronizar).

## 12. Runbook repetible (paso a paso, orden seguro)

**En Windows**
1. Cerrar Chrome/VS Code/OpenCode/Hermes. Backup de proyectos a disco
   externo y verificar (conteo + 0 errores).
2. Activar Chrome Sync; exportar marcadores Yandex si aplica.
3. Fast Startup off; BitLocker estado revisado.
4. Ejecutar `Migrar-A-Ubuntu.ps1 -DryRun`, revisar salida, luego real.
   Verificar `D:\Migracion-Ubuntu\` (carpetas 01–10 + LEEME).

**Particionado e instalación**
5. Encoger la partición de datos dejando el espacio libre **sin asignar**
   (AOMEI/GParted); no crear volumen nuevo.
6. USB Ubuntu; instalación manual: `/` en el espacio libre, EFI existente
   **sin formatear**, sin swap separada.

**En Ubuntu (primer arranque)**
7. Montar `D:` fijo en `/mnt/Datos` (GNOME Discos o fstab, `ntfs3`).
8. Instalar herramientas base (VS Code, Chrome, Node, Git, OBS, OpenCode).
9. **Dry-run primero**: `bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh --dry-run`
   y leer cada línea + guardas (wal, proyectos poblado).
10. Confirmar ruta del script (`head` del archivo: debe decir
    `--dry-run` y tener guardas). Cerrar apps. Ejecutar sin `--dry-run`.
11. Post: `npm/pip/gradle install` por proyecto; re-login
    Chrome/Hermes/DeepAI/Google; rutas `D:\`→`/mnt/Datos` en OBS y
    proyectos; plugins OBS; arrancar OmniRoute.
12. Post-instalación sistema: zram + swappiness, grupos `kvm`/`input`,
    `git-lfs`, limpieza de kernels/logs.
13. Versionar: commit de scripts/PLAN en el repo `ubuntu-windows` y push.

**Nunca:** re-ejecutar el restore sobre un sistema ya restaurado; copiar
`opencode.db` con OpenCode abierto; commitear `.env`, `auth.json` ni
dumps de rescate.

## 13. Pendientes (checklist)

- [x] Extensiones VS Code: 49 instaladas; las 4 restantes descartadas (no se necesitan).
- [x] Chrome Sync/re-login y marcadores/contraseñas (resuelto 14-dic).
- [x] Dependencias de Rmind recreadas (`node_modules`, `local.properties`).
- [ ] Dependencias del resto de proyectos activos (landings, sdd, motico, rmind-studio).
- [x] Rutas Windows residuales: DeepAI 0 reemplazos; OBS/Antigravity solo en logs.
- [x] `sincronizar-sesiones-opencode.py --apply`: 485 filas, 0 rutas Windows.
- [x] zram 6 GB (zstd, prioridad 100) + swappiness 180 + page-cluster 0.
- [x] Swapfile revisado: 4 GB, 2,6 GB usados sin presión (PSI 0); se mantiene.
- [x] Grupos `kvm`/`input` verificados (14-dic).
- [x] AVD `rmind_api35` creado y probado (web + nativa).
- [x] Docker: sin Docker por ahora (decisión 14-dic).
- [x] Modelos de IA locales: no se usan (decisión 14-dic).
- [x] Bare puentes `motico-app.git` y `rmind-studio.git` creados.
- [ ] Windows → Win11 cuando `C:` tenga >40 GB libres y Ubuntu lleve
      ~1 semana de uso real; verificar TPM/PTT con PC Health Check.
- [ ] Limpieza periódica: kernels viejos, `journalctl --vacuum`, cachés.

## Anexo: rutas clave

- Origen migración: `/mnt/Datos/Migracion-Ubuntu/` (01–10 + scripts).
- Repo y scripts: `~/proyectos/1-PROYECTOS-VSCODE/ubuntu-windows/`
  (`PLAN.md`, `Migracion/`).
- Backups futuros del restore: `~/.local/state/restaurar-ubuntu/<fecha>/`.
- Rescate incidente (local, fuera de git):
  `Migracion/rescate-accidente-2026-12-13/` en este equipo.
