# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Dessine le masque d'un allié sous Contrôle mental (Charm.lua) :
#   Media/Masque.tga  un masque clair au bord noir, les yeux violets (120 x 80 au centre d'une image de 128)
#   pip install pillow
#   python outils/masque.py
import os
from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
TAILLE, ECHELLE, LOUPE, X, Y = 128, 4, 8, 4, 24
CLAIR, SOMBRE, NOIR = (233, 213, 255, 255), (59, 7, 100, 255), (0, 0, 0, 255)
# Courbes de Bézier (départ, deux points d'appui, arrivée), sur 30 x 20
CONTOUR = [((2, 3), (8, 6), (22, 6), (28, 3)), ((28, 3), (28, 12), (24, 18), (19, 17)),
           ((19, 17), (17, 16), (16, 14), (15, 14)), ((15, 14), (14, 14), (13, 16), (11, 17)),
           ((11, 17), (6, 18), (2, 12), (2, 3))]
OEIL = [((6, 8), (9, 7), (11, 8), (12, 10)), ((12, 10), (9, 12), (7, 11), (6, 8))]


def tracer(courbes, miroir=False):
    points = []
    for a, b, c, d in courbes:
        for i in range(40):
            t = i / 40.0
            u = 1 - t
            x, y = (u ** 3 * a[n] + 3 * u * u * t * b[n] + 3 * u * t * t * c[n] + t ** 3 * d[n] for n in (0, 1))
            points.append((((30 - x if miroir else x) * ECHELLE + X) * LOUPE, (y * ECHELLE + Y) * LOUPE))
    return points


def main():
    image = Image.new('RGBA', (TAILLE * LOUPE, TAILLE * LOUPE), (0, 0, 0, 0))
    dessin = ImageDraw.Draw(image)
    contour = tracer(CONTOUR)
    dessin.polygon(contour, fill=CLAIR)
    dessin.line(contour + contour[:2], fill=NOIR, width=ECHELLE * LOUPE, joint='curve')
    for miroir in (False, True):
        dessin.polygon(tracer(OEIL, miroir), fill=SOMBRE)
    image.resize((TAILLE, TAILLE), Image.BOX).save(os.path.join(ROOT, 'Media', 'Masque.tga'))
    print('Media/Masque.tga : %d x %d' % (TAILLE, TAILLE))


if __name__ == '__main__':
    main()
