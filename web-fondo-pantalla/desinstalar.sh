#!/usr/bin/env bash
# Quita el autostart y restaura el fondo que habia antes.
set -uo pipefail
rm -f "$HOME/.config/autostart/web-fondo.desktop"
PREV="$HOME/.local/share/web-fondo/anterior.txt"
if [ -f "$PREV" ]; then
  URI="$(cat "$PREV")"
  gsettings set org.gnome.desktop.background picture-uri "$URI"
  gsettings set org.gnome.desktop.background picture-uri-dark "$URI"
  echo "Fondo restaurado: $URI"
else
  echo "Sin fondo anterior guardado; elige uno en Ajustes > Apariencia."
fi
echo "Listo. (La imagen y el perfil quedan en ~/.local/share/web-fondo/)"
