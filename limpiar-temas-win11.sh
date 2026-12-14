#!/usr/bin/env bash
# Mueve los temas/iconos Win11 NO usados a ~/temas-viejos (no borra nada).
# Uso:
#   ./limpiar-temas-win11.sh            # simulación: solo muestra qué haría
#   ./limpiar-temas-win11.sh --aplicar  # mueve de verdad
#   ./limpiar-temas-win11.sh --deshacer # devuelve todo a su sitio
set -euo pipefail

: "${HOME:?HOME no definida}"
DEST="$HOME/temas-viejos"

LISTA=(
  "$HOME/.local/share/icons/Win11-dark"
  "$HOME/.local/share/icons/Win11-theme-backup-20261211-041440"
  "$HOME/.themes/Win11"
  "$HOME/.themes/Win11-Dark"
  "$HOME/.themes/Win11-Light"
  "$HOME/.themes/Win11-compact"
  "$HOME/.themes/Win11-Dark-compact"
  "$HOME/.themes/Win11-Light-compact"
)

# --- salvaguardas: nunca tocar el tema activo ni sus padres ---
tema_activo=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")
gtk_activo=$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | tr -d "'")
echo "Tema de iconos activo : $tema_activo"
echo "Tema GTK activo       : $gtk_activo"
echo

es_protegido() {
  local p="$1" base
  base=$(basename "$p")
  # Protege el tema activo (iconos o GTK) y cualquier Papirus/Yaru/Adwaita/hicolor
  [[ "$base" == "$tema_activo" || "$base" == "$gtk_activo" ]] && return 0
  [[ "$base" =~ ^(Papirus|Yaru|Adwaita|hicolor|HighContrast|DMZ) ]] && return 0
  return 1
}

deshacer() {
  [ -d "$DEST" ] || { echo "No existe $DEST, nada que deshacer."; exit 0; }
  shopt -s nullglob
  local items=("$DEST"/*)
  shopt -u nullglob
  if [ ${#items[@]} -eq 0 ]; then echo "$DEST está vacío."; exit 0; fi
  for src in "${items[@]}"; do
    base=$(basename "$src")
    if [[ "$base" == Win11-theme-backup-* ]]; then
      target="$HOME/.local/share/icons/$base"
    elif [[ "$base" == Win11* ]]; then
      # heurística: los de iconos viven en .local/share/icons, los GTK en .themes
      if [ -f "$src/index.theme" ] && grep -q 'gtk-' "$src/index.theme" 2>/dev/null; then
        target="$HOME/.themes/$base"
      elif [ -d "$src" ] && [ -d "$src/apps" -o -d "$src/places" -o -d "$src/status" ]; then
        target="$HOME/.local/share/icons/$base"
      else
        target="$HOME/.themes/$base"
      fi
    else
      target="$HOME/.themes/$base"
    fi
    if [ -e "$target" ]; then
      echo "YA EXISTE, no sobrescribo: $target"
    else
      mkdir -p "$(dirname "$target")"
      mv -- "$src" "$target" && echo "devuelto -> $target"
    fi
  done
  echo "Hecho. Si $DEST quedó vacío: rmdir \"$DEST\""
}

if [ "${1:-}" = "--deshacer" ]; then
  deshacer
  exit 0
fi

MODO="simulacion"
[ "${1:-}" = "--aplicar" ] && MODO="aplicar"

VALIDOS=()
echo "== VERIFICACIÓN =="
for p in "${LISTA[@]}"; do
  if es_protegido "$p"; then
    echo "PROTEGIDO, no se toca: $p"
  elif [ -L "$p" ]; then
    echo "SALTADO (symlink)     : $p"
  elif [ -d "$p" ]; then
    printf 'OK  %-6s %s\n' "$(du -sh "$p" 2>/dev/null | cut -f1)" "$p"
    VALIDOS+=("$p")
  else
    echo "NO EXISTE             : $p"
  fi
done

echo
if [ ${#VALIDOS[@]} -eq 0 ]; then
  echo "Nada que mover. Fin."
  exit 0
fi

if [ "$MODO" = "simulacion" ]; then
  echo "SIMULACIÓN: se moverían ${#VALIDOS[@]} elementos a $DEST"
  echo "Ejecuta con --aplicar para hacerlo de verdad."
  exit 0
fi

mkdir -p "$DEST"
echo "== MOVIENDO a $DEST =="
for p in "${VALIDOS[@]}"; do
  base=$(basename "$p")
  if [ -e "$DEST/$base" ]; then
    echo "YA EXISTE en destino, no sobrescribo: $base"
    continue
  fi
  mv -- "$p" "$DEST/" && echo "movido -> $base"
done

echo
echo "== CACHÉ DE ICONOS =="
if [ -f "$HOME/.local/share/icons/$tema_activo/index.theme" ]; then
  gtk-update-icon-cache -f -t "$HOME/.local/share/icons/$tema_activo" && echo "caché regenerada"
else
  echo "tema activo en /usr/share/icons, no hace falta"
fi

echo
echo "== RESULTADO =="
du -sh "$DEST" 2>/dev/null || true
echo "Para borrar definitivamente cuando confirmes:  rm -rf \"$DEST\""
echo "Para revertir:  $0 --deshacer"
