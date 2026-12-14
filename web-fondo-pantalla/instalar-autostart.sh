#!/usr/bin/env bash
# Instala el fondo-web para que arranque solo al iniciar sesion en Ubuntu.
# Uso: ./instalar-autostart.sh https://tu-web.example/dashboard [intervalo_segundos]
set -euo pipefail
URL="${1:?Uso: $0 <URL> [intervalo]}"
INTERVALO="${2:-300}"
DIR="$(cd "$(dirname "$0")" && pwd)"
AUTO="$HOME/.config/autostart"
mkdir -p "$AUTO"

# Exec de .desktop: % es codigo de campo y " \ $ deben escaparse.
esc() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\$/\\\$}"
  s="${s//\"/\\\"}"
  s="${s//%/%%}"
  printf '%s' "$s"
}
URL_EXEC="$(esc "$URL")"

cat > "$AUTO/web-fondo.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Fondo web
Exec=/usr/bin/python3 "$DIR/web-fondo.py" foto "$URL_EXEC" --intervalo "$INTERVALO"
X-GNOME-Autostart-enabled=true
NoDisplay=false
EOF
echo "Instalado. Arranca al iniciar sesion con: $URL (cada ${INTERVALO}s)"
echo "Para probarlo ahora:  python3 $DIR/web-fondo.py foto $URL --una-vez"
