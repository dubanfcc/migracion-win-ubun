#!/usr/bin/env bash
# Restaurar en Ubuntu lo copiado por Migrar-A-Ubuntu.ps1 (ver PLAN.md secc. 10-11).
# Uso: monta D: en /mnt/Datos y ejecuta:
#   bash /mnt/Datos/Migracion-Ubuntu/Restaurar-En-Ubuntu.sh [--dry-run]
#
# --dry-run : no escribe nada; imprime las copias, backups e instalaciones
#             que haria (incluye mkdir, npm i -g y code --install-extension).
#
# Seguridad:
#  - Las carpetas se FUSIONAN (origen/. -> destino/), nunca se anidan.
#  - Antes de sobrescribir un destino existente desde copiar(), se guarda una
#    copia fechada en ~/.local/state/restaurar-ubuntu/<AAAAmmdd-HHMMSS>/.
#  - Los destinos gestionados a mano (Chrome, OmniRoute, Antigravity, OBS)
#    conservan su politica de "no pisar" y lo avisan.
set -euo pipefail

DRY_RUN=0
for arg in "$@"; do
    case "$arg" in
        --dry-run|-n) DRY_RUN=1 ;;
        -h|--help) sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Opcion no reconocida: $arg (usa --dry-run)" >&2; exit 2 ;;
    esac
done

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.local/state/restaurar-ubuntu/$(date +%Y%m%d-%H%M%S)"

echo "Origen: $SRC"
[ "$DRY_RUN" = 1 ] && echo "MODO DRY-RUN: no se escribira nada."
echo "Backups previos a sobrescribir: $BACKUP_DIR"
echo "IMPORTANTE: cierra antes Chrome, VS Code, OpenCode, Hermes y OmniRoute si estan abiertos."
echo

run() { # ejecuta, o solo anuncia en dry-run
    if [ "$DRY_RUN" = 1 ]; then
        echo "DRY-RUN $*"
    else
        "$@"
    fi
}

backup_dest() { # respalda una copia fechada del destino si ya existe
    local dest="$1" flat
    [ -e "$dest" ] || return 0
    flat="$(printf '%s' "$dest" | sed 's|^[/.]||; s|/|_|g')"
    if [ "$DRY_RUN" = 1 ]; then
        echo "DRY-RUN backup: $dest -> $BACKUP_DIR/$flat"
    else
        mkdir -p "$BACKUP_DIR"
        cp -a "$dest" "$BACKUP_DIR/$flat"
        echo "BACKUP $dest -> $BACKUP_DIR/$flat"
    fi
}

copiar() { # origen destino (descripcion): carpeta se fusiona, con backup previo
    local origen="$1" dest="$2" desc="$3"
    if [ ! -e "$origen" ]; then
        echo "—   $desc (no venia en la migracion, se omite)"
        return 0
    fi
    backup_dest "$dest"
    if [ -d "$origen" ]; then
        run mkdir -p "$dest"
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN fusionar: $origen/. -> $dest/ ($desc)"
        else
            cp -a "$origen/." "$dest/"
            echo "OK  $desc"
        fi
    else
        run mkdir -p "$(dirname "$dest")"
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN copiar: $origen -> $dest ($desc)"
        else
            cp -a "$origen" "$dest"
            echo "OK  $desc"
        fi
    fi
}

# OpenCode: configuracion + sesiones (opencode.db)
copiar "$SRC/03-OpenCode/config-opencode" "$HOME/.config/opencode" "OpenCode config -> ~/.config/opencode"
run mkdir -p "$HOME/.local/share/opencode"
for f in account.json auth.json mcp-auth.json opencode.db; do
    if [ "$f" = "opencode.db" ] && [ -e "$HOME/.local/share/opencode/opencode.db-wal" ]; then
        # wal presente = OpenCode abierto (o cierre sucio): pisar el .db dejaria el wal huerfano/incompatible
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN AVISO: existe opencode.db-wal; en ejecucion real se omitiria opencode.db (cierra OpenCode primero)"
        else
            echo "AVISO: existe opencode.db-wal (OpenCode abierto o cierre sucio). OMITE opencode.db: cierra OpenCode por completo y ejecuta de nuevo si quieres esa copia."
        fi
        continue
    fi
    copiar "$SRC/03-OpenCode/share-opencode/$f" "$HOME/.local/share/opencode/$f" "OpenCode $f"
done
copiar "$SRC/03-OpenCode/share-opencode/storage"  "$HOME/.local/share/opencode/storage"  "OpenCode storage (sesiones)"
copiar "$SRC/03-OpenCode/share-opencode/snapshot" "$HOME/.local/share/opencode/snapshot" "OpenCode snapshots"

# Hermes Agent: config + .env (secretos)
run mkdir -p "$HOME/.hermes"
copiar "$SRC/04-Hermes/.hermes/config.yaml" "$HOME/.hermes/config.yaml" "Hermes config.yaml"
copiar "$SRC/04-Hermes/.hermes/.env"        "$HOME/.hermes/.env"        "Hermes .env (secreto)"

# VS Code: ajustes/snippets/keybindings/perfiles + extensiones
copiar "$SRC/02-VSCode/User/settings.json"      "$HOME/.config/Code/User/settings.json"      "VS Code settings.json"
copiar "$SRC/02-VSCode/User/keybindings.json"   "$HOME/.config/Code/User/keybindings.json"   "VS Code keybindings.json"
copiar "$SRC/02-VSCode/User/snippets"           "$HOME/.config/Code/User/snippets"           "VS Code snippets"
copiar "$SRC/02-VSCode/User/chatLanguageModels.json" "$HOME/.config/Code/User/chatLanguageModels.json" "VS Code chatLanguageModels.json"
copiar "$SRC/02-VSCode/User/profiles"           "$HOME/.config/Code/User/profiles"           "VS Code perfiles"
copiar "$SRC/02-VSCode/User/globalStorage"      "$HOME/.config/Code/User/globalStorage"      "VS Code globalStorage (si vino con -IncludeChatState)"
copiar "$SRC/02-VSCode/User/workspaceStorage"   "$HOME/.config/Code/User/workspaceStorage"   "VS Code workspaceStorage (si vino; rutas viejas pueden no enganchar)"
if [ -f "$SRC/02-VSCode/extensions.txt" ] && command -v code >/dev/null 2>&1; then
    echo "Instalando extensiones de VS Code..."
    while IFS= read -r ext || [ -n "$ext" ]; do
        ext="${ext%$'\r'}"            # extensions.txt de PowerShell puede traer CRLF
        ext="${ext#$'\ufeff'}"        # ... y BOM UTF-8 en la primera linea
        [ -n "$ext" ] || continue
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN code --install-extension $ext"
        else
            code --install-extension "$ext" || true
        fi
    done < "$SRC/02-VSCode/extensions.txt"
else
    echo "—   Lista de extensiones no instalada (instala 'code' o usa Settings Sync)"
fi

# Chrome: solo respaldo. Mejor: Chrome Sync con cuenta Google.
# Esto copia marcadores/preferencias/sesiones sobre un perfil NUEVO de Chrome.
if [ -d "$HOME/.config/google-chrome" ]; then
    echo "AVISO: ya existe ~/.config/google-chrome. No piso el perfil."
    echo "       Si es un perfil recien creado y prefieres el de Windows, borralo"
    echo "       (cierra Chrome) y vuelve a ejecutar este script."
else
    copiar "$SRC/01-Navegadores/Chrome-Default" "$HOME/.config/google-chrome/Default" "Chrome Default (respaldo; contrasenas/cookies NO transferibles)"
fi
echo "Yandex: no existe en Linux. Importa a mano 01-Navegadores/Yandex-Default-SOLO-REFERENCIA/Bookmarks como HTML."

# DeepAI Code: rutas de userData varian por version; no pisar a ciegas.
echo "DeepAI Code: copia manual si aplica:"
echo "  origen : $SRC/05-DeepAI-Code/userdata/"
echo "  revisa las carpetas de config de tu version en ~/.config/ y copia settings/keybindings."

# Proyectos: fuentes limpias -> ~/proyectos (sin node_modules/.venv/build)
if [ -d "$SRC/06-Proyectos-Fuente/escritorio" ]; then
    if [ -d "$HOME/proyectos" ] && [ -n "$(ls -A "$HOME/proyectos" 2>/dev/null)" ]; then
        # Re-ejecutar sobre un ~/proyectos ya poblado pisaria trabajo hecho en Ubuntu: se omite.
        echo "AVISO: ~/proyectos ya tiene contenido. No fusiono encima. Si partes de instalacion limpia, vacia ~/proyectos y ejecuta de nuevo."
    else
        run mkdir -p "$HOME/proyectos"
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN fusionar: $SRC/06-Proyectos-Fuente/escritorio/. -> $HOME/proyectos/ (Proyectos)"
        else
            cp -a "$SRC/06-Proyectos-Fuente/escritorio/." "$HOME/proyectos/"
            echo "OK  Proyectos -> ~/proyectos"
        fi
        echo "    En cada proyecto recrea dependencias: npm/pnpm install, python3 -m venv .venv, ./gradlew ..."
    fi
else
    echo "—   Proyectos (no venia la carpeta 06-Proyectos-Fuente)"
fi

echo
# OmniRoute: binario npm global (misma version) + datos ~/.omniroute
if [ -d "$SRC/07-OmniRoute/.omniroute" ]; then
    if command -v npm >/dev/null 2>&1; then
        run npm i -g omniroute@3.8.50
    else
        echo "La instalacion de OmniRoute a mano: npm i -g omniroute@3.8.50."
    fi
    if [ -d "$HOME/.omniroute" ]; then
        echo "AVISO: ya existe ~/.omniroute. No lo piso; si es una instalacion vacia,"
        echo "       muevela a respaldo y vuelve a ejecutar este script."
    else
        run cp -a "$SRC/07-OmniRoute/.omniroute" "$HOME/.omniroute"
        echo "OK  OmniRoute datos -> ~/.omniroute (proveedores/keys/combos)"
        echo "    Arrancar: omniroute   (escucha en http://localhost:20128/v1)"
    fi
else
    echo "La instalacion de OmniRoute tampoco estaba en la migracion (instala a mano si la usas)."
fi

# Antigravity: app Linux (instalacion manual desde Google) + datos ~/.gemini
if [ -d "$SRC/08-Antigravity/gemini" ]; then
    echo "Antigravity: instala la app de Linux si aun no la tienes (descarga oficial de Google)."
    for f in antigravity antigravity-ide skills config; do
        if [ -e "$HOME/.gemini/$f" ]; then
            echo "AVISO: ya existe ~/.gemini/$f. No lo piso."
        else
            copiar "$SRC/08-Antigravity/gemini/$f" "$HOME/.gemini/$f" "Antigravity .gemini/$f"
        fi
    done
    if [ -d "$SRC/08-Antigravity/roaming" ]; then
        backup_dest "$HOME/.config/Antigravity"
        run mkdir -p "$HOME/.config/Antigravity"
        if [ "$DRY_RUN" = 1 ]; then
            echo "DRY-RUN fusionar: $SRC/08-Antigravity/roaming/. -> $HOME/.config/Antigravity/ (Antigravity roaming)"
        else
            cp -a "$SRC/08-Antigravity/roaming/." "$HOME/.config/Antigravity/"
            echo "OK  Antigravity roaming -> ~/.config/Antigravity"
        fi
    fi
    echo "Notas Antigravity: browser-profile no migrado (se recrea); haz re-login de Google en Linux;"
    echo "revisa rutas de Windows en ~/.gemini/*/mcp_config.json y en antigravity_state.pbtxt."
else
    echo "La instalacion de Antigravity no estaba en la migracion (omitida)."
fi

# Git: config global + gitignore global
copiar "$SRC/09-Git/.gitconfig" "$HOME/.gitconfig" "Git .gitconfig"
run mkdir -p "$HOME/.config/git"
copiar "$SRC/09-Git/git/ignore" "$HOME/.config/git/ignore" "Git ignore global"
echo "Notas Git: instala LFS (sudo apt install git-lfs && git lfs install);"
echo "las credenciales HTTPS de GitHub no migran (re-login / gh auth login)."
echo "La clave windows.appendatomically de .gitconfig es inofensiva en Linux (puedes borrarla)."

# OBS Studio: perfiles/escenas (basic) + ini; plugin_config NO migrado (binarios Windows)
if [ -d "$SRC/10-OBS-Studio/basic" ]; then
    run mkdir -p "$HOME/.config/obs-studio"
    if [ -e "$HOME/.config/obs-studio/basic" ]; then
        echo "AVISO: ya existe ~/.config/obs-studio/basic. No lo piso."
    else
        run cp -a "$SRC/10-OBS-Studio/basic" "$HOME/.config/obs-studio/basic"
        echo "OK  OBS Studio basic -> ~/.config/obs-studio/basic"
    fi
    copiar "$SRC/10-OBS-Studio/global.ini" "$HOME/.config/obs-studio/global.ini" "OBS global.ini"
    copiar "$SRC/10-OBS-Studio/user.ini"   "$HOME/.config/obs-studio/user.ini"   "OBS user.ini"
    echo "Notas OBS: instala OBS en Linux; reinstala plugins si los usabas (plugin_config era Windows)."
    echo "Ajusta rutas D:\\ -> /mnt/Datos, dispositivos de captura y ruta de grabacion (/mnt/Datos/grabaciones-obs)."
else
    echo "La instalacion de OBS Studio no estaba en la migracion (omitida)."
fi

echo
[ "$DRY_RUN" = 1 ] && echo "Dry-run terminado: no se escribio nada." || echo "Restauracion terminada. Backups (si hubo): $BACKUP_DIR"
echo "Listo. Pendiente manual: Chrome Sync / re-login, Yandex (solo Windows),"
echo "reconstruir node_modules/.venv/build por proyecto, revisar rutas en OpenCode/DeepAI, arrancar OmniRoute."
