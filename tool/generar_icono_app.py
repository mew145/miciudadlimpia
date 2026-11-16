"""Genera el ícono de Mi Ciudad Limpia (tres contenedores sobre verde pino)
en todos los tamaños de web y Android. Mismo diseño que LogoApp en la app.

Uso (desde la raíz del proyecto):  python -I tool/generar_icono_app.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

VERDE = (29, 90, 67, 255)  # #1D5A43
BARRAS = [(0.36, (243, 210, 122, 255)), (0.48, (255, 255, 255, 255)), (0.30, (155, 221, 186, 255))]
RAIZ = Path(__file__).resolve().parent.parent


def dibujar(tam: int, enmascarable: bool = False, redondeado: bool = True) -> Image.Image:
    escala = 4  # se dibuja grande y se reduce para bordes suaves
    t = tam * escala
    img = Image.new("RGBA", (t, t), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if enmascarable or not redondeado:
        d.rectangle([0, 0, t, t], fill=VERDE)
    else:
        d.rounded_rectangle([0, 0, t - 1, t - 1], radius=int(t * 0.24), fill=VERDE)
    # En íconos enmascarables el dibujo va dentro de la zona segura (80 %).
    lado = t * (0.62 if enmascarable else 0.78)
    x0 = (t - lado) / 2
    y0 = (t - lado) / 2
    ancho = lado * 0.15
    hueco = lado * 0.06
    base = y0 + lado * 0.78
    total = 3 * ancho + 2 * hueco
    x = x0 + (lado - total) / 2
    for alto, color in BARRAS:
        d.rounded_rectangle([x, base - lado * alto, x + ancho, base], radius=ancho * 0.18, fill=color)
        x += ancho + hueco
    return img.resize((tam, tam), Image.LANCZOS)


def main() -> None:
    web = RAIZ / "web"
    dibujar(192).save(web / "icons" / "Icon-192.png")
    dibujar(512).save(web / "icons" / "Icon-512.png")
    dibujar(192, enmascarable=True).save(web / "icons" / "Icon-maskable-192.png")
    dibujar(512, enmascarable=True).save(web / "icons" / "Icon-maskable-512.png")
    dibujar(64).save(web / "favicon.png")

    res = RAIZ / "android" / "app" / "src" / "main" / "res"
    for carpeta, tam in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        dibujar(tam).save(res / f"mipmap-{carpeta}" / "ic_launcher.png")
    print("Íconos generados en web/ y android/app/src/main/res/")


if __name__ == "__main__":
    main()
