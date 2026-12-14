#!/usr/bin/env bash
# Artificial Analysis Intelligence Index (25 modelos) como fondo oscuro,
# capturado al iniciar sesion (cada reinicio) y luego cada 24 h.
# La web solo tiene tema claro, por eso se invierten
# los colores de la captura (como Invertir color en Photoshop).
# Recorte medido sobre captura 1920x2600: tarjeta Score x488-1669 y1035-1572.
# Si cambia el diseno de la web o de pantalla, habra que re-medidirlo.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
URL="https://artificialanalysis.ai/evaluations/artificial-analysis-intelligence-index?models=claude-fable-5-2%2Cgpt-6-3-astra%2Cgpt-6-2-astra%2Cgemini-4-neon%2Cgemini-4-carbon%2Cclaude-opus-5-5%2Cgpt-6-2-sol%2Cclaude-sonnet-5-5%2Cgemini-4-hydrogen%2Cgpt-6-1-terra%2Cmuse-wonder-full%2Cminimax-m4%2Ckimi-k3-1-pro%2Cmuse-wonder%2Cqwen4-max%2Cglm-5-4%2Cmuse-ember-1-1%2Camazon-ergo%2Cclaude-haiku-5-5%2Cgrok-4-7%2Ctencent-hy4%2Cdeepseek-v4-1-flash-1017%2Cgpt-6-luna%2Cmistral-large-4%2Cqwen4-35b-a3b#artificial-analysis-intelligence-index-score-chart"
mkdir -p "$HOME/.config/autostart"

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

cat > "$HOME/.config/autostart/web-fondo.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Fondo web (Artificial Analysis)
Exec=/usr/bin/python3 "$DIR/web-fondo.py" foto "$URL_EXEC" --intervalo 86400 --oscuro --alto-captura 2600 --recorte 488,1035,1669,1572 --espera-ms 30000 --espera-red 180 --reintentos 5 --reintento-espera 20
X-GNOME-Autostart-enabled=true
NoDisplay=false
EOF
echo "Instalado autostart (al iniciar sesion y cada 86400s/24h). Poniendo el fondo ahora..."
python3 "$DIR/web-fondo.py" foto "$URL" --una-vez --intervalo 86400 --oscuro --alto-captura 2600 --recorte 488,1035,1669,1572 --espera-ms 30000 --espera-red 180 --reintentos 5 --reintento-espera 20
