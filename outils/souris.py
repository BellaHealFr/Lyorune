# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Dessine la souris de « Vos raccourcis » (Accueil) et de « Mes raccourcis » (Sorts et raccourcis) :
#   Media/SourisCorps.tga    le corps plein
#   Media/SourisTrait.tga    son contour, le trait entre les deux boutons et le tour de la molette
#   Media/SourisGauche.tga   le bouton gauche plein (teinte, et masque de l'icône du sort)
#   Media/SourisDroite.tga   le bouton droit plein
#   Media/SourisMolette.tga  la molette pleine
#   Media/SourisCote.tga     un bouton de côté plein, et SourisCoteTrait.tga son contour
#   pip install pillow
#   python outils/souris.py
# Blanc sur fond transparent : la couleur est donnée en jeu. Mesures en points du dessin : la souris tient dans
# 54 x 84 points en haut à gauche d'une image de 64 x 128 points, dessinée au double (128 x 256 pixels) ;
# en jeu, l'image est posée en 64 x 128 (HOME.BINDS dans Options.lua).
import os
from PIL import Image, ImageDraw, ImageChops

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
LARGEUR, HAUTEUR, ECHELLE, LOUPE = 64, 128, 2, 8
K = ECHELLE * LOUPE  # pixels de travail par point


def toile():
    return Image.new('L', (LARGEUR * K, HAUTEUR * K), 0)


def boite(x0, y0, x1, y1):
    return (round(x0 * K), round(y0 * K), round(x1 * K) - 1, round(y1 * K) - 1)


def arrondi(image, x0, y0, x1, y1, rayon, plein=255):
    ImageDraw.Draw(image).rounded_rectangle(boite(x0, y0, x1, y1), radius=round(rayon * K), fill=plein)


def contour(x0, y0, x1, y1, rayon, epaisseur):
    image = toile()
    d = epaisseur / 2
    arrondi(image, x0 - d, y0 - d, x1 + d, y1 + d, rayon + d)
    arrondi(image, x0 + d, y0 + d, x1 - d, y1 - d, rayon - d, 0)
    return image


def bouton(gauche):
    # Bouton de la maquette : de 4,5 à 25,5 en largeur, de 4,5 à 34,5 en hauteur, coin extérieur en arc de rayon 21
    x0, x1 = (4.5, 25.5) if gauche else (28.5, 49.5)
    cx = 25.5 if gauche else 28.5
    rond = toile()
    ImageDraw.Draw(rond).ellipse(boite(cx - 21, 25.5 - 21, cx + 21, 25.5 + 21), fill=255)
    cadre = toile()
    ImageDraw.Draw(cadre).rectangle(boite(x0, 4.5, x1, 34.5), fill=255)
    image = ImageChops.multiply(rond, cadre)
    ImageDraw.Draw(image).rectangle(boite(x0, 25.5, x1, 34.5), fill=255)
    return image


def trait():
    image = contour(3, 3, 51, 81, 22, 1.5)
    lignes = toile()
    dessin = ImageDraw.Draw(lignes)
    dessin.rectangle(boite(26.25, 3, 27.75, 36), fill=255)      # entre les deux boutons
    dessin.rectangle(boite(3, 35.25, 51, 36.75), fill=255)      # sous les boutons
    corps = toile()
    arrondi(corps, 3, 3, 51, 81, 22)
    lignes = ImageChops.multiply(lignes, corps)
    arrondi(lignes, 23.5, 11.5, 30.5, 24.5, 3.5, 0)             # la molette passe par-dessus le trait
    image = ImageChops.lighter(image, lignes)
    return ImageChops.lighter(image, contour(24, 12, 30, 24, 3, 1))


def enregistrer(image, nom, taille=None):
    taille = taille or (LARGEUR * ECHELLE, HAUTEUR * ECHELLE)
    masque = image.resize(taille, Image.BOX)
    sortie = Image.new('RGBA', taille, (255, 255, 255, 0))
    sortie.putalpha(masque)
    sortie.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, taille[0], taille[1]))


def cote(epaisseur):
    # Bouton de côté : image de 8 x 16 points, étirée en jeu à 6 x 11 ou 9 x 11 ; coins de 2 points
    grand = Image.new('L', (8 * K, 16 * K), 0)
    dessin = ImageDraw.Draw(grand)
    dessin.rounded_rectangle((0, 0, 8 * K - 1, 16 * K - 1), radius=2 * K, fill=255)
    if epaisseur:
        e = epaisseur * K
        dessin.rounded_rectangle((e, e, 8 * K - 1 - e, 16 * K - 1 - e), radius=max(0, 2 * K - e), fill=0)
    return grand


def glyphe(clavier):
    # Petit signe devant chaque ligne de « Mes raccourcis » : 18 x 14 points, dessiné au double dans une image de
    # 64 x 32 pixels (le signe en haut à gauche, 36 x 28 pixels ; en jeu, coordonnées 0 à 36/64 et 0 à 28/32)
    k = 2 * LOUPE
    image = Image.new('L', (64 * LOUPE, 32 * LOUPE), 0)
    dessin = ImageDraw.Draw(image)

    def b(x0, y0, x1, y1):
        return (round(x0 * k), round(y0 * k), round(x1 * k) - 1, round(y1 * k) - 1)

    def cadre(x0, y0, x1, y1, rayon):
        dessin.rounded_rectangle(b(x0 - 0.5, y0 - 0.5, x1 + 0.5, y1 + 0.5), radius=round((rayon + 0.5) * k), fill=255)
        dessin.rounded_rectangle(b(x0 + 0.5, y0 + 0.5, x1 - 0.5, y1 - 0.5), radius=round(max(0, rayon - 0.5) * k), fill=0)

    if clavier:
        cadre(1.5, 1.5, 16.5, 12.5, 2)
        for x in (4, 8, 12):
            dessin.rectangle(b(x, 4.5, x + 2, 5.5), fill=255)
        dessin.rectangle(b(5, 8.5, 13, 9.5), fill=255)
    else:
        cadre(5, 0.5, 13, 13.5, 4)
        dessin.rectangle(b(8.5, 1, 9.5, 5), fill=255)
    return image


def main():
    enregistrer(glyphe(False), 'SignSouris', (64, 32))
    enregistrer(glyphe(True), 'SignClavier', (64, 32))
    corps = toile()
    arrondi(corps, 3, 3, 51, 81, 22)
    enregistrer(corps, 'SourisCorps')
    enregistrer(trait(), 'SourisTrait')
    enregistrer(bouton(True), 'SourisGauche')
    enregistrer(bouton(False), 'SourisDroite')
    molette = toile()
    arrondi(molette, 24, 12, 30, 24, 3)
    enregistrer(molette, 'SourisMolette')
    enregistrer(cote(0), 'SourisCote', (16, 32))
    enregistrer(cote(1), 'SourisCoteTrait', (16, 32))


if __name__ == '__main__':
    main()
