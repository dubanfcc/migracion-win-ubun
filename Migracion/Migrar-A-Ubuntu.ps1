<#
.SYNOPSIS
  Copia a D:\Migracion-Ubuntu todo lo necesario para migrar de Windows 10
  a Ubuntu 26.04 (dual boot), segun PLAN.md seccion 10 y 11.

.DESCRIPTION
  - Navegadores: archivos clave del perfil de Chrome (marcadores,
    preferencias, sesiones) y referencia de Yandex (solo marcadores;
    Yandex no existe en Linux).
  - VS Code: settings.json, keybindings, snippets, perfiles y lista de
    extensiones. Con -IncludeChatState tambien globalStorage/workspaceStorage.
  - OpenCode: ~/.config/opencode y ~/.local/share/opencode (opencode.db
    con las sesiones). Cerrar OpenCode antes de ejecutar.
  - Hermes: ~/.hermes/config.yaml y .env (secreto).
  - DeepAI Code: settings/keybindings. Con -IncludeChatState tambien el
    historial (statev2.sqlite).
  - Proyectos de F:\escritorio SIN carpetas regenerables (node_modules,
    .venv, build, dist, caches...): se recrean ya en Ubuntu (ext4).
  - OmniRoute: ~/.omniroute (proveedores, keys y combos; paquete npm
    global omniroute@3.8.50, puerto 20128). Copiar con el servicio apagado.
  - Antigravity: ~/.gemini/{antigravity,antigravity-ide,skills,config}
    + Roaming\Antigravity seleccionado (Preferences/Local Storage).
    Se excluye antigravity-browser-profile (Chromium Windows/DPAPI).
  - Git: ~/.gitconfig + gitignore global (~/.config/git/ignore).
  - OBS Studio: solo obs-studio\basic (perfiles/escenas) + global.ini/
    user.ini. plugin_config (binarios Windows) NO se migra.

.PARAMETER Destino
  Carpeta destino. Por defecto D:\Migracion-Ubuntu.

.PARAMETER DryRun
  Simula la copia (robocopy /L y Copy-Item -WhatIf). No escribe nada.

.PARAMETER ExcludeSecrets
  No copia .env ni auth.json / mcp-auth.json (credenciales).

.PARAMETER IncludeChatState
  Incluye estados de chat grandes y ligados a rutas de Windows
  (VS Code globalStorage/workspaceStorage, historial de DeepAI).

.PARAMETER SkipProjects
  Omite la copia de proyectos desde F:\escritorio.

.PARAMETER SkipOmniRoute
  Omite la copia de ~/.omniroute (datos de OmniRoute).

.PARAMETER SkipAntigravity
  Omite la copia de datos de Antigravity (.gemini + Roaming).

.PARAMETER SkipGit
  Omite la copia de la config global de Git.

.PARAMETER SkipObs
  Omite la copia de perfiles/escenas de OBS Studio.

.PARAMETER Force
  Copia aunque las aplicaciones esten abiertas (no recomendado:
  bases de datos SQLite y perfiles pueden quedar inconsistentes).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Migrar-A-Ubuntu.ps1 -DryRun
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Migrar-A-Ubuntu.ps1
#>
[CmdletBinding()]
param(
    [string]$Destino = 'D:\Migracion-Ubuntu',
    [switch]$DryRun,
    [switch]$ExcludeSecrets,
    [switch]$IncludeChatState,
    [switch]$SkipProjects,
    [switch]$SkipOmniRoute,
    [switch]$SkipAntigravity,
    [switch]$SkipGit,
    [switch]$SkipObs,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Copy-Tree {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target,
        [string[]]$ExcludeDirs  = @(),
        [string[]]$ExcludeFiles = @()
    )
    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Warning "No existe, se omite: $Source"
        return
    }
    $args = @($Source, $Target, '/E', '/COPY:DAT', '/R:1', '/W:1', '/NP', '/NFL', '/NDL')
    if ($ExcludeDirs.Count)  { $args += '/XD'; $args += $ExcludeDirs }
    if ($ExcludeFiles.Count) { $args += '/XF'; $args += $ExcludeFiles }
    if ($DryRun) { $args += '/L' }
    Write-Host "  robocopy $Source -> $Target"
    & robocopy @args | Out-Null
    if ($LASTEXITCODE -gt 7) {
        throw "robocopy fallo (codigo $LASTEXITCODE) en $Source"
    }
}

function Copy-One {
    param(
        [Parameter(Mandatory)][string]$Source,
        [Parameter(Mandatory)][string]$Target,
        [switch]$Secret
    )
    if ($Secret -and $ExcludeSecrets) {
        Write-Host "  (omitido por -ExcludeSecrets) $Source"
        return
    }
    if (-not (Test-Path -LiteralPath $Source)) {
        Write-Warning "No existe, se omite: $Source"
        return
    }
    $dir = Split-Path -Parent $Target
    if (-not $DryRun) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    Write-Host "  $Source -> $Target"
    Copy-Item -LiteralPath $Source -Destination $Target -Force -WhatIf:$DryRun
}

# --- Guardia: aplicaciones abiertas pueden bloquear/perder datos ----------
$apps = @('chrome', 'yandex', 'Code', 'opencode', 'Hermes', 'deepai-code-desktop')
$running = @()
foreach ($a in $apps) {
    if (Get-Process -Name $a -ErrorAction SilentlyContinue) { $running += $a }
}
if ($running.Count -gt 0) {
    Write-Warning ("Apps abiertas: " + ($running -join ', ') +
        ". Lo ideal: cerrarlas antes de copiar (perfiles y SQLite).")
    if (-not $DryRun -and -not $Force) {
        throw "Cierra esas apps o ejecuta con -Force si aun asi quieres copiar."
    }
}

$homeDir    = $env:USERPROFILE
$localApp   = $env:LOCALAPPDATA
$roamingApp = $env:APPDATA
$excludeSecretFiles = @()
if ($ExcludeSecrets) { $excludeSecretFiles = @('auth.json', 'mcp-auth.json') }

Write-Host "Destino: $Destino  (DryRun=$DryRun, ExcludeSecrets=$ExcludeSecrets, IncludeChatState=$IncludeChatState)"

# --- 1. Navegadores ----------------------------------------------------------
Write-Host "`n[1/10] Navegadores"
$chromeDefault = Join-Path $localApp 'Google\Chrome\User Data\Default'
$chromeOut = Join-Path $Destino '01-Navegadores\Chrome-Default'
foreach ($f in @('Bookmarks', 'Bookmarks.bak', 'Preferences', 'Secure Preferences', 'Shortcuts')) {
    Copy-One (Join-Path $chromeDefault $f) (Join-Path $chromeOut $f)
}
Copy-Tree (Join-Path $chromeDefault 'Sessions') (Join-Path $chromeOut 'Sessions') -ExcludeFiles @('*.log')

$yandexDefault = Join-Path $localApp 'Yandex\YandexBrowser\User Data\Default'
$yandexOut = Join-Path $Destino '01-Navegadores\Yandex-Default-SOLO-REFERENCIA'
foreach ($f in @('Bookmarks', 'Preferences', 'Shortcuts')) {
    Copy-One (Join-Path $yandexDefault $f) (Join-Path $yandexOut $f)
}
Copy-Tree (Join-Path $yandexDefault 'Sessions') (Join-Path $yandexOut 'Sessions') -ExcludeFiles @('*.log')
Write-Host "  NOTA: Yandex no existe en Linux. De ahi solo se importa Bookmarks (HTML) en Chrome/Firefox."

# --- 2. VS Code ---------------------------------------------------------------
Write-Host "`n[2/10] VS Code"
$codeUser = Join-Path $roamingApp 'Code\User'
$codeOut  = Join-Path $Destino '02-VSCode\User'
foreach ($f in @('settings.json', 'keybindings.json', 'chatLanguageModels.json')) {
    Copy-One (Join-Path $codeUser $f) (Join-Path $codeOut $f)
}
Copy-Tree (Join-Path $codeUser 'snippets') (Join-Path $codeOut 'snippets')
Copy-Tree (Join-Path $codeUser 'profiles') (Join-Path $codeOut 'profiles')
if ($IncludeChatState) {
    Copy-Tree (Join-Path $codeUser 'globalStorage')    (Join-Path $codeOut 'globalStorage')
    Copy-Tree (Join-Path $codeUser 'workspaceStorage') (Join-Path $codeOut 'workspaceStorage')
}
$codeCmd = Get-Command code -ErrorAction SilentlyContinue
$extOut = Join-Path $Destino '02-VSCode\extensions.txt'
if ($codeCmd) {
    Write-Host "  Guardando lista de extensiones..."
    if (-not $DryRun) {
        New-Item -ItemType Directory -Force -Path (Split-Path $extOut) | Out-Null
        # Sin BOM ni CRLF: utf8 de PS 5.1 mete BOM (y CRLF) y rompe el lector bash de Restaurar
        $extList = @(& code --list-extensions)
        [IO.File]::WriteAllLines($extOut, [string[]]$extList, (New-Object Text.UTF8Encoding $false))
    }
} else {
    Write-Warning "CLI 'code' no esta en PATH: no se genero extensions.txt"
}

# --- 3. OpenCode ---------------------------------------------------------------
Write-Host "`n[3/10] OpenCode"
$ocConfigSrc = Join-Path $homeDir '.config\opencode'
$ocConfigOut = Join-Path $Destino '03-OpenCode\config-opencode'
Copy-Tree $ocConfigSrc $ocConfigOut -ExcludeDirs @('node_modules') -ExcludeFiles (@('*.bak*', '*.tmp') + $excludeSecretFiles)

$ocDataSrc = Join-Path $homeDir '.local\share\opencode'
$ocDataOut = Join-Path $Destino '03-OpenCode\share-opencode'
foreach ($f in @('account.json', 'auth.json', 'mcp-auth.json')) {
    Copy-One (Join-Path $ocDataSrc $f) (Join-Path $ocDataOut $f) -Secret:($f -in @('auth.json', 'mcp-auth.json'))
}
Copy-One (Join-Path $ocDataSrc 'opencode.db') (Join-Path $ocDataOut 'opencode.db')
Copy-Tree (Join-Path $ocDataSrc 'storage')  (Join-Path $ocDataOut 'storage')
Copy-Tree (Join-Path $ocDataSrc 'snapshot') (Join-Path $ocDataOut 'snapshot')
Write-Host "  NOTA: se excluyen log\, tool-output\ y repos\ (clones temporales de Windows). Cerrar OpenCode antes."

# --- 4. Hermes Agent -------------------------------------------------------------
Write-Host "`n[4/10] Hermes Agent"
$hermesOut = Join-Path $Destino '04-Hermes\.hermes'
Copy-One (Join-Path $homeDir '.hermes\config.yaml') (Join-Path $hermesOut 'config.yaml')
Copy-One (Join-Path $homeDir '.hermes\.env')        (Join-Path $hermesOut '.env') -Secret
Write-Host "  NOTA: no se copia %LOCALAPPDATA%\hermes (mezcla .exe y datos). En Ubuntu se reinstala y se restaura la config."

# --- 5. DeepAI Code ---------------------------------------------------------------
Write-Host "`n[5/10] DeepAI Code"
$deepUserSrc = Join-Path $homeDir '.deepai-code\userdata'
$deepOut     = Join-Path $Destino '05-DeepAI-Code\userdata'
foreach ($f in @('settings.json', 'desktop-settings.json', 'client-settings.json', 'keybindings.json')) {
    Copy-One (Join-Path $deepUserSrc $f) (Join-Path $deepOut $f)
}
if ($IncludeChatState) {
    foreach ($f in @('statev2.sqlite', 'execution-owner.sqlite')) {
        Copy-One (Join-Path $deepUserSrc $f) (Join-Path $deepOut $f)
    }
    Copy-Tree (Join-Path $deepUserSrc 'deepai-history') (Join-Path $deepOut 'deepai-history')
    Write-Host "  NOTA: el historial referencia rutas de Windows; su reanudacion en Ubuntu no esta garantizada."
}

# --- 6. Proyectos (fuente limpia, modelo hibrido PLAN.md seccion 11) -------------
Write-Host "`n[6/10] Proyectos desde F:\escritorio (sin lo regenerable)"
if ($SkipProjects) {
    Write-Host "  (omitido por -SkipProjects)"
} else {
    $regenDirs = @('node_modules', '.venv', 'venv', '__pycache__', '.next', '.nuxt',
                   '.svelte-kit', '.turbo', '.cache', 'build', 'dist', 'target',
                   '.gradle', 'coverage', '.pytest_cache', '.mypy_cache')
    $regenFiles = @('Thumbs.db', 'desktop.ini', '*.pyc', '.DS_Store')
    Copy-Tree 'F:\escritorio' (Join-Path $Destino '06-Proyectos-Fuente\escritorio') `
        -ExcludeDirs $regenDirs -ExcludeFiles $regenFiles
    Write-Host "  Se conserva .git en cada proyecto (puente de sincronizacion entre SOs)."
}

# --- 7. OmniRoute (datos ~/.omniroute; binario: npm i -g omniroute@3.8.50) --------
Write-Host "`n[7/10] OmniRoute (~/.omniroute: proveedores, keys y combos)"
if ($SkipOmniRoute -or $ExcludeSecrets) {
    Write-Host "  (omitido por -SkipOmniRoute/-ExcludeSecrets: son datos con secretos)"
} else {
    Write-Host "  NOTA: hazlo con OmniRoute apagado (puerto 20128 sin escuchar) para que la BD quede consistente."
    Copy-Tree (Join-Path $homeDir '.omniroute') (Join-Path $Destino '07-OmniRoute\.omniroute')
    Write-Host "  En Ubuntu: npm i -g omniroute@3.8.50 y restaurar ~/.omniroute (ver Restaurar-En-Ubuntu.sh)."
}

# --- 8. Antigravity (datos ~/.gemini + Roaming seleccionado) -----------------------
Write-Host "`n[8/10] Antigravity (~/.gemini + Roaming\\Antigravity)"
if ($SkipAntigravity -or $ExcludeSecrets) {
    Write-Host "  (omitido por -SkipAntigravity/-ExcludeSecrets: puede contener tokens)"
} else {
    $antiGemOut = Join-Path $Destino '08-Antigravity\gemini'
    foreach ($f in @('antigravity','antigravity-ide','skills','config')) {
        Copy-Tree (Join-Path $homeDir ".gemini\$f") (Join-Path $antiGemOut $f) `
            -ExcludeDirs @('cache','crashes','node_modules')
    }
    $antiRoamSrc = Join-Path $roamingApp 'Antigravity'
    $antiRoamOut = Join-Path $Destino '08-Antigravity\roaming'
    foreach ($f in @('Preferences','window_state.json','app_storage.json')) {
        Copy-One (Join-Path $antiRoamSrc $f) (Join-Path $antiRoamOut $f)
    }
    Copy-Tree (Join-Path $antiRoamSrc 'Local Storage') (Join-Path $antiRoamOut 'Local Storage')
    Write-Host "  NOTA: antigravity-browser-profile NO se copia (perfil Chromium Windows, se recrea)."
    Write-Host "  En Ubuntu: re-login de Google y revisar rutas Windows en mcp_config.json/state."
}

# --- 9. Git (config global) -------------------------------------------------------
Write-Host "`n[9/10] Git (~/.gitconfig + ~/.config/git/ignore)"
if ($SkipGit) {
    Write-Host "  (omitido por -SkipGit)"
} else {
    Copy-One (Join-Path $homeDir '.gitconfig') (Join-Path $Destino '09-Git\.gitconfig')
    Copy-One (Join-Path $homeDir '.config\git\ignore') (Join-Path $Destino '09-Git\git\ignore')
    Write-Host "  NOTA: incluye Git LFS (filter.lfs.*) y credential.https://api.github.com (vault Windows NO migrable)."
}

# --- 10. OBS Studio (solo basic: perfiles/escenas) --------------------------------
Write-Host "`n[10/10] OBS Studio (basic + ini; plugin_config Windows NO se migra)"
if ($SkipObs) {
    Write-Host "  (omitido por -SkipObs)"
} else {
    $obsSrc = Join-Path $roamingApp 'obs-studio'
    Copy-Tree (Join-Path $obsSrc 'basic') (Join-Path $Destino '10-OBS-Studio\basic')
    foreach ($f in @('global.ini','user.ini')) {
        Copy-One (Join-Path $obsSrc $f) (Join-Path $Destino "10-OBS-Studio\$f")
    }
    Write-Host "  NOTA: plugin_config (~1 GB de binarios Windows) excluido a proposito."
    Write-Host "  En Ubuntu: reinstala plugins Linux si los usabas y ajusta rutas D:\ -> /mnt/Datos."
}

# --- Script de restauracion para Ubuntu -------------------------------------------
$restoreSrc = Join-Path $PSScriptRoot 'Restaurar-En-Ubuntu.sh'
if (Test-Path -LiteralPath $restoreSrc) {
    Copy-One $restoreSrc (Join-Path $Destino 'Restaurar-En-Ubuntu.sh')
}

# --- Instrucciones en el destino ---------------------------------------------------
if (-not $DryRun) {
    $readme = @'
MIGRACION WINDOWS -> UBUNTU (dual boot)
========================================
1. En Ubuntu, monta el disco D: (NTFS) en /mnt/Datos (ver PLAN.md seccion 6).
2. Ejecuta:  bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh
   (o copia a mano segun las rutas de cada carpeta; el script imprime el mapa).
3. Chrome: mejor Chrome Sync con tu cuenta Google. Lo copiado aqui
   (Bookmarks/Preferences/Sessions) es respaldo; contraseñas/cookies de
   Windows NO se descifran en Linux (DPAPI): inicia sesion de nuevo.
4. Yandex: no existe en Linux. Importa solo Bookmarks como HTML.
5. VS Code: Settings Sync + instala las extensiones de extensions.txt.
6. Proyectos: quedan en ~/proyectos tras restaurar. En Ubuntu, dentro de
   cada uno: npm/pnpm install, crear .venv nuevo, ./gradlew, etc.
   NO copies node_modules/.venv desde Windows (no fueron copiados).
7. OmniRoute: en Ubuntu instala el binario (npm i -g omniroute@3.8.50) y
   restaura 07-OmniRoute/.omniroute en ~/.omniroute; arranca en el puerto
   20128 y OpenCode/Hermes siguen apuntando a http://localhost:20128/v1.
8. Antigravity: instala la app de Linux, restaura 08-Antigravity/gemini en
   ~/.gemini y 08-Antigravity/roaming en ~/.config/Antigravity. El perfil
   de navegador no se migro (se recrea); re-logueate en Google en Linux y
   revisa rutas de Windows en mcp_config.json / antigravity_state.pbtxt.
9. Git: .gitconfig restaurado en ~; instala Git LFS en Ubuntu (los filtros
   filter.lfs.* ya vienen). Las credenciales HTTPS de GitHub NO migran
   (vault de Windows): gh auth login o re-login una vez por remoto.
   Sin firma GPG/SSH configurada segun la migracion.
10. OBS Studio: basic restaurado en ~/.config/obs-studio/. plugin_config
   NO se migro (binarios Windows): reinstala plugins en Linux si los
   usabas. Ajusta rutas D:\ -> /mnt/Datos, dispositivos de captura y la
   ruta de grabacion (/mnt/Datos/grabaciones-obs).
11. Esta carpeta contiene secretos (.env, auth.json, .env de proyectos).
   Es tu disco local: no la subas a la nube ni a git tal cual.
'@
    New-Item -ItemType Directory -Force -Path $Destino | Out-Null
    $readme | Out-File -Encoding utf8 (Join-Path $Destino 'LEEME-Migracion.txt')
}

Write-Host "`nListo. Destino: $Destino"
if (-not $ExcludeSecrets) {
    Write-Warning "La carpeta contiene SECRETOS (auth.json, .env). Tratarla como privada."
}
if ($DryRun) { Write-Host "(DryRun: no se escribio nada)" }
