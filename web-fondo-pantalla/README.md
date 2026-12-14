# Web como fondo de pantalla en Ubuntu — sí, es posible

Probado en esta máquina: **Ubuntu 26.04, GNOME 50, Wayland, Chrome 159**.

 Hay dos formas, con límites distintos:

## 1. Modo foto (recomendado ✅ funciona en Wayland)

Chrome en modo headless hace una captura de tu URL y la pone de fondo
con `gsettings`. Se repite cada N segundos. Para un **gráfico/dashboard**
(Grafana, TradingView, previsión meteo, panel solar...) es indistinguible
de «en vivo» si capturas cada 1–5 min, y consume casi nada entre capturas.

```bash
cd web-fondo-pantalla
python3 web-fondo.py foto https://tu-web.example/dashboard --intervalo 300
python3 web-fondo.py foto https://tu-web.example           --una-vez   # solo una captura
./instalar-autostart.sh https://tu-web.example/dashboard 300          # que arranque solo al loguear
```

- Resolución: detecta tu monitor automáticamente (aquí 1920×1080).
- Login: usa un perfil persistente en `~/.local/share/web-fondo/perfil-chrome`,
  así si la web pide sesión, la conserva entre capturas. La primera vez
  inicia sesión en ese perfil con Chrome normal apuntando a esa carpeta…
  si la web exige login interactivo complicado, mejor usar una URL pública
  de solo lectura / token en la propia URL (muchos dashboards la ofrecen).
- JS pesado: `--espera-ms` (def. 15000) deja terminar de cargar scripts/gráficos.
- Fondo actual e imagen generada: `~/.local/share/web-fondo/fondo.png`
- Quitarlo: `./desinstalar.sh` (restaura el fondo anterior guardado).

## Sitio ya configurado: Artificial Analysis Intelligence Index

Esa web **no tiene tema oscuro** (solo variables `:root` claras en su CSS;
los flags de Chrome `--force-dark-mode`/`--force-prefers-color-scheme` no
la oscurecen). Solución, como en Photoshop: capturar y **invertir colores**
(`ImageOps.invert`), que en este gráfico queda perfecto. Además se recorta
solo la tarjeta del gráfico y se encaja en 1920×1080:

```bash
./instalar-artificial-analysis.sh   # ya instalado: captura al iniciar sesión (cada reinicio) y cada 24 h
# equivalente manual:
python3 web-fondo.py foto "https://artificialanalysis.ai/evaluations/artificial-analysis-intelligence-index?models=...#artificial-analysis-intelligence-index-score-chart" \
  --oscuro --alto-captura 2600 --recorte 488,1035,1669,1572 --intervalo 86400
```

Opciones nuevas: `--oscuro` (invertir), `--recorte X1,Y1,X2,Y2`,
`--alto-captura N`. El recorte está medido para captura 1920×2600; si la web
o tu pantalla cambian, hay que re-medidirlo.

**Captura al arrancar (corregido):** al iniciar sesión la red puede tardar
y la página salía sin el gráfico, sobrescribiendo el fondo bueno. Ahora
`--espera-red 180` espera conexión/DNS, `--espera-ms 30000` deja cargar el
JS, y cada captura se **valida** (mide los píxeles de color dentro del
recorte; el gráfico real da ~13 %, una página a medio cargar ~0 %): si no
es válida, reintenta (`--reintentos 5` cada 20 s) y **conserva el fondo
anterior**. Todo queda en `~/.local/share/web-fondo/web-fondo.log`.

## 2. Modo vivo (web interactiva de verdad, con límites ⚠️)

```bash
python3 web-fondo.py vivo https://tu-web.example
```

Ventana WebKit2GTK a pantalla completa sin bordes, intentando quedar
siempre debajo (`set_keep_below`). **El problema:** Ubuntu 26.04 ya no
tiene sesión Xorg y GNOME/Wayland (Mutter) no respeta de forma fiable
el «siempre por debajo» ni soporta bien *layer-shell* (el protocolo
pensado para esto, usado en wlroots/KDE). En la práctica puede quedar
como una ventana normal a pantalla completa en su espacio de trabajo,
no como fondo bajo los iconos. Herramientas clásicas tipo `wmctrl`/
`xdotool` solo funcionan en X11.

Alternativa «viva» equivalente: dejar el Chrome kiosko a pantalla
completa en un **espacio de trabajo dedicado** y cambiar a él con
`Super+PageDown` — visualmente idéntico cuando lo miras.

## ¿Y solo el gráfico o una imagen de la web?

Sin navegador completo: descarga directa y periódica de la imagen
(`curl -o fondo.png URL`) + `gsettings set ... picture-uri file://...`.
Si la URL de la imagen necesita JS/login previos, usa el modo foto
recortando… (el modo foto captura la ventana entera; para recortar
una zona haría falta añadir `--window-size` + recorte con ImageMagick).

## Cuál elegir

|quieres                     |modo |
|------------------------------|-----|
| gráfico/dashboard que se actualiza solo | **foto** |
| verlo un rato sin instalar nada          | foto `--una-vez` |
| interactuar con la web (scroll, clics)   | vivo / Chrome kiosko en otro workspace |
| vídeo/animación continua de fondo       | no fiable en GNOME/Wayland; en KDE/wlroots sí (layer-shell) |
