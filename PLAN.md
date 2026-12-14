# Plan: Ubuntu 26.04 LTS en Dual Boot con Windows 10

> Checklist operativa (hecho/pendiente): [`tasks.md`](tasks.md).
> Guía para agentes: [`AGENTS.md`](AGENTS.md).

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

- `C:\` (~292 GB): Windows 10 y programas. **251 GB usados / 42 GB libres**
  (medido 2026-12-14). **No tocar.**
- `F:\` (~64 GB, NTFS): carpetas de usuario y proyectos. **52 GB usados /
  13 GB libres** (medido 2026-12-14, tras encoger 120 GB para Ubuntu). Contenido:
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
| Swapfile (4 GB, con zram 6 GB) | 4 GB |
| Chrome: perfil, caché, extensiones | ~6 GB |
| VS Code + extensiones | ~4 GB |
| DeepAI / OpenCode / Hermes / Node / Python | ~6 GB |
| Android Studio + SDK + imágenes de sistema | ~8 GB |
| AVDs de Android (máx. 2) | ~18 GB |
| Caché Gradle + compilaciones | ~7 GB |
| OBS + alternativas creativas + códecs | ~8 GB |
| Proyectos de código activos (sin copiar `node_modules`) | ~15 GB |
| Cachés, logs, `/var`, temporales | ~8 GB |
| **Total esperado** | **~104 GB** |

70 GB quedaría corto en pocos meses. 120 GB deja margen razonable.

> Cerrado 14-dic: no se usarán Docker ni modelos de IA locales; el objetivo
> se mantiene en 120 GB.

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

### Montaje fijo de F: (M.2 «Prog-Proy-Cod-Escr») en /mnt/Escritorio-F

Partición `/dev/nvme0n1p5` (63,9 GB, NTFS, etiqueta «M.2 Prog-Proy-Cod-Escr»,
UUID `A27B6D6F638F`). En Windows es `F:\escritorio\...` (proyectos clase A,
§11). Montaje fijo (antes solo automontaba en `/run/media/hxc/...`, ruta
variable):

```
UUID=A27B6D6F638F  /mnt/Escritorio-F  ntfs3  defaults,noatime,nofail,uid=1000,gid=1000  0  0
```

Mismas condiciones que D: (Fast Startup desactivado, no hibernar Windows y
escribir luego desde Linux). **No montar la misma partición RW en dos
puntos a la vez** (`/run/media/...` y `/mnt/Escritorio-F`): desmontar el
automontaje antes de montar por `fstab`.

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
- Sin partición swap separada: swapfile dentro de Ubuntu (planeado 8 GB;
  instalado 4 GB + zram 6 GB, ver §8).
- Doble verificación del disco destino antes de confirmar.

## 8. Post-instalación en Ubuntu

- KVM: `qemu-kvm`, `libvirt-daemon-system`; usuario en grupos `kvm` e
  `input`; regla udev para `/dev/kvm`; AVDs x86_64 con aceleración.
  **Hecho (14-dic)**: usuario en `kvm,input`, `/dev/kvm` accesible (ACL) y
  AVD `rmind_api35` creado y probado (web + nativa). Detalle en
  `Migracion/PLAN-RMIND-UBUNTU-EMULADOR.md`.
- zram: **Hecho (14-dic)**: `/dev/zram0` 6 GB zstd, prioridad 100,
  `vm.swappiness=180`, `vm.page-cluster=0`. Swapfile `/swap.img` 4 GB queda
  como desbordamiento frío (2,6 GB usados).
- OBS: perfiles con `FilePath`/`RecFilePath` en `/mnt/Datos/grabaciones-obs`
  y plugins instalados. **Hecho (14-dic)**.
- Chrome: activar "Ahorro de memoria" (50 pestañas en 16 GB de RAM).
- Limpieza periódica: kernels viejos, `journalctl --vacuum`, cachés.
- BitLocker nunca estuvo activo (§5.2): no hay nada que re-cifrar en `F:\`.

## 9. Decisiones pendientes

1. Clasificar las carpetas restantes de `F:\escritorio` en activas vs.
   archivo (`revelaciones-mentales` 22,1 GB, `TRABAJO-REMOTO`, `motico`,
   `OBS-stream-twitch`) solo para decidir qué código se copia a Ubuntu;
   ya no es requisito de espacio (F: tiene 133 GB libres).
2. Docker y modelos de IA locales: **cerrado el 14-dic**: no se instala
   Docker y no se usan modelos locales; el objetivo de disco sigue en 120 GB.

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
  - **Estado (14-dic)**: Chrome Sync resolvió marcadores y contraseñas en
    Ubuntu; el perfil local quedó con Sync y ya no depende de la copia
    manual del perfil.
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

> **Retirado (dic-2026)**: Hermes se desinstaló de Windows y ya no se usa ni
> se reinstala. `~/.hermes` queda solo como directorio histórico.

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

### Registro de rutas por proyecto — CONFIRMADO 13-dic-2026

> Clases A/B confirmadas por el usuario. Son la referencia para reconciliar
> y deduplicar; cualquier cambio de clase se anota aquí con fecha.

Cada proyecto tiene **una sola copia canónica**; la duplicidad se elimina
tras verificarla (git limpio y ningún fichero único en el lado a borrar).

- **Clase A — canónica en la ruta Windows (NTFS):** documentos, Excel y
  proyectos que dependen de herramientas Windows. Existen solo en NTFS y
  se trabajan desde ambos SO sobre la misma carpeta (montaje fijo en
  Linux en `/mnt/Escritorio-F/escritorio`, UUID `A27B6D6F638F`, §6).
  **Sin copia en ext4.**
- **Clase B — canónica en ext4 (`~/proyectos/...`):** desarrollo activo
  (Node, Python, builds). La copia en NTFS es un **clon git** sincronizado
  por commits contra un repo *bare* puente en `D:\Repositorios\<nombre>.git`
  (visible en Linux como `/mnt/Datos/Repositorios/`, aún por crear). Ritual
  al cambiar de SO: commit + push al *bare* antes de apagar; pull al
  arrancar el otro SO antes de tocar el proyecto. Finales de línea:
  `.gitattributes` con `eol=lf` en el repo (evita diffs fantasma CRLF/LF).

**Criterio aplicado:** A = documental o depende de programas Windows
(Office/Excel, OBS, NIM/NVIDIA, cursos, material inactivo) y no necesita
build en Linux; B = desarrollo activo que se compila/ejecuta en Ubuntu.
A/B no indica si hay git: `proyecto-contabilidad` y `TRABAJO-REMOTO` son
A y conservan sus repositorios; simplemente no se clonan a ext4.

#### Clase A — copia única en NTFS (se trabaja desde ambos SO)

Ruta Linux = `/mnt/Escritorio-F/escritorio/<misma ruta que en F:>`.

| Proyecto | Ruta canónica (Windows) | Nota |
|---|---|---|
| `proyecto-contabilidad` | `F:\escritorio\TRABAJO-REMOTO\proyecto-contabilidad` | **Decisión del usuario**: se usa Excel; ambos SO sobre la misma carpeta. Conserva repo git (`app-contador-drpn`, rama `dev-app`). |
| `TRABAJO-REMOTO` (repo paraguas) | `F:\escritorio\TRABAJO-REMOTO` | Solo documentos: `AGENTS.md`, `career-strategy-steps`, `docs`, `cursos-terminados`, `imagenes-linkedin`, `lanzadores`. Repo sin remoto; no se usa para sincronizar. |
| `TRABAJO-REMOTO\NIM-Models-Speed_Test` | `F:\escritorio\TRABAJO-REMOTO\NIM-Models-Speed_Test` | Benchmark puntual; su `.venv` es de Windows (`Scripts\python`). Repo con remoto GitHub. |
| `TRABAJO-REMOTO\cursos-terminados\...\forecasting-ventas` | `F:\escritorio\TRABAJO-REMOTO\cursos-terminados\curo-data.science-4-bussiness\forecasting-ventas` | Proyecto de curso (repo sin remoto). |
| `TRABAJO-REMOTO\archivos...\claudio-n8n-workflow-builder` (`n8n-mcp`, `n8n-skills`) | `F:\escritorio\TRABAJO-REMOTO\archivos-para-inicio-projectos-copiar-pegar\...` | Clones de referencia de GitHub; recuperables con `git clone`. |
| `1-PROYECTOS-VSCODE\archivos-para-inicio-projectos-copiar-pegar`, `colores-pallette` | `F:\escritorio\1-PROYECTOS-VSCODE\...` | Plantillas/paleta; sin build. |
| `CURSO HIJO` | `F:\escritorio\CURSO HIJO` | Material de curso inactivo desde 2025; su `node_modules` solo existe en Windows. |
| `EMPRENDIMIENTOS` | `F:\escritorio\EMPRENDIMIENTOS` | Prácticamente vacío (`MEGAOFERTAS-web` sin contenido). |
| `OBS-stream-twitch` | `F:\escritorio\OBS-stream-twitch` | Assets/plugins de OBS (4,9 GB); no compila. |
| `n8n` | `F:\escritorio\n8n` | Workflows, configs y docker-compose; incluye el clon `self-hosted-ai-starter-kit`. |
| `demanda-mama` | `F:\escritorio\demanda-mama` | Documentos legales (391 MB); solo lectura/edición. |
| `revelaciones-mentales` (todo salvo `rmind-app\Rmind` y `rmind-app\rmind-studio`) | `F:\escritorio\revelaciones-mentales` | Assets: imágenes, PSD, CapCut, vídeos, `libros-mente-subconciente`, y `rmind-app\Headspace`/`copia-seguridad` como archivo. |
| `Fotos-Perfiles`, `capturas`, `videos-ads` | `F:\escritorio\<nombre>` | Assets puros. |
| `PLAN-COURSERA-upwork` | `F:\escritorio\PLAN-COURSERA-upwork` | Archivo de plan (16 KB), no carpeta. |
| Sueltos de `F:\escritorio` (`guion.txt`, `chat-Deposito-Petromil.zip`, `Screenshot_*.png`) | `F:\escritorio\<archivo>` | Ya viven solo en F:. |

#### Clase B — máster en ext4, clon git en NTFS

| Proyecto | Ruta canónica (ext4) | Copia Windows | Sincronización |
|---|---|---|---|
| `ubuntu-windows` (este repo) | `~/proyectos/1-PROYECTOS-VSCODE/ubuntu-windows` | `F:\escritorio\1-PROYECTOS-VSCODE\ubuntu-windows` | Remoto GitHub `dubanfcc/migracion-win-ubun` (push/pull). Ojo: rescates solo-ext4 en `Migracion/rescate-accidente-2026-12-13/` antes de cualquier borrado. |
| `mi-fabrica-de-landings` | `~/proyectos/1-PROYECTOS-VSCODE/mi-fabrica-de-landings` | `F:\escritorio\1-PROYECTOS-VSCODE\mi-fabrica-de-landings` | Remoto GitHub `dubanfcc/thascont`. **El clon de Windows se conserva** (se trabaja también desde allí): no borrar; pull/push al cambiar de SO. |
| `sdd-mi-fabrica-de-landings` | `~/proyectos/1-PROYECTOS-VSCODE/sdd-mi-fabrica-de-landings` | `F:\escritorio\1-PROYECTOS-VSCODE\sdd-mi-fabrica-de-landings` | Remoto GitHub `dubanfcc/sdd-mi-fabrica-de-landings`. **El clon de Windows se conserva**: no borrar; pull/push al cambiar de SO. |
| `motico-app` | `~/proyectos/motico/motico-app` | `F:\escritorio\motico\motico-app` | **El clon de Windows se conserva** (se trabaja también desde Windows). Sin remoto → bare puente `D:\Repositorios\motico-app.git` (aún no creado). |
| `Rmind` | `~/proyectos/revelaciones-mentales/rmind-app/Rmind` | `F:\escritorio\revelaciones-mentales\rmind-app\Rmind` | Remoto GitHub `dubanfcc/rmind`. |
| `rmind-studio` | `~/proyectos/revelaciones-mentales/rmind-app/rmind-studio` | `F:\escritorio\revelaciones-mentales\rmind-app\rmind-studio` | Sin remoto → bare `D:\Repositorios\rmind-studio.git`. |

Condiciones: desactivar el *Fast Startup* de Windows (deja el NTFS
bloqueado para Linux) y montar las particiones NTFS en puntos fijos
(`/mnt/Datos` para D: y `/mnt/Escritorio-F` para F:, UUID `A27B6D6F638F`).

#### Puentes bare y `.gitattributes` (ejecutado 14-dic-2026)

- Creada `/mnt/Datos/Repositorios` (`D:\Repositorios`) con dos bare:
  `motico-app.git` y `rmind-studio.git` (estado de `master` 98d4e03 y
  263e0c4). En cada repo clon se añadió el remoto **`local`** apuntando al bare;
  ritual: `git push local <rama>` al terminar y `git pull local <rama>` al llegar.
  Ojo: `local` no se reescribe por `git push` genérico; usar el nombre explícito.
- `.gitattributes` añadido y commiteado en los 6 repos de clase B:
  `* text=auto` (texto guardado en LF aunque se commitee desde Windows),
  `*.bat/.cmd/.ps1/.sln/.csproj` en `eol=crlf` (herramientas Windows) y
  binarios (`png jpg pdf xlsx xlsm docx zip mp4 psd wav ttf lnk…`) marcados
  `binary`. Recién añadido **no reescribe** lo ya versionado: los ficheros con
  CRLF en el índice pasan a LF cuando se editen y se commiteen.
  Se eligió `text=auto` y no `eol=lf` forzado para no reescribir de golpe
  ~190 ficheros de `Rmind` en el primer `git add`.
- Pushes: `ubuntu-windows` (`cc92a67`) y `Rmind` (`644eaeb`) subidos a GitHub.
  **Pendiente manual:** `mi-fabrica-de-landings` (`4a0b877`) y
  `sdd-mi-fabrica-de-landings` (`d38566a`) no pudieron subirse: su `origin` es
  HTTPS (`github.com/dubanfcc/...`) y no hay `gh`/credencial en terminal.
  Desde Windows (VS Code, ya autenticado) basta `git push` desde cada carpeta.

**Flow distinto a los demás clase B (decisión 14-dic-2026):**
`mi-fabrica-de-landings` y `sdd-mi-fabrica-de-landings` se trabajan
**también directamente desde Windows**, así que su clon NTFS **no es
desechable**: se conserva y se sincroniza con commit + pull/push al
remoto GitHub (`thascont`, `sdd-mi-fabrica-de-landings`) en cada cambio
de SO. Lo que queda canonico en ext4 es el repositorio de referencia; en
la práctica son dos clones vivos y el remoto es el punto de encuentro.

Consecuencias (documentadas, **nada ejecutado todavía**):

- Las copias ext4 de los proyectos A (espejo del 10-dic) quedan como **no
  canónicas**: no se borran hasta reconciliar los divergentes y verificar
  los idénticos (apartado siguiente).
- Las copias NTFS de los proyectos B **no se borran**: son clones de
  trabajo; su `node_modules`/`.venv` es de Windows y se regenera.
- Matiz (14-dic): para `mi-fabrica-de-landings` y `sdd-mi-fabrica-de-landings`
  el clon NTFS no es "desechable/re-clonable": **es una copia de trabajo
  activa desde Windows** y debe sincronizarse con pull/push (remoto GitHub),
  no borrarse. Igual para `motico-app`/`rmind-studio` si se confirma que
  se trabajan desde Windows sin remoto (entonces bare en `D:\Repositorios`).
- Para abrir un proyecto A desde Ubuntu: `/mnt/Escritorio-F/escritorio/...`.
  No crear copias nuevas en `~/proyectos`.

### Estado verificado 2026-12-14

Comprobado en el sistema real (no solo en el plan):

| Pieza | Estado |
|---|---|
| Ubuntu / disco | 26.04 · `/` 118 GB, 44 GB libres |
| Montajes | `/mnt/Datos` (D:) y `/mnt/Escritorio-F` (F:) ntfs3 rw |
| KVM | usuario en grupos `kvm,input`; `/dev/kvm` accesible; AVD `rmind_api35` creado y probado |
| zram / swap | zram 6 GB zstd activo (prio 100) · swapfile 4 GB (2,6 GB usados) · swappiness 180 |
| Java | OpenJDK 17 en `~/opt/jdk-17` |
| Android | SDK mínimo (platform 35/36) · AVD `rmind_api35` · APK debug generado |
| Node / Python / Git | 22.24.0 / 3.14.4 / 2.53.0 |
| VS Code | 1.150.0 · 49 extensiones |
| Docker / IA local | no instalado · sin modelos locales (decisión 14-dic) |
| `~/proyectos` | 19 GB |
| `D:\Migracion-Ubuntu` | carpetas 01–10 + LEEME + scripts, intacta |

El clon de `F:` de este repo sigue existiendo y es prescindible: ext4 va por
delante y ya está empujado a `origin/main`.

### Verificación 13-dic-2026 (solo lectura — no se ha borrado nada)

`F:` montada fija en `/mnt/Escritorio-F` (UUID `A27B6D6F638F`, §6).
Todas las carpetas de proyecto existen en ext4 **y** en
`/mnt/Escritorio-F/escritorio` (en F: además hay `.lnk` y dos JPG, solo
de Windows; en ext4 hay 5 carpetas vacías que no existen en F:
`Automatización de Procesos contables`, `claudio-n8n-workflow-builder`,
`curo-data...` (solo `forecasting-ventas`, también vacía),
`exogena-automatizacion`, `infraestructura-ia-openrouter`). Estado git por
subproyecto (`HEAD` + ficheros sin commit):

- **Idénticos en ambos lados** (mismo `HEAD` y mismo nº de sucios):
  `TRABAJO-REMOTO` (`d4fc0e8`, 23), `rmind-studio` (`482866e`, 17),
  `mi-fabrica-de-landings` (`fb12c83`, 56), `motico-app` (`2ece7a6`, 8),
  `sdd-mi-fabrica-de-landings` (`1ae154e`). Copias espejo sin trabajo
  posterior en ninguno de los dos lados: **0 ficheros exclusivos** y 0
  distintos en `mi-fabrica-de-landings` (2018 f), `sdd-…` (162),
  `motico-app` (281) y `rmind-studio` (228).
- **Divergentes (ya reconciliados por contenido, ver abajo):**
  - `proyecto-contabilidad`: ext4 `fc36d19` es **ancestro** de F:
    `d3d6ce2` (= `origin/dev-app`); F: adelanta 4 commits.
  - `Rmind`: ext4 `6581655` (14-dic, = `origin/master`) adelanta 12
    commits; F: `7cc6e93` (6-dic) es ancestro.
  - `ubuntu-windows`: ext4 `6bbdcee` (= `origin/main`) adelanta 5
    commits; F: `39e4f49` (Initial commit) es ancestro.

Regla: proyecto con `HEAD` distinto entre lados se reconcilia con git
(`log` comparado, commit/push a un bare) **antes** de eliminar la copia
no canónica. Los idénticos se pueden deduplicar en cuanto se confirme
su clase A/B arriba (ya confirmada).

### Reconciliación 14-dic-2026 (solo lectura)

Comparación por **contenido** (hash SHA-1, excluyendo `.git`,
`node_modules`, `.venv`, builds), no solo por `HEAD`. Resultado: en los
tres casos el lado canónico va por delante y el otro lado **no contiene
trabajo único**.

- **`proyecto-contabilidad` (A = F:)** — `fc36d19` es ancestro de
  `d3d6ce2` y `origin/dev-app` = F:. **0 ficheros exclusivos en ext4**.
  F: tiene 38 ficheros que ext4 no tiene, todos generados/fechados el
  11-dic (`app/clientes/.../EXO_20261211_*.xlsx`,
  `app/work/insumo350_*.xlsx`, `formatos-excel/_backup/*.xlsm`, logs).
  Los 7 ficheros distintos son versiones más nuevas en F:
  (`drpn-core/.../retefuente/f350.py`, `test_f350.py`, `ui_350.py`,
  `SOURCES.txt`, `cliente_info.json`). → La copia ext4 no tiene trabajo
  único: eliminable tras autorización.
- **`Rmind` (B = ext4)** — ext4 va 12 commits por delante y ya está
  empujado (`6581655` = `origin/master`). En F: solo hay 3 ficheros
  ausentes en ext4, todos basura o duplicado de mayúsculas:
  `%i` (8 KB, abril), `ruta del archivo` (2 B, dic-2025) y
  `src/utils/TYPES.TS` (variante de `src/utils/types.ts` en NTFS). Los
  7 distintos son `package-lock.json`/`.gitignore`/`compile_commands.json`
  y un `.tsx` con diferencias de fin de línea. → Clon de F:
  prescindible; se re-clona desde GitHub si se necesita en Windows.
- **`ubuntu-windows` (B = ext4)** — ext4 va 5 commits por delante y ya
  está empujado (`6bbdcee` = `origin/main`). F: está en el Initial
  commit con versiones viejas de `Migrar-A-Ubuntu.ps1`,
  `Restaurar-En-Ubuntu.sh` y `PLAN.md`; **0 ficheros exclusivos**. →
  Clon de F: prescindible.

### Comparación por contenido de las copias ext4 clase A (14-dic-2026)

SHA-1 de cada fichero (excluye `.git`, `node_modules`, `.venv`, builds)
de la copia ext4 contra la de `F:`. Resultado: **0 ficheros exclusivos de
ext4** en todas; la copia ext4 no contiene nada que no esté ya en F:.

| Copia ext4 (clase A) | Tamaño ext4 | Ficheros exclusivos ext4 |
|---|---|---|
| `CURSO HIJO` | 1,02 MB | 0 |
| `EMPRENDIMIENTOS` | 7,70 MB | 0 |
| `Fotos-Perfiles` | 4,03 MB | 0 |
| `OBS-stream-twitch` | 4,85 GB | 0 |
| `capturas` | 0,08 MB | 0 |
| `demanda-mama` | 387,6 MB | 0 |
| `n8n` | 399,3 MB | 0 |
| `videos-ads` | 19,6 MB | 0 |
| `TRABAJO-REMOTO` | 7,5 GB | 0 (7 ficheros distintos: todos más nuevos en F:) |
| `1-PROYECTOS-VSCODE/archivos-para-inicio-projectos-copiar-pegar` | 224 MB | 0 |
| `1-PROYECTOS-VSCODE/colores-pallette` | 1,1 MB | 0 |
| `revelaciones-mentales` (sin `Rmind` ni `rmind-studio`) | 3,2 GB | 0 |
| `PLAN-COURSERA-upwork`, `guion.txt`, `chat-Deposito-Petromil.zip`, `Screenshot_*.png` | <16 KB | archivos idénticos |

`motico-app` y `rmind-studio` (clase B) también se compararon: 0
ficheros exclusivos y 0 distintos. Decisión 14-dic: `motico-app` se
trabaja **también desde Windows**, así que su clon NTFS se conserva y se
sincroniza vía bare puente `D:\Repositorios\motico-app.git` (sin remoto).

**Carpetas vacías de `TRABAJO-REMOTO` en ext4** (`Automatización de
Procesos contables`, `claudio-n8n-workflow-builder`,
`curo-data.science-4-bussiness` + `forecasting-ventas`,
`exogena-automatizacion`, `infraestructura-ia-openrouter`): creadas el
11-dic-2026 03:13 (misma hora que la restauración en Ubuntu), **no
existen en F:**, ni en el backup `06-Proyectos-Fuente` de D:, ni en
ningún commit del repo paraguas. Son residuo del script de restauración
que hacía `mkdir -p` + `cp -a` sobre rutas del manifiesto (incluidas las
ignoradas por `.gitignore`, como `exogena-automatizacion/` y
`curo-data.../`), sin nada que copiar. No es que existan en Windows: el
nombre sí venía del inventario de Windows, pero la carpeta ya no estaba.

Conclusión: no hay historias que fusionar ni trabajo que rescatar de los
lados no canónicos. Las copias ext4 de clase A (~17 GB) son eliminables,
previo respaldo y autorización expresa. Las carpetas vacías se pueden
borrar sin respaldo (no contienen nada).

### Dedup ejecutado 14-dic-2026 (copia ext4 → nada; F: intacto)

Autorizado por el usuario. **No se tocó nada en `F:`** (verificado antes y
después: las 25 entradas de `/mnt/Escritorio-F/escritorio` y las 23 de
`revelaciones-mentales` siguen completas).

**Borradas en ext4** (~13 GB liberados; ext4 pasó a 44 GB libres):

- Carpetas completas: `CURSO HIJO`, `EMPRENDIMIENTOS`, `Fotos-Perfiles`,
  `capturas`, `demanda-mama`, `n8n`, `videos-ads`,
  `1-PROYECTOS-VSCODE/archivos-para-inicio-projectos-copiar-pegar`,
  `1-PROYECTOS-VSCODE/colores-pallette`.
- Sueltos: `PLAN-COURSERA-upwork`, `guion.txt`, `chat-Deposito-Petromil.zip`,
  `Screenshot_1796749680.png`.
- `revelaciones-mentales/**`: **todo** salvo `rmind-app/Rmind` y
  `rmind-app/rmind-studio` (assets, PSD, CapCut, `Headspace`,
  `copia-seguridad`, `src`, etc.).
- Vacías de `TRABAJO-REMOTO`: `Automatización de Procesos contables`,
  `claudio-n8n-workflow-builder`, `curo-data.science-4-bussiness`
  (+ `forecasting-ventas`), `exogena-automatizacion`,
  `infraestructura-ia-openrouter`.

**Conservadas en ext4** (decisión del usuario): `OBS-stream-twitch`,
`motico/motico-app`, `TRABAJO-REMOTO` completo, `1-PROYECTOS-VSCODE/**`
(landings, sdd, ubuntu-windows), `rmind-app/Rmind`, `rmind-app/rmind-studio`
y el PDF `revelaciones-mentales/Copia de Prompts…` (movido de
`rmind-app/` a la raíz del proyecto).

**Incidencias:** `~/proyectos` estaba en `dr-xr-xr-x` (sin bit de
escritura para el dueño); el primer `rm` vació los subdirectorios pero no
pudo borrar los directorios de primer nivel. Se restauró con
`chmod u+w ~/proyectos` (nunca estuvo la propiedad ni la ACL alterada,
solo el bit `w` del directorio) y se completó el borrado. `rm` no se usa
en el resto del plan: ojo si algún script vuelve a quitar el bit `w`.

Estado actual de `~/proyectos`: `1-PROYECTOS-VSCODE` (443 MB),
`OBS-stream-twitch` (4,9 GB), `motico` (272 MB),
`revelaciones-mentales` (5,0 GB), `TRABAJO-REMOTO` (8,1 GB) = ~19 GB.

### Sesión de sincronización 14-dic-2026 (cierre del día)

Trabajo ejecutado después del dedup, para que los dos SO no vuelvan a
divergir. Todo verificado en el sistema, no en el plan.

**1. Puentes bare (`D:\Repositorios` = `/mnt/Datos/Repositorios`)**

`motico-app.git` y `rmind-studio.git`: ninguno de los dos repos tenía
remoto, así que se crearon dos bare para poder sincronizarlos entre SO:

| Bare | Rama | Commit |
|---|---|---|
| `motico-app.git` | `master` | `98d4e03` |
| `rmind-studio.git` | `master` | `263e0c4` |

En cada clon (ext4 y F:) existe un remoto **`local`** al bare. Ritual de
doble SO: `git push local <rama>` al terminar y `git pull local <rama>`
al llegar. `git push` a secas **no** toca `local`: hay que nombrarlo.

**2. `.gitattributes` en los 6 repos de clase B**

`motico-app`, `rmind-studio`, `Rmind`, `ubuntu-windows`,
`mi-fabrica-de-landings`, `sdd-mi-fabrica-de-landings`:

```
* text=auto
*.bat *.cmd *.ps1 *.sln *.csproj   text eol=crlf
*.png *.jpg *.pdf *.xlsx *.docx *.zip *.mp4 *.psd *.wav *.ttf *.lnk …  binary
```

`text=auto` (y **no** `eol=lf` forzado): verificado en un repo de prueba
que `text=auto` no reescribe lo ya versionado —los CRLF del índice pasan
a LF cuando el fichero se edita y se commitea—, mientras que `eol=lf`
habría cambiado de golpe ~190 ficheros de `Rmind` en el primer `git add`.
Los `.ps1`/`.bat` se quedan en CRLF (AGENTS.md, regla 5).

**3. Clones de `F:` sincronizados (fast-forward)**

Los tres clones de clase B iban un commit por detrás (les faltaba el de
`.gitattributes`) y `git pull origin` no servía desde Ubuntu porque el
helper `credential provider=github` es de VS Code/Windows. Se sincronizaron
con el remoto `local`:

| Repo | F: antes | F: ahora | ext4 |
|---|---|---|---|
| `sdd-mi-fabrica-de-landings` | `1ae154e` | `d38566a` | `d38566a` |
| `rmind-studio` | `482866e` | `263e0c4` | `263e0c4` |
| `motico-app` | `2ece7a6` | `98d4e03` | `98d4e03` |

En `sdd` el remoto `local` del clon de F: apunta al clon **ext4**
(`file://`), no a GitHub, para no dejar el token escrito en `F:`.

**4. Pushes a GitHub (14-dic-2026)**

| Repo | Commit | Estado |
|---|---|---|
| `dubanfcc/thascont` | `4a0b877` | ✅ |
| `dubanfcc/sdd-mi-fabrica-de-landings` | `d38566a` | ✅ |
| `dubanfcc/rmind` | `644eaeb` | ✅ |
| `dubanfcc/migracion-win-ubun` | `06b7b52` | ✅ |
| `dubanfcc/app-contador-drpn` | `origin/dev-app` | ✅ ya al día |
| `dubanfcc/hermes-contador-skills` | `origin/main` | ✅ ya al día |

**4 bis. Repos creados en GitHub (14-dic-2026)** — ninguno tenía remoto
público; los bare de `D:` fueron el paso previo:

| Repo nuevo | Commit inicial | Bare `D:` (se mantiene) |
|---|---|---|
| `dubanfcc/rmind-studio` | `782893a` | `rmind-studio.git` |
| `dubanfcc/motico-app` | `98d4e03` | `motico-app.git` |

Ambos con remoto `origin` en los clones de ext4 **y** de `F:`; el bare
`local` se queda como copia local rápida (no depende de la red).
Antes de publicar se revisó que el historial no tuviera `ghp_`/`sk-`/`AKIA`
ni `.env` versionados, y que `.git` fuera pequeño (`rmind-studio` 2,5 MB,
`motico-app` 4,3 MB).

**5. Sesiones de OpenCode remapeadas (14-dic-2026)**

`sincronizar-sesiones-opencode.py --apply` sobre `opencode.db`: 452 filas
en el primer pase y 33 en el segundo (`C:/Users/hxc/...` y `C:/tmp`, que
faltaban en `MAPS`). Resultado: **0 rutas Windows** en `session`,
`session_v2`, `project`, `project_directory` y `worktree`, y
`PRAGMA quick_check` = `ok`. Las 19 sesiones de Hermes apuntaban a
`C:/Users/hxc/AppData/Local/...` y quedaron bajo
`~/.local/share/hermes`. Respaldos en `~/.local/share/opencode/backups/`:
`opencode.db-antessync-20261214-030249` (estado previo a todo) y
`-030407` (antes del segundo pase).

**Gestión de los respaldos** (646 MB cada uno, **1,3 GB en total** con
`/` al 63 %). Los escribe el propio script con la API `backup` de sqlite3,
así que cada `--apply` añade uno nuevo y **nada los rota**: hay que
borrarlos a mano.

| Archivo | Qué contiene | Rollback fiel |
|---|---|---|
| `-030249` | BD intacta al llegar de Windows | ✅ deshace todo |
| `-030407` | tras el pase de 452 filas | ❌ no deshace las 33 ni las 19 filas de Hermes |

- **Conservar** `-030249` hasta cerrar la migración; es el único rollback
  completo.
- **Se puede borrar** `-030407`: es intermedio y su rollback es parcial.
- Rollback real (a BD antigua, solo con OpenCode cerrado):
  `cp ~/.local/share/opencode/backups/opencode.db-antessync-20261214-030249
  ~/.local/share/opencode/opencode.db` y luego **borrar
  `opencode.db-wal` y `opencode.db-shm`**: un WAL viejo aplicado sobre la
  BD restaurada la corrompe.
- No hay lazo automático de limpieza; si se añade, que conserve el más
  antiguo y el más reciente.

Verificado en la UI el 2026-12-14: las sesiones «Ubicación del proyecto» e
«informe-financiero» (proyecto-contabilidad) abren y conservan el historial.

Cuatro filas siguen apuntando a proyectos borrados
(`archivos-para-inicio-projectos-copiar-pegar` ×3, worktree
`iridescent-print` ×1). Para que las sesiones de `TRABAJO-REMOTO` abran en
vez de fallar se crearon 7 carpetas **vacías** (sin repo ni commits):
`infraestructura-ia-openrouter`, `exogena-automatizacion`,
`Automatización de Procesos contables`, `claudio-n8n-workflow-builder`,
`curo-data.science-4-bussiness/forecasting-ventas`, `demanda-mama` y
`~/.local/share/hermes/cache/scratch`.

**4 ter. Remotos migrados a SSH.** Todos los `origin` que eran HTTPS
pasaron a `git@github.com:` (`sdd`, `hermes-contador-skills`, `thascont`,
`NIM-Models-Speed_Test`, `app-contador-drpn` y el clon de `F:` de `sdd`).
Motivo: la clave `~/.ssh/id_ed25519_github` ya estaba autorizada y
funcionando (`ssh -T` → *Hi dubanfcc!*), mientras que HTTPS dependía de un
token y de la línea `credential "https://api.github.com" provider = github`
que en Ubuntu no resuelve. **Conclusión: en Ubuntu no hacen falta tokens
para git; solo para la API si algún día se usa `gh`.**

**Autenticación (incidente y aprendizaje).** `ubuntu-laptop-dubanfcc` es
el *nombre de un token*, no un usuario: usarlo como login devuelve
«Incorrect username or password». El usuario real es
`duban.analyst@gmail.com`. En Ubuntu no hay `gh` ni `.git-credentials` y
la única línea de credential es `credential "https://api.github.com"
provider = github`, que sin VS Code no resuelve nada: de ahí el
`fatal: could not read Username for 'https://github.com'`. Durante las
pruebas se generaron 4 tokens huérfanos (`ubuntu-push`, `-2`, `-3`, `-4`)
que **se borraron** desde la web. Pendiente del usuario: **regenerar**
`ubuntu-laptop-dubanfcc`, porque su valor quedó expuesto en el chat, y
opcionalmente `git config --global credential.helper store`.

**5. Proyectos descartados (decisión 14-dic-2026)**

No se trabaja más en `forecasting-ventas`, `Rmind-070426`,
`TRABAJO-REMOTO` (paraguas), `CURSO` y `Headspace`. **No se les crea
bare ni remoto y no se commitearán sus cambios pendientes.** Las copias
existentes se dejan como están (aún no se borran).

**6. `vital-veterinaria`: cambio de CTA confirmado como definitivo**

El formulario GHL pasó de `https://oqpia.dubanfcc.xyz/widget/form/C4LObFZBIiHpCitjCcHE`
a `https://api.leadconnectorhq.com/widget/form/g2fnDwBvdaDMVgAcv5kn`.
Es intencionado y debe quedar en `sdd-mi-fabrica-de-landings`; no es una
prueba local.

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

**Estado 2026-12-14**: TPM 2.0 presente (`/sys/class/tpm/tpm0`) y Secure Boot
habilitado → requisitos duros cumplidos. `C:` tiene 42 GB libres (86 % usado)
y quedan 4,7 GB en `C:\$Windows.~WS` (restos de la descarga del upgrade) más
`$WINDOWS.~BT` vacío; el Liberador de espacio los borra y deja ~46 GB.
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

## 14. Escritorio GNOME: extensiones, sesiones y medidores de recursos (14-dic-2026)

Estado verificado por comandos de solo lectura el 2026-12-14.

### 14.1 Entorno de sesión

- Ubuntu 26.04.1 LTS, kernel `7.0.0-48-generic`, **GNOME Shell 50.1**.
- Sesión **Wayland pura**: `Type=wayland`, `Class=user`, `Active=yes`.
  `/usr/share/wayland-sessions/` solo contiene `ubuntu.desktop`; **no hay
  sesión X11 disponible**.
- `graphical.target` por defecto; arranque 1min 3,9s (firmware 30,3s +
  loader 13,2s + kernel 3,8s + initrd 2,8s + userspace 14,0s).
- 0 servicios fallidos (usuario y sistema).

Consecuencia: en Wayland **no se puede recargar GNOME Shell sin cerrar
sesión** (`Eval` está bloqueado por seguridad y `ReloadExtension` no existe
en Shell 50). Cualquier cambio de código de extensión exige relogin.
Herramientas X11 (conky) son inviables: GNOME **no implementa
`wlr-layer-shell`** y bajo XWayland mutter recoloca las ventanas ancladas.

### 14.2 Extensiones instaladas (13)

| UUID | Nombre | Versión | Origen | Estado |
|---|---|---|---|---|
| `dash-to-panel@jderose9.github.com` | Dash to Panel | 74 | usuario | ACTIVE |
| `arcmenu@arcmenu.com` | ArcMenu | 70.0 | usuario | ACTIVE |
| `vitalsWidget@ctrln3rd.github.com` | vitals widget | 10 | usuario | ACTIVE |
| `caffeine@patapon.info` | Caffeine | 61 | usuario | ACTIVE |
| `copyous@boerdereinar.dev` | Copyous | 2.1.2 | usuario | ACTIVE |
| `user-theme@gnome-shell-extensions.gcampax.github.com` | User Themes | 50.4 | usuario | ACTIVE |
| `ding@rastersoft.com` | Desktop Icons NG | — | sistema | ACTIVE |
| `ubuntu-appindicators@ubuntu.com` | Ubuntu AppIndicators | — | sistema | ACTIVE |
| `tiling-assistant@ubuntu.com` | Ubuntu Tiling Assistant | 54 | sistema | ACTIVE |
| `snapd-prompting@canonical.com` | SNAPD Permission Prompting | — | sistema | ACTIVE |
| `snapd-search-provider@canonical.com` | Snapd Search Provider | — | sistema | ACTIVE |
| `web-search-provider@ubuntu.com` | Web Search Provider | — | sistema | ACTIVE |
| `ubuntu-dock@ubuntu.com` | Ubuntu Dock | 105 | sistema | INITIALIZED (desplazada por Dash to Panel) |

`enabled-extensions` en gsettings ya **no contiene referencias fantasma**
(se limpiaron el 2026-12-14 `clipboard-indicator@tudmotu.com`,
`blur-my-shell@aunetx` y `Vitals@CoreCoding.com`).

### 14.3 Medidores de recursos: qué funciona y qué no

Objetivo del usuario: widget flotante estilo IObit Performance Monitor.

| Opción | Veredicto |
|---|---|
| `gnome-system-monitor` | Instalado. Ventana normal, no flotante. |
| `glances` / `htop` | Instalados. Terminal (glances registra servicio systemd). |
| `resources` (net.nokyan.Resources) | Instalado. Ventana GTK4, **sin modo widget**. |
| **`vitals widget` (extensión)** | **ELEGIDA y funcionando**: medidor sobre el escritorio. |
| `conky` | **Descartado**: imposible en GNOME Wayland (§14.1). Desinstalado y purgado. |

### 14.4 Parche aplicado a `vitals widget` (GPU)

`sensors/gpu.js` buscaba `${baseDir}/gt/gt0/rps_act_freq_mhz`, ruta que **no
existe** en kernels actuales; por eso `_detectGPUs()` no encontraba la GPU,
`_gpuType` quedaba en `"none"` y `getValue()` devolvía 0 sin leer nada.

Rutas reales del kernel (i915, card1 = Intel UHD 620):

| Fichero | Valor |
|---|---|
| `/sys/class/drm/card1/gt_cur_freq_mhz` | 500 |
| `/sys/class/drm/card1/gt_max_freq_mhz` | 1100 |
| `/sys/class/drm/card1/gt_min_freq_mhz` | 300 |

Parche (`gpu.js`, copia original en `gpu.js.bak.20261213235126`):
1. Detección en `/sys/class/drm/cardN/gt_cur_freq_mhz` y
   `gt_act_freq_mhz`, con fallback a la ruta antigua.
2. Nuevo helper `_readIntelUsage()` que convierte frecuencia → % con el
   rango real 300–1100 MHz.

El % por frecuencia resultó **falso en reposo** (14-dic): con la GPU a
300 MHz en mínimo marcaba 0–2 % mientras el busy-time real de render era
~13 % (GNOME compone a frecuencia mínima pero el motor está ocupado esa
fracción del tiempo). Sustituido por medición real sin root vía
`/proc/<pid>/fdinfo`: `drm-engine-<motor>: <ns busy>` por `drm-client-id`
(delta busy / delta wall del motor más ocupado, como `intel_gpu_top`),
con la fórmula de frecuencia como fallback. Verificado con `gjs`
(lecturas reales 13–27 %; coste estable 1–2 ms por lectura tras cachear
los fd drm conocidos — escaneo completo de `/proc` solo al inicio y cada
~5 min). Ojo: disable/enable **no** recarga el módulo JS cacheado por
GJS en el proceso shell; cada cambio de la extensión exige relogin.
Backup en `gpu.js.bak-freq-20261214`.

### 14.5 Tema de iconos y aviso «Missing theme snaps»

- Tema activo: `Papirus-Dark-Yellow` (capa local de 3 MB en
  `~/.local/share/icons/`, `Inherits=Papirus-Dark,breeze-dark,hicolor`;
  252 archivos en `places/` + `symbolic/places`, colores `#f9bd30`/`#e19d00`).
- El aviso lo emite `snapd-desktop-integration`: compara el tema activo con
  los snaps de tema y al no existir un snap llamado `Papirus-Dark-Yellow`
  registra `Missing theme snaps`. **No existe paquete que lo resuelva**: el
  snap `icon-theme-papirus` solo provee `Papirus`, `Papirus-Dark` y
  `Papirus-Light`; el paquete de carpetas amarillas de gnome-look es
  redundante con la capa local (22 MB frente a 3 MB).
- Solución aplicada (2026-12-14): silenciar notificaciones de ese servicio.
  El app-id real es **`snapd-desktop-integration-snapd-desktop-integration`**
  (no el obvio). Comando y reversión:
  ```bash
  gsettings set org.gnome.desktop.notifications.application:/org/gnome/desktop/notifications/application/snapd-desktop-integration-snapd-desktop-integration/ enable false
  # revertir: ... enable true
  ```

### 14.6 Otras configuraciones verificadas

| Elemento | Valor |
|---|---|
| Esquema de color | `prefer-dark`; GTK `Adwaita-dark`; cursor `Adwaita`; acento `blue` |
| Fuente | `Segoe UI Light 11` (+ Montserrat y Microsoft instaladas en `~/.local/share/fonts`) |
| Reloj | `24h`; porcentaje de batería en barra: `false` |
| GTK css propio | `~/.config/gtk-3.0/gtk.css` y `gtk-4.0/gtk.css` → `-gtk-icon-style: regular` |
| Autostart usuario | `web-fondo.desktop` (fondo Artificial Analysis) y `omniroute.desktop` |
| Dock | `ubuntu-dock` DESHABILITADA; posición de `dash-to-dock` = `LEFT` |
| Snaps | 14 (Firefox, snap-store, firmware-updater, gtk-common-themes, icon-theme-papirus, mesa-2404, gnome-46-2404…) |
| `ufw` | **Activo (14-dic)**: `deny incoming`, `allow outgoing`; abiertos 8081, 19000 y 19001/tcp para Expo |

### 14.7 Pendiente derivado de esta sección

- Parche de GPU de `vitals widget` activo (relogin 14-dic) y medición real
  por `fdinfo` aplicada el mismo día (§14.4); ya no queda pendiente.
- `ufw` activo desde el 14-dic: si se abre un servidor nuevo, añadir regla
  (`ufw allow <puerto>`); `omniroute` en 20128 queda solo en localhost.
