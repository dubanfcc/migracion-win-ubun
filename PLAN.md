# Plan: Ubuntu 26.04 LTS en Dual Boot con Windows 10

## 1. Hardware y carga de trabajo

- Laptop Intel Core i5 de 8.ª generación, Intel UHD Graphics 620, 16 GB de RAM.
- Uso simultáneo: Chrome (~50 pestañas), VS Code, DeepAI Code, OpenCode,
  Hermes Agent, Android Studio (AVD), OBS Studio.
- Photoshop y CapCut se quedan en Windows (sin versión nativa para Linux;
  Wine es inestable para este uso). En Ubuntu se usan alternativas si hace
  falta: GIMP / Krita / Kdenlive / Photopea (web).
- BIOS: se mantiene SATA en AHCI y Boot Mode en UEFI. Verificar que VT-x
  esté activado (necesario para KVM / emulador de Android).

## 2. Discos actuales

### Disco 0 — SSD M.2 (~500 GB)

- `C:\` (~292 GB): Windows 10 y programas. Solo ~18,8 GB libres. **No tocar.**
- `F:\` (~184 GB, NTFS cifrado con BitLocker/cifrado de dispositivo):
  carpetas de usuario y proyectos. Estado actual: **50,9 GB usados /
  133,0 GB libres** (medido tras mover los emuladores). Contenido:
  - `escritorio` (proyectos): 45,7 GB
    - `revelaciones-mentales`: 22,1 GB
    - `TRABAJO-REMOTO`: 9,4 GB
    - `motico`: 6,5 GB
    - `OBS-stream-twitch`: 4,9 GB
    - `1-PROYECTOS-VSCODE`: 1,9 GB
  - `obs-studio`: 2,2 GB (instalación portable de OBS en F:)
  - Ya liberado/movido: `EMPRENDIMIENTOS` (15,5 GB) → `D:\EMPRENDIMIENTOS`,
    cursos de `descargas` (13,6 GB) → `D:\guitarra-cursos-downoads`,
    AVDs de Android (18,0 GB) → `D:\Android`, papelera vaciada (4,7 GB).
  - **Carpetas regenerables dentro de proyectos (~27,4 GB)**: `node_modules`,
    `build` y `.venv` que se recrean con `install`/recompilar y no hace falta
    copiar a Ubuntu. Las mayores: `revelaciones-mentales\...\Rmind\node_modules`
    (8,2 GB), su copia de seguridad `node_modules` (4,5 GB) y `build` (2,4+1,4 GB),
    `motico\...\node_modules` (5,0 GB) y su `build` (1,2 GB), `.venv` varios (1,6 GB).

### Disco 1 — HDD HGST 1 TB (~931 GB)

- `D:\`: almacenamiento general, **507,0 GB libres**. Se mantiene en **NTFS**
  (ver sección 6). Contiene además `documentos` (125 GB), `videos` (108 GB),
  `guitarra-cursos-downoads` (106 GB), `descargas` (26 GB),
  `programas` (25 GB), `EMPRENDIMIENTOS` (15,5 GB), `Android` (18 GB,
  emuladores de Windows recién movidos) y
  `grabaciones-obs\` (carpeta vacía ya creada).

## 3. Arquitectura objetivo

| Disco | Partición | Uso |
|---|---|---|
| SSD M.2 | EFI existente | Compartida Windows + Ubuntu/GRUB. **No formatear.** |
| SSD M.2 | `C:\` (~292 GB) | Windows 10 intacto |
| SSD M.2 | `F:\` reducida a ~64 GB | Usuario/proyectos Windows activos |
| SSD M.2 | **Ubuntu 120 GB ext4** | Sistema + desarrollo + Android/KVM + OBS |
| HDD | `D:\` NTFS (~931 GB) | Estático y compartido: descargas, grabaciones OBS, assets, archivo |

## 4. Tamaño de Ubuntu: 120 GB

Presupuesto estimado (primeros 6 meses):

| Concepto | Espacio |
|---|---|
| Ubuntu 26.04 + actualizaciones, kernels, snaps | ~20 GB |
| Swapfile (8 GB, con zram) | 8 GB |
| Chrome: perfil, caché, extensiones | ~6 GB |
| VS Code + extensiones | ~4 GB |
| DeepAI / OpenCode / Hermes / Node / Python | ~6 GB |
| Android Studio + SDK + imágenes de sistema | ~8 GB |
| AVDs de Android (máx. 2) | ~18 GB |
| Caché Gradle + compilaciones | ~7 GB |
| OBS + alternativas creativas + códecs | ~8 GB |
| Proyectos de código activos (sin copiar `node_modules`) | ~15 GB |
| Cachés, logs, `/var`, temporales | ~8 GB |
| **Total esperado** | **~108 GB** |

70 GB quedaría corto en pocos meses. 120 GB deja margen razonable.

> Pendiente de confirmar: si se usarán Docker o modelos de IA locales,
> sumar 30–60 GB y subir el objetivo a ~150 GB.

### Cómo conseguir los 120 GB desde F:

Progreso: F: tiene **133,0 GB libres**. Encogerlo 120 GB deja F: en ~64 GB
con ~13 GB libres, colchón suficiente (el lado Windows queda en
mantenimiento mientras el desarrollo pasa a Ubuntu). **Ya no hace falta
mover más proyectos para habilitar los 120 GB.**

- [x] Vaciar la papelera de F: (4,7 GB liberados).
- [x] `descargas` (cursos de guitarra) movido a `D:\guitarra-cursos-downoads`.
- [x] `EMPRENDIMIENTOS` (15,5 GB) movido a `D:\EMPRENDIMIENTOS`.
- [x] AVDs de Windows (`F:\Android\avd`, 18,0 GB) movidos a `D:\Android`.
- [ ] Opcional: borrar las carpetas regenerables (~27,4 GB, ver sección 2)
      dentro de los proyectos antes de copiarlos a Ubuntu.
- [x] Encoger `F:\` en 120 GB. **Nota**: Administración de discos de
  Windows solo deja reducir 43.000 MB (archivos/metadatos inamovibles al
  final del volumen NTFS). Usar **AOMEI Partition Assistant** (Resize:
  F: de 183,87 GB a 63,87 GB arrastrando el borde derecho; el espacio
  libre de 120 GB queda a la derecha de F:) o GParted desde el USB de
  Ubuntu. El backup de la sección 5.1 ya esta hecho antes de esto.
  No crear volumen nuevo: ese espacio libre lo usa el instalador de Ubuntu.
  **Hecho y verificado**: Disco 0 con 120,00 GB sin asignar al final,
  F: 63,87 GB (13,0 GB libres).

## 5. Preparación en Windows (antes de instalar)

1. Backup de `F:\` en `D:\` y verificarlo. **Hecho** (10-dic-2026):
   `D:\Backup-F-PreDualBoot\` — robocopy 51,000 GB, 670.336 archivos,
   **0 errores**, ~51 min de copia efectiva. Verificado en disco.
2. BitLocker: **resuelto, no aplica**. Verificado con `manage-bde -status`:
   C: y F: estan en "Descifrado completo" (0,0% cifrado, Metodo: Ninguno,
   Proteccion desactivada, sin protectores de clave). Nunca hubo cifrado
   activo, asi que no hay claves que guardar ni nada que descifrar antes
   de redimensionar F:. (La apariencia de "NTFS cifrado" era un error de
   interpretacion inicial.)
3. **Inicio rápido (Fast Startup)**: verificado — el registro
   (`HiberbootEnabled`) está en 1, pero la hibernación está deshabilitada
   (sin `hiberfil.sys`; `powercfg /a` reporta "Inicio rápido no
   disponible"), así que en la práctica **no está activo** y Windows hace
   apagado completo. Aun así, por limpieza poner `HiberbootEnabled` en 0
   antes de instalar (imprescindible para escribir en NTFS desde Ubuntu,
   sección 6).
   - Actualizacion: el usuario reporto haberlo hecho ("listo"). **Hecho.**
4. Liberar/mover lo indicado en la sección 4. **Hecho** (F: 133 GB libres).
5. Encoger `F:\` 120 GB (sin formatear el espacio resultante). Windows
   DiskMgmt solo permite 43 GB; usar AOMEI Partition Assistant (o GParted
   desde el USB de Ubuntu) hasta dejar F: en ~63,87 GB. **Hecho** con
   AOMEI y verificado: 120,00 GB sin asignar al final del SSD.
6. USB booteable UEFI (GPT) con Ubuntu 26.04 LTS (Rufus o Ventoy). **Hecho** (usuario reporto USB creado).

## 6. HDD (D:) compartido desde Ubuntu — NTFS se mantiene

Decisión: **no cambiar el formato de `D:\`**. Ubuntu lee/escribe NTFS de
forma nativa con el driver `ntfs3` del kernel. Es el mejor formato para
compartir el HDD entre ambos sistemas.

| Formato | Windows | Ubuntu | Veredicto |
|---|---|---|---|
| NTFS (actual) | ✅ | ✅ lectura/escritura | Ideal para compartir |
| exFAT | ✅ | ✅ | Sin journal: más riesgo ante cortes de luz |
| ext4 | ❌ (sin utilidades de terceros) | ✅ | Solo disks exclusivos de Linux |

### Configuración en Ubuntu

1. **Montaje en ruta fija** (para que las rutas de Chrome/OBS no cambien),
   con GNOME Discos con automontaje, o entrada en `/etc/fstab`:
   ```
   UUID=<uuid-de-D>  /mnt/Datos  ntfs3  defaults,noatime,nofail,uid=1000,gid=1000  0  0
   ```
2. **Carpetas compartidas** (crear en Windows o Ubuntu). Nota: ya existe
   `D:\grabaciones-obs\` (vacía), que se puede usar directamente para OBS:
   ```
   D:\descargas            (ya existe)
   D:\grabaciones-obs      (ya existe)
   D:\Ubuntu-Compartido\Assets   (crear)
   ```
3. **Chrome:** Ajustes → Descargas → ubicación en
   `/mnt/Datos/descargas`
   (o activar "preguntar dónde guardar").
4. **OBS:** Ajustes → Salida → ruta de grabación en
   `/mnt/Datos/grabaciones-obs`.
   Grabar en **MKV** y convertir a MP4 con Remux si hace falta.
   El HDD soporta sin problema bitrates típicos de 1080p/4K
   (límite real ~80–140 MB/s); evitar descargas grandes mientras se graba.

### Condiciones y límites del HDD compartido

- Fast Startup desactivado (sección 5, paso 4): si no, Ubuntu monta el
  NTFS en solo lectura o marca el journal sucio.
- No suspender/hibernar Windows y luego escribir el NTFS desde Ubuntu.
- NTFS ignora permisos Linux: todo en D: queda accesible al usuario.
  Perfecto para descargas, grabaciones y assets.
- **No** guardar en el HDD: proyectos con `node_modules`, ejecutables de
  Linux ni nada que dependa de symlinks/permisos. Código y emuladores van
  al SSD rápido; el HDD es solo para archivos estáticos.

## 7. Instalación de Ubuntu

- Modo manual en el instalador.
- Crear `/` (ext4) **solo** en el espacio libre no asignado del SSD M.2.
- Montar la EFI existente en `/boot/efi` **sin formatearla**.
- Sin partición swap separada: swapfile de 8 GB dentro de Ubuntu.
- Doble verificación del disco destino antes de confirmar.

## 8. Post-instalación en Ubuntu

- KVM: `qemu-kvm`, `libvirt-daemon-system`; usuario en grupos `kvm` e
  `input`; regla udev para `/dev/kvm`; AVDs x86_64 con aceleración.
- zram (`systemd-zram-generator`) + swappiness ~180.
- Chrome: activar "Ahorro de memoria" (50 pestañas en 16 GB de RAM).
- Limpieza periódica: kernels viejos, `journalctl --vacuum`, cachés.
- Re-cifrar `F:\` en Windows si se descifró en el paso 5.3.

## 9. Decisiones pendientes

1. Clasificar las carpetas restantes de `F:\escritorio` en activas vs.
   archivo (`revelaciones-mentales` 22,1 GB, `TRABAJO-REMOTO`, `motico`,
   `OBS-stream-twitch`) solo para decidir qué código se copia a Ubuntu;
   ya no es requisito de espacio (F: tiene 133 GB libres).
2. Confirmar si habrá Docker y/o modelos de IA locales
   (si los hay: objetivo 150 GB, ver sección 4).

## 10. Migración de datos y configuración Windows → Ubuntu

### 10.1 Navegadores (Chrome y Yandex)

- **Chrome**:
  - Método seguro recomendado: activar **Chrome Sync** con cuenta Google
    en Windows antes de migrar (sincroniza marcadores, contraseñas,
    extensiones y ajustes; los grupos de pestañas guardados también se
    sincronizan entre dispositivos con la misma cuenta). Al iniciar sesión
    en el Chrome de Ubuntu se restaura casi todo.
  - Método manual (copia de perfil): cerrar Chrome y copiar
    `%LOCALAPPDATA%\Google\Chrome\User Data\Default` a
    `~/.config/google-chrome/Default` en Ubuntu (excluyendo cachés:
    `Cache`, `Code Cache`, `GPUCache`). Se conserva `Bookmarks`,
    `Preferences`, sesiones y grupos locales.
  - **Límite**: contraseñas, cookies y sesiones iniciadas están cifradas
    con DPAPI (clave de Windows) y **no se descifran en Linux**: habrá que
    volver a iniciar sesión en los sitios. Resolver con Sync o exportando
    contraseñas (CSV) antes de migrar.
- **Yandex Browser**: **no existe versión para Linux**. No se puede migrar
  el navegador tal cual. Opciones: exportar marcadores (HTML) e importarlos
  en Chrome/Firefox de Ubuntu; los grupos de pestañas de Yandex no se
  transfieren (recrear los grupos en Chrome con Sync, o exportar la lista
  de pestañas a un archivo de enlaces antes de borrar nada). Yandex puede
  seguir usándose en Windows para lo que ya tenga organizado.
  - Generado el 10-dic-2026 en `D:\Backup-F-PreDualBoot\Listados\`:
    `Pestanas-Yandex-URLs.txt` (1.565 URLs extraidas de los binarios de
    sesion en C:, incluye historial de navegacion de las pestanas, los
    grupos no salen separados), `Marcadores-Yandex.txt` (655 marcadores
    tras guardar las pestanas como marcadores en Yandex) y una version
    importable `Marcadores-Yandex.html` (Netscape HTML para Chrome/Firefox),
    con estructura de carpetas) y `Programas-instalados-Win10.txt/.csv`
    (238 entradas del registro de desinstalacion).

### 10.2 VS Code

- **Settings Sync** (cuenta Microsoft/GitHub): sincroniza ajustes,
  keybindings, snippets y la lista de extensiones. Es el método principal.
- Manual complementario (con VS Code cerrado):
  `%APPDATA%\Code\User\settings.json` y `keybindings.json`; carpeta
  `snippets\`; perfiles en `User\profiles\`.
- **Extensiones**: reinstalar en Linux desde el marketplace (no copiar
  `~/.vscode\extensions` de Windows: las extensiones con binarios nativos
  son por plataforma y VS Code las descarga de nuevo según el SO).
- **Sesiones de chat/agentes**: Copilot Chat y agentes similares guardan
  estado en `User\globalStorage` (p. ej. `github.copilot-chat`) y
  `workspaceStorage`. Al cambiar las rutas de los proyectos
  (`F:\escritorio\...` → `/home/<usuario>/...`) el ID de workspace cambia
  y las sesiones **pueden no reanudarse** ligadas al proyecto. La
  configuración y el código migran al 100 %; el hilo de chat abierto es lo
  único que puede no continuar en el nuevo SO.
- Proyectos: copiar solo el código fuente; **no** copiar `node_modules`,
  `.venv` ni `build` (~27,4 GB regenerables): se recrean en Ubuntu.

### 10.3 OpenCode

El más portable, porque ya usa rutas estilo XDG en Windows:

- Configuración: copiar `C:\Users\<usuario>\.config\opencode\`
  (`opencode.json`, agentes, comandos, plugins, skills, `AGENTS.md`) a
  `~/.config/opencode/` en Ubuntu.
- Sesiones e historial: copiar `C:\Users\<usuario>\.local\share\opencode\`
  (`opencode.db` SQLite, `storage\`, `snapshot\`) a
  `~/.local/share/opencode/`. **Cerrar OpenCode antes de copiar**
  (archivos `-wal`/`-shm` abiertos). Las sesiones quedan legibles;
  reanudarlas dentro de un proyecto depende de que las rutas coincidan o
  de remapear snapshots, pero el historial no se pierde.
- `auth.json` contiene credenciales: transferir solo por medio seguro
  (USB/backup cifrado), nunca por chat.
- Plugins con dependencias nativas: reinstalar en Linux en vez de copiar
  `node_modules`.

### 10.4 Hermes Agent

- Configuración del agente: `C:\Users\<usuario>\.hermes\config.yaml` y
  `.env` → copiar a `~/.hermes/` en Linux **solo por medio seguro**
  (`.env` lleva secretos). Reinstalar el agente en Ubuntu y luego copiar
  la config, en vez de copiar la instalación entera.
- La app de escritorio de Windows guarda datos en
  `%LOCALAPPDATA%\hermes\` (incluye binarios `.exe` mezclados con datos):
  **no copiar la carpeta completa**. Migrar config y, si se confirma en su
  momento, las bases de sesiones puntuales ya identificadas.

### 10.5 DeepAI Code

- Datos locales en Windows: `C:\Users\<usuario>\.deepai-code\` (`projects`,
  `userdata\` con `statev2.sqlite`, historial) y estado Electron en
  `%APPDATA%\deepai-code-v2\`.
- En Ubuntu la app guardará su estado en su propia ruta `userData`
  (típicamente `~/.config/...`). Copiar `settings.json`/`keybindings.json`
  si las rutas coinciden en la versión de Linux; el historial de hilos
  (`statev2.sqlite`) referencia rutas de proyectos de Windows, así que la
  reanudación perfecta de hilos entre SO **no está garantizada**: el
  código de los proyectos sí viaja completo (está en F:/D:), y los hilos
  de Windows seguirán disponibles iniciando Windows cuando se necesiten.

## 11. Proyectos del Escritorio: ¿mismas carpetas en Windows y Ubuntu?

Ubuntu puede montar `F:\escritorio` (NTFS) y trabajar sobre las carpetas
físicas exactas, pero **esa no es la opción recomendada para desarrollo
activo**. Problemas de trabajar el código directamente sobre NTFS desde
Linux:

- **Lo generado es por SO y no se comparte**: `node_modules` de Windows
  trae binarios `.node`/shims `.exe` inservibles en Linux (y viceversa);
  un `.venv` de Windows no funciona en Linux; `build/` de Gradle/Android
  y `local.properties` (rutas del SDK) difieren. Compartir la carpeta
  obliga a borrar y reinstalar dependencias cada vez que cambias de SO.
- **Semántica de archivos**: NTFS no guarda permisos de ejecución ni
  symlinks Unix (pnpm y herramientas Node los usan por todas partes),
  y es insensible a mayúsculas donde Linux distingue.
- **Rendimiento**: con 639 mil archivos pequeños en el Escritorio,
  búsquedas del IDE, `git status`, builds de Node/Gradle y watchers sobre
  NTFS van notablemente más lentos que sobre ext4 en el mismo SSD.
- **Git compartido**: alternar SOs sobre el mismo `.git` genera cambios
  fantasma (modo ejecutable, CRLF) y riesgo si un SO se apaga mal.

### Modelo recomendado (híbrido)

- **Código activo → copia en Ubuntu (ext4)**: clonar/copiar cada proyecto
  a `~/proyectos/<nombre>` sin `node_modules`/`.venv`/`build` (se recrean
  allí). Rápido y nativo para VS Code, Android Studio/KVM y terminal.
- **Sincronización entre copias = Git**: el hilo conductor es el repo.
  Si ya hay remoto (GitHub), push/pull normal. Si no lo hay, crear repos
  bare en `D:\Repositorios\<nombre>.git` como hub local entre SOs.
  «Trabajar en paralelo» en dual boot significa alternar con commits;
  físicamente solo un SO corre a la vez.
- **Assets estáticos → compartidos en NTFS**: media, documentos,
  proyectos de Photoshop/CapCut y archivos de `F:\escritorio` que no se
  compilan sí pueden vivir solo en F:/D: y abrirse desde ambos sistemas.
- **Windows conserva su copia** de los proyectos para Photoshop/CapCut
  y emergencias; Ubuntu es el entorno principal de desarrollo.
- Regla: nunca editar la misma copia del proyecto en ambos SO sin
  sincronizar antes (commit/push o rsync de fuentes excluyendo lo
  regenerable), para no divergir.

### Ejecución preparada

Scripts en `Migracion/` del repo (probados en modo simulación):

```powershell
# 1) Windows: cierra Chrome/VS Code/OpenCode/Hermes y ejecuta (copia a D:\Migracion-Ubuntu)
powershell -ExecutionPolicy Bypass -File .\Migracion\Migrar-A-Ubuntu.ps1
#    Opciones: -DryRun (simular), -IncludeChatState, -ExcludeSecrets, -SkipProjects, -Force
```

```bash
# 2) Ubuntu (con D: montado en /mnt/Datos):
bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh
```

El script de Windows copia navegadores (solo archivos clave), VS Code
(ajustes + `extensions.txt`), OpenCode (config + `opencode.db`), Hermes
(`config.yaml`/`.env`), DeepAI (settings/keybindings) y los proyectos de
`F:\escritorio` **excluyendo** `node_modules`, `.venv`, `build`, `dist` y
cachés (~27,4 GB regenerables), conservando `.git`. Genera además
`LEEME-Migracion.txt` en el destino. **Ejecutado y completado** (10-dic-2026):
las 6 secciones corrieron sin error y el script cerro con
`Listo. Destino: D:\Migracion-Ubuntu` + advertencia de secretos.
Destino listo para `Restaurar-En-Ubuntu.sh` tras instalar.

## 12. Decision: codear en Ubuntu; Windows pasa a Win11 (no quedarse en Win10)

Recomendacion cerrada tras revisar el equipo (i5-8365U, 16 GB RAM,
UHD 620, SSD 500 GB + HDD 1 TB):

- **Ubuntu = entorno principal de codigo** (terminal nativo, Git, Node/
  Python tal cual documentan las herramientas, OpenCode/Hermes/DeepAI sin
  friccion de rutas ni permisos, Docker nativo sin capa de virtualizacion,
  KVM para el emulador Android en vez de WHPX, menor RAM en reposo).
- **Windows = solo Photoshop/CapCut y emergencias** (apps sin version
  Linux). El trabajo diario ya es mayoritariamente codigo/agentes/emulador,
  por eso Ubuntu gana como sistema principal.
- **No quedarse en Windows 10**: su soporte termino en octubre de 2025
  (salvo ESU de pago), riesgo de seguridad navegando/logueandose. Win11 no
  es mas rapido que Win10 en este equipo, pero si hay soporte.
- Compatibilidad Win11: el i5-8365U (8a gen.) esta en la lista de CPU
  soportadas; el TPM no aparece visible (probablemente Intel PTT
  desactivado en BIOS): verificar con PC Health Check y, si hace falta,
  activar PTT/TPM en BIOS antes de actualizar.
- **Orden seguro**: 1) instalar Ubuntu en dual boot sin tocar `C:`;
  2) probar una semana de desarrollo; 3) recien entonces actualizar el
  Windows a Win11 in-place (liberar `C:` a >40 GB libres antes; tener a
  mano la clave BitLocker, el arranque puede volver a Windows Boot Manager
  y se re-eligiendo Ubuntu con F12/efibootmgr). Si algo falla en el upgrade,
  Ubuntu queda intacto y puede rescatar archivos de `C:` (NTFS).
- Alternativa descartada pero valida si se odia reiniciar/sincronizar:
  **Win11 + WSL2** (codigo en Ubuntu-WSL, Photoshop/CapCut en el mismo
  arranque). Se descarta como plan principal porque el emulador Android en
  WSL2 bajo WHPX rinde peor y suma una capa Windows siempre encima con
  16 GB de RAM ya tensionados por Chrome + emulador.

## 13. Endurecimiento de Restaurar-En-Ubuntu.sh + incidente 13-dic-2026

El script de restauracion quedo endurecido (probado solo en `--dry-run`):

- `--dry-run`/`-n` no escribe nada (verificado: sin backups ni archivos
  en un HOME falso); opcion desconocida sale con codigo 2.
- Las carpetas se **fusionan** (`origen/. -> destino/`), nunca se anidan.
- Antes de sobrescribir un destino existente, copia fechada en
  `~/.local/state/restaurar-ubuntu/<AAAAmmdd-HHMMSS>/`.
- Guarda `opencode.db`: si existe `opencode.db-wal`, se omite la copia del
  `.db` (pisarlo con OpenCode abierto deja el wal huerfano/incompatible).
- Guarda proyectos: si `~/proyectos` ya tiene contenido, no fusiona encima.
- `extensions.txt`: se limpian BOM UTF-8 y CR (PowerShell/PS5.1 generaba
  ambos y **todas** las instalaciones fallaban). El `.ps1` productor ahora
  escribe sin BOM via `[IO.File]::WriteAllLines`.
- Copias desplegadas y verificadas por hash en D:
  (`/mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh` y su gemela en
  `Migracion/`); `extensions.txt` de D: reescrito sin BOM/CR (52 entradas).

### Incidente (error operativo, ya contenido)

El 12-dic ~23:56 se ejecuto por error la copia **vieja** de D: del script
(que ignora `--dry-run`) sobre el Ubuntu ya restaurado, hasta que el pipe
con `head` lo corto en el bucle de extensiones. Danio y estado:

- `opencode.db` sobrescrita con la copia Windows (tabla `session` hasta
  17-oct). Rescate dic-13: replay del wal de `repair-backups/` (910
  frames) + `sqlite3 .recover` extrajo 95.430 filas; `tema-win11` y
  subagentes dic **si estan** en `session_v2` viva. La sesion
  `migracion` (`ses_d9c5a53a3ffet11yxiQ596W36f`) no tiene filas de
  mensaje recuperables (solo indices/log): contenido perdido, sus
  productos en disco intactos. Detalle en `Migracion/rescate-accidente-2026-12-13/`.
  Los productos de trabajo dic (archivos) estan intactos y esta sesion
  continuo tras reinicio del servidor.
- `settings.json` de VS Code sobrescrito: **restaurado** desde Local
  History (version Ubuntu dic-11).
- Hermes, `auth.json`, `account.json`, `mcp-auth.json`,
  `chatLanguageModels.json`: verificados identicos a D: (sin perdida).
- Carpetas anidadas creadas por el `cp -a` viejo (p. ej. `storage/storage`):
  borradas; los originales no se tocaron.
- No tocados: `~/proyectos` (git limpio), Git, OBS, Antigravity, Chrome;
  ninguna extension llego a instalarse (buclar roto por BOM/CR).

Leccion: **no re-ejecutar el restore sobre un sistema ya restaurado** y
verificar ruta+contenido del script antes de ejecutarlo. El script nuevo
en D: ya es la version segura; la vieja quedo guardada en
`Migracion/rescate-accidente-2026-12-13/` solo como registro.
