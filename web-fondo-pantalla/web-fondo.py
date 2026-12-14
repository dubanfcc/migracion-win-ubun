#!/usr/bin/env python3
"""
Web como fondo de pantalla en Ubuntu (GNOME/Wayland).

Modo foto (recomendado): captura la web con Chrome en modo headless
y la pone como fondo (gsettings). Se repite cada --intervalo segundos.
Perfecto para graficos/dashboards (Grafana, TradingView, meteorologia...):
si el grafico se actualiza cada minuto, una captura cada minuto basta.

Modo vivo: ventana WebKit2GTK a pantalla completa, sin decoracion,
intentando quedar por debajo del resto (set_keep_below). En Wayland/GNOME
Mutter puede ignorar "always below", asi que puede que quede como una
ventana normal a pantalla completa en vez de fondo verdadero.

Uso:
  ./web-fondo.py foto  https://tu-web.example/dashboard --intervalo 300
  ./web-fondo.py foto  https://tu-web.example           --una-vez
  ./web-fondo.py vivo  https://tu-web.example
"""
import argparse
import fcntl
import os
import shutil
import signal
import socket
import subprocess
import sys
import time
import urllib.parse

CHROME = shutil.which("google-chrome") or shutil.which("chromium") or shutil.which("chromium-browser")
# WEB_FONDO_DIR permite probar sin tocar el fondo real (tests en /tmp, etc.)
BASE_DIR = os.environ.get("WEB_FONDO_DIR", os.path.expanduser("~/.local/share/web-fondo"))
FONDO = os.path.join(BASE_DIR, "fondo.png")
PERFIL = os.path.join(BASE_DIR, "perfil-chrome")
LOG = os.path.join(BASE_DIR, "web-fondo.log")
_lock_fd = None


def log(msg):
    linea = f"[{time.strftime('%Y-%m-%d %H:%M:%S')}] {msg}"
    print(linea, flush=True)
    try:
        os.makedirs(BASE_DIR, exist_ok=True)
        with open(LOG, "a") as fh:
            fh.write(linea + "\n")
    except OSError:
        pass


def tamano_pantalla():
    """Resolucion del monitor principal; 1920x1080 si no se puede saber."""
    try:
        import gi
        gi.require_version("Gdk", "3.0")
        from gi.repository import Gdk
        monitor = Gdk.Display.get_default().get_monitor(0)
        geo = monitor.get_geometry()
        return geo.width, geo.height
    except Exception:
        return 1920, 1080


def _puerto(url):
    """Puerto real de la URL (443/80 si no se especifica)."""
    p = urllib.parse.urlparse(url)
    try:
        return p.port or (443 if p.scheme == "https" else 80)
    except ValueError:
        return 443


def esperar_red(url, timeout_s):
    """Espera a que haya red/DNS (en el arranque puede tardar). True si OK."""
    if timeout_s <= 0:
        return True
    host = urllib.parse.urlparse(url).hostname or ""
    puerto = _puerto(url)
    fin = time.time() + timeout_s
    while True:
        try:
            with socket.create_connection((host, puerto), timeout=5):
                return True
        except OSError:
            if time.time() >= fin:
                log(f"sin red tras {timeout_s}s (host={host}); se conserva el fondo anterior")
                return False
            log(f"esperando red para {host}...")
            time.sleep(3)


def _esCapturaValida(ruta, recorte):
    """Rechaza paginas de error/en blanco y recortes sin el grafico cargado.

    Un grafico de barras real tiene muchos pixeles saturados (de color);
    una pagina a medio cargar, en error o el recorte desplazado apenas
    tiene. Asi, en el arranque, una captura mala NO sobrescribe la buena.
    """
    try:
        from PIL import Image, ImageChops, ImageStat
    except ImportError:
        return True  # sin Pillow no podemos validar; comportamiento anterior
    im = Image.open(ruta).convert("RGB")
    if ImageStat.Stat(im.convert("L")).stddev[0] < 3:
        log("captura en blanco/descartada")
        return False
    if recorte:
        crop = im.crop(recorte)
        r, g, b = crop.split()
        mx = ImageChops.lighter(ImageChops.lighter(r, g), b)
        mn = ImageChops.darker(ImageChops.darker(r, g), b)
        diff = ImageChops.subtract(mx, mn)
        hist = diff.point(lambda v: 255 if v > 40 else 0).histogram()
        frac_color = hist[255] / (crop.width * crop.height)
        log(f"pixeles de color en el recorte: {frac_color:.1%}")
        if frac_color < 0.03:
            log("recorte sin grafico (pagina aun sin cargar?): descartada")
            return False
    return True


def capturar(url, ancho, alto, espera_ms, recorte=None):
    """Captura de pantalla de la URL con Chrome headless. True si OK y valida."""
    if not CHROME:
        log("ERROR: no se encuentra google-chrome/chromium.")
        return False
    os.makedirs(BASE_DIR, exist_ok=True)
    tmp = FONDO + ".tmp.png"
    if os.path.exists(tmp):
        os.remove(tmp)
    cmd = [
        CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
        "--no-first-run", "--disable-dev-shm-usage",
        f"--user-data-dir={PERFIL}",  # perfil persistente: conserva login/cookies
        f"--screenshot={tmp}", f"--window-size={ancho},{alto}",
        f"--virtual-time-budget={espera_ms}", url,
    ]
    r = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
    if not os.path.isfile(tmp) or os.path.getsize(tmp) == 0:
        log(f"ERROR capturando {url}: {r.stderr[-300:]}")
        return False
    if not _esCapturaValida(tmp, recorte):
        os.remove(tmp)  # NO tocar el fondo bueno anterior
        return False
    os.replace(tmp, FONDO)  # atomico: GNOME nunca lee una imagen a medias
    return True


def poner_fondo():
    # Guarda el fondo anterior (solo la primera vez) para poder restaurarlo
    prev = os.path.join(BASE_DIR, "anterior.txt")
    if not os.path.exists(prev):
        r = subprocess.run(["gsettings", "get", "org.gnome.desktop.background", "picture-uri"],
                           capture_output=True, text=True)
        with open(prev, "w") as fh:
            fh.write(r.stdout.strip().strip("'"))
    uri = "file://" + FONDO
    for clave in ("picture-uri", "picture-uri-dark"):
        subprocess.run(["gsettings", "set", "org.gnome.desktop.background", clave, uri],
                       check=True)


def procesar(oscuro=False, recorte=None, ancho=1920, alto=1080):
    """Recorta y/o invierte la captura (modo oscuro tipo Photoshop Invert).

    Para webs que solo tienen tema claro: invertir colores queda perfecto
    en graficos con barras de colores (se invierten fondo/texto, las barras
    cambian a su color complementario y siguen distinguiendo categorias).
    Si hay recorte, la zona se escala para encajar en la pantalla sobre un
    fondo del color de su esquina (negro tras invertir una pagina clara).
    """
    if not oscuro and not recorte:
        return
    try:
        from PIL import Image, ImageOps
    except ImportError:
        print("ERROR: --oscuro/--recorte necesitan Pillow (pip install pillow)", file=sys.stderr)
        return
    im = Image.open(FONDO).convert("RGB")
    if recorte:
        im = im.crop(recorte)
    if oscuro:
        im = ImageOps.invert(im)
    if recorte:
        fondo_color = im.getpixel((2, 2))
        escala = min(ancho / im.width, alto / im.height)
        nuevo = (round(im.width * escala), round(im.height * escala))
        lienzo = Image.new("RGB", (ancho, alto), fondo_color)
        lienzo.paste(im.resize(nuevo, Image.LANCZOS),
                     ((ancho - nuevo[0]) // 2, (alto - nuevo[1]) // 2))
        im = lienzo
    im.save(FONDO)


def _adquirir_lock():
    """Una sola instancia (evita procesos duplicados tras reinicios)."""
    global _lock_fd
    os.makedirs(BASE_DIR, exist_ok=True)
    _lock_fd = open(os.path.join(BASE_DIR, "web-fondo.lock"), "w")
    try:
        fcntl.flock(_lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return True
    except OSError:
        log("otra instancia de web-fondo ya esta en ejecucion; saliendo")
        return False


def _parse_recorte(valor):
    """Valida --recorte X1,Y1,X2,Y2 (enteros, X1<X2, Y1<Y2)."""
    try:
        x1, y1, x2, y2 = (int(n) for n in valor.split(","))
    except ValueError:
        raise argparse.ArgumentTypeError("formato esperado X1,Y1,X2,Y2 con enteros")
    if x1 < 0 or y1 < 0 or x2 <= x1 or y2 <= y1:
        raise argparse.ArgumentTypeError("coordenadas invalidas: X1<X2 y Y1<Y2 (>=0)")
    return (x1, y1, x2, y2)


def modo_foto(args):
    if not _adquirir_lock():
        return 0
    ancho, alto = tamano_pantalla()
    alto_captura = args.alto_captura or alto
    recorte = args.recorte
    log(f"Modo foto: {args.url} -> {ancho}x{alto} cada {args.intervalo}s "
        f"(espera_red={args.espera_red}s reintentos={args.reintentos})")
    while True:
        ok = False
        if esperar_red(args.url, args.espera_red):
            for intento in range(1, args.reintentos + 1):
                if capturar(args.url, ancho, alto_captura, args.espera_ms, recorte):
                    procesar(args.oscuro, recorte, ancho, alto)
                    poner_fondo()
                    log("fondo actualizado")
                    ok = True
                    break
                if intento < args.reintentos:
                    log(f"intento {intento}/{args.reintentos} no valido; reintentando en {args.reintento_espera}s")
                    time.sleep(args.reintento_espera)
        else:
            log("sin red: se conserva el fondo anterior")
        if args.una_vez:
            return 0 if ok else 1
        time.sleep(args.intervalo)


def modo_vivo(args):
    """WebKit2GTK a pantalla completa pegada abajo, recargando cada intervalo."""
    try:
        import gi
        gi.require_version("Gtk", "3.0")
        gi.require_version("WebKit2", "4.1")
        from gi.repository import Gtk, WebKit2, GLib
    except Exception as e:
        print(f"ERROR: WebKit2GTK no disponible ({e}).\n"
              "Instala: sudo apt install gir1.2-webkit2-4.1 python3-gi", file=sys.stderr)
        return 1

    win = Gtk.Window()
    win.set_decorated(False)
    win.set_keep_below(True)
    view = WebKit2.WebView()
    view.load_uri(args.url)
    win.add(view)
    win.fullscreen()
    win.show_all()

    if args.intervalo > 0:
        GLib.timeout_add_seconds(args.intervalo, lambda: (view.reload(), True)[1])
    Gtk.main()
    return 0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(dest="modo", required=True)

    f = sub.add_parser("foto", help="captura periodica -> fondo de pantalla (recomendado)")
    f.add_argument("url")
    f.add_argument("--intervalo", type=int, default=300, help="segundos entre capturas (def. 300)")
    f.add_argument("--espera-ms", type=int, default=15000,
                   help="tiempo virtual para esperar a que cargue el JS (def. 15000)")
    f.add_argument("--una-vez", action="store_true", help="una sola captura y salir")
    f.add_argument("--oscuro", action="store_true",
                   help="invertir colores de la captura (webs solo en tema claro)")
    f.add_argument("--recorte", metavar="X1,Y1,X2,Y2", type=_parse_recorte,
                   help="recortar esa zona de la captura y encajarla en la pantalla")
    f.add_argument("--alto-captura", type=int, default=0,
                   help="altura de la ventana de captura (si el grafico esta mas abajo; def. = pantalla)")
    f.add_argument("--espera-red", type=int, default=180,
                   help="segundos max. esperando red/DNS antes de capturar (arranque) (def. 180)")
    f.add_argument("--reintentos", type=int, default=5,
                   help="intentos si la captura sale sin grafico/vacia (def. 5)")
    f.add_argument("--reintento-espera", type=int, default=20,
                   help="segundos entre reintentos (def. 20)")

    v = sub.add_parser("vivo", help="ventana web en vivo a pantalla completa, pegada abajo")
    v.add_argument("url")
    v.add_argument("--intervalo", type=int, default=0, help="recargar cada N s (0=nunca)")

    args = p.parse_args()
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    return modo_foto(args) if args.modo == "foto" else modo_vivo(args)


if __name__ == "__main__":
    sys.exit(main())
