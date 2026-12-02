# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Dessine les images des thèmes de fenêtre (Media/Theme*.tga) : plaques, onglets, champs et cases.
#   pip install pillow
#   python outils/habillage.py
# Chaque image est découpée en 9 par le jeu (SetTextureSliceMargins, marge MARGE) : les bords gardent leur
# taille, le milieu s'étire. Les couleurs sont dans l'image (pas de teinte en jeu), tailles en puissances de 2.
#   MMORPG    : ThemeMMOPlaque, ThemeMMOPlaqueClic, ThemeMMOOnglet, ThemeMMOOngletActif, ThemeMMOChamp, ThemeMMOCase
#   Classique : ThemeClassiqueOnglet, ThemeClassiqueOngletActif, ThemeClassiqueChamp
#   Noël      : les six du MMORPG (ThemeNoelPlaque...), plus ThemeNoelFond (mosaïque 128 x 128), ThemeNoelCadre
#               (bordure de fenêtre, découpe 16 partout) et ThemeNoelTemoin (cadre de la case témoin, découpe
#               8, 14, 8, 8 et débord 3, 5, 3, 3) : marges à reporter telles quelles dans UI.skins.WINTER.
import math, os, random
from PIL import Image, ImageDraw

ROOT = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
MARGE = 6     # doit rester égale à SLICE dans UI.lua
LOUPE = 4     # dessin en grand puis réduction : bords nets et doux


def degrade(largeur, hauteur, haut, bas):
    image = Image.new('RGBA', (largeur, hauteur))
    for y in range(hauteur):
        t = y / max(1, hauteur - 1)
        couleur = tuple(int(haut[i] + (bas[i] - haut[i]) * t) for i in range(3)) + (255,)
        ImageDraw.Draw(image).line([(0, y), (largeur, y)], fill=couleur)
    return image


def grain(image, force, graine):
    """Léger grain de pierre, toujours le même (graine fixe)."""
    hasard = random.Random(graine)
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            d = hasard.randint(-force, force)
            pixels[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)), a)
    return image


def cadre(dessin, boite, couleurs, rayon=0):
    """Cadre en couches : liste de (épaisseur, couleur haut-gauche, couleur bas-droite)."""
    x0, y0, x1, y1 = boite
    for epaisseur, clair, sombre in couleurs:
        for i in range(epaisseur):
            dessin.line([(x0, y1), (x0, y0), (x1, y0)], fill=clair, width=1)
            dessin.line([(x1, y0), (x1, y1), (x0, y1)], fill=sombre, width=1)
            x0, y0, x1, y1 = x0 + 1, y0 + 1, x1 - 1, y1 - 1
    return x0, y0, x1, y1


def arrondir(image, rayon, haut=True, bas=True):
    masque = Image.new('L', image.size, 0)
    ImageDraw.Draw(masque).rounded_rectangle((0, 0, image.width - 1, image.height - 1 + (0 if bas else rayon * 2)),
                                             radius=rayon, fill=255)
    if not haut:
        ImageDraw.Draw(masque).rectangle((0, 0, image.width, rayon * 2), fill=255)
    image.putalpha(masque)
    return image


def deborder(image):
    """Donne aux pixels transparents la couleur de leur voisin visible : sans cela, le jeu qui lisse une image
    agrandie ou réduite mélange leur noir aux bords (liseré sombre autour de la neige)."""
    pixels, l, h = image.load(), image.width, image.height
    for _ in range(3):
        couleurs = {}
        for y in range(h):
            for x in range(l):
                if pixels[x, y][3] == 0:
                    for vx, vy in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                        if 0 <= vx < l and 0 <= vy < h and pixels[vx, vy][3] > 0:
                            couleurs[x, y] = pixels[vx, vy][:3] + (0,)
                            break
        for (x, y), couleur in couleurs.items():
            pixels[x, y] = couleur
    return image


def finir(image, nom, taille, bords=False):
    image = image.resize(taille, Image.LANCZOS)
    if bords:
        image = deborder(image)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, taille[0], taille[1]))


def melange(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t + 0.5) for i in range(3))


def sur(dessous, dessus):
    """Pose une couleur (r, g, b, a) sur une autre, transparence comprise."""
    a1, a2 = dessous[3] / 255, dessus[3] / 255
    a = a2 + a1 * (1 - a2)
    if a == 0:
        return (0, 0, 0, 0)
    return tuple(int((dessus[i] * a2 + dessous[i] * a1 * (1 - a2)) / a + 0.5) for i in range(3)) + (int(a * 255 + 0.5),)


OR_CLAIR, OR_SOMBRE, NUIT = (236, 196, 108, 255), (128, 88, 34, 255), (16, 11, 7, 255)


def plaque_mmo(nom, haut, bas, enfoncee=False):
    """Bouton du grimoire : bronze patiné, liseré noir, biseau doré, rivets aux angles."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = grain(degrade(l, h, haut, bas), 6, 11)
    dessin = ImageDraw.Draw(image)
    clair, sombre = (OR_SOMBRE, OR_CLAIR) if enfoncee else (OR_CLAIR, OR_SOMBRE)
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, NUIT, NUIT), (2 * LOUPE, clair, sombre), (LOUPE, (0, 0, 0, 120), (255, 230, 160, 60))])
    for cx in (5 * LOUPE, l - 5 * LOUPE):
        for cy in (5 * LOUPE, h - 5 * LOUPE):
            dessin.ellipse((cx - LOUPE, cy - LOUPE, cx + LOUPE, cy + LOUPE), fill=OR_CLAIR)
    finir(arrondir(image, 3 * LOUPE), nom, (64, 32))


def onglet(nom, haut, bas, bord_clair, bord_sombre, filet=None):
    """Onglet : coins hauts arrondis, ouvert en bas, filet lumineux en haut s'il est actif."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = grain(degrade(l, h, haut, bas), 4, 23)
    dessin = ImageDraw.Draw(image)
    cadre(dessin, (0, 0, l - 1, h + 4 * LOUPE), [(LOUPE, NUIT, NUIT), (LOUPE, bord_clair, bord_sombre)])
    if filet:
        dessin.rectangle((3 * LOUPE, 2 * LOUPE, l - 3 * LOUPE, 3 * LOUPE), fill=filet)
    finir(arrondir(image, 4 * LOUPE, bas=False), nom, (64, 32))


def champ(nom, fond, ombre, bord_haut, bord_bas):
    """Champ creusé : fond sombre, ombre intérieure en haut à gauche, liseré."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = degrade(l, h, fond, tuple(min(255, c + 6) for c in fond))
    dessin = ImageDraw.Draw(image)
    x0, y0, x1, y1 = cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, bord_haut, bord_bas)])
    for i in range(2 * LOUPE):
        a = int(150 * (1 - i / (2 * LOUPE)))
        dessin.line([(x0 + i, y1), (x0 + i, y0 + i), (x1, y0 + i)], fill=ombre[:3] + (a,))
    finir(image, nom, (64, 32))


def case(nom, contour=NUIT, sombre=OR_SOMBRE, clair=OR_CLAIR, creux=(22, 16, 10, 255)):
    """Case à cocher : creux sombre aux angles doux, cerclé (d'or pour le grimoire)."""
    c = 32 * LOUPE
    image = Image.new('RGBA', (c, c), (0, 0, 0, 0))
    dessin = ImageDraw.Draw(image)
    dessin.rounded_rectangle((0, 0, c - 1, c - 1), radius=6 * LOUPE, fill=contour)
    dessin.rounded_rectangle((LOUPE, LOUPE, c - 1 - LOUPE, c - 1 - LOUPE), radius=5 * LOUPE, fill=sombre)
    dessin.rounded_rectangle((2 * LOUPE, 2 * LOUPE, c - 1 - 2 * LOUPE, c - 1 - 2 * LOUPE), radius=4 * LOUPE, fill=clair)
    dessin.rounded_rectangle((4 * LOUPE, 4 * LOUPE, c - 1 - 4 * LOUPE, c - 1 - 4 * LOUPE), radius=3 * LOUPE, fill=creux)
    finir(image, nom, (32, 32))


# Voile d'hiver (thème de Noël) : velours rouge, liseré d'or, givre blanc bleuté, neige, vert sapin
VIN = (36, 6, 10, 255)
GIVRE_SOMBRE, GIVRE_CLAIR, GIVRE_BLEU = (14, 26, 32, 255), (230, 243, 252, 255), (136, 174, 198, 255)
NEIGE_HAUT, NEIGE_BAS = (250, 252, 255), (184, 205, 226)


def velours(l, h, haut, bas, eclat):
    """Velours : dégradé vertical et reflet doux en travers, là où le poil accroche la lumière."""
    image = Image.new('RGBA', (l, h))
    dessin = ImageDraw.Draw(image)
    for y in range(h):
        t = y / max(1, h - 1)
        f = 1 + eclat * math.exp(-((t - 0.3) / 0.2) ** 2)
        dessin.line([(0, y), (l, y)], fill=tuple(min(255, int(c * f)) for c in melange(haut, bas, t)) + (255,))
    return image


def plaque_velours(nom, haut, bas, enfoncee=False):
    """Bouton du Voile d'hiver : velours rouge, liseré d'or, sans rivet ; plus sombre et sans reflet enfoncé."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = grain(velours(l, h, haut, bas, 0.06 if enfoncee else 0.3), 5, 47)
    dessin = ImageDraw.Draw(image, 'RGBA')
    clair, sombre = (OR_SOMBRE, OR_CLAIR) if enfoncee else (OR_CLAIR, OR_SOMBRE)
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, VIN, VIN), (2 * LOUPE, clair, sombre), (LOUPE, (0, 0, 0, 110), (255, 200, 190, 50))])
    finir(arrondir(image, 3 * LOUPE), nom, (64, 32))


def fond_noel(nom):
    """Fond du Voile d'hiver, posé en mosaïque : vert sapin marbré, fines aiguilles, quelques points de neige.
    Tout passe d'un bord à l'autre (positions prises modulo la taille) : aucun raccord visible. Il est vu à travers
    le voile de la fenêtre (environ 22 %) : seuls les points de neige se remarquent, à peine."""
    c = 128
    hasard = random.Random(47)
    image = Image.new('RGBA', (c, c))
    pixels = image.load()
    for y in range(c):
        for x in range(c):
            # Marbrure lente, de périodes entières : elle se raccorde aussi
            f = 1 + 0.07 * math.sin(2 * math.pi * (x + 2 * y) / c) + 0.05 * math.sin(2 * math.pi * (3 * x - y) / c + 1.3)
            pixels[x, y] = tuple(int(v * f) for v in (24, 54, 38)) + (255,)

    def poser(x, y, couleur, force):
        x, y = int(x) % c, int(y) % c
        pixels[x, y] = melange(pixels[x, y], couleur, force) + (255,)

    # Aiguilles : petits traits presque verticaux, penchés d'un côté ou de l'autre, plus clairs ou plus sombres
    for _ in range(460):
        x, y = hasard.uniform(0, c), hasard.uniform(0, c)
        angle = math.radians(90 + hasard.choice((-1, 1)) * hasard.uniform(18, 42))
        couleur, force = ((46, 94, 64), 0.4) if hasard.random() < 0.5 else ((10, 26, 19), 0.45)
        for i in range(hasard.randint(4, 8)):
            poser(x + i * math.cos(angle), y + i * math.sin(angle), couleur, force)
    grain(image, 3, 48)
    # Neige : neuf points, quelques-uns adoucis d'un halo d'un pixel
    for i in range(9):
        x, y, force = hasard.randrange(c), hasard.randrange(c), hasard.uniform(0.55, 0.95)
        poser(x, y, (226, 236, 242), force)
        if i % 3 == 0:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                poser(x + dx, y + dy, (226, 236, 242), force * 0.35)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, c, c))


def neige(image, haut, bas, debut, fin, arrondi=0.0, ombre=3.0):
    """Couche de neige entre deux contours (fonctions de x, en pixels de l'image finale), de « debut » à « fin » :
    blanche en haut, bleutée en bas, bouts arrondis, ombre douce dessous."""
    pixels = image.load()
    for X in range(int(debut * LOUPE), int(fin * LOUPE)):
        x = (X + 0.5) / LOUPE
        y_h, y_b = haut(x), bas(x)
        d = min(x - debut, fin - x)
        if d < arrondi:
            y_h = y_b - (y_b - y_h) * math.sqrt(max(0.0, 1 - ((arrondi - d) / arrondi) ** 2))
        for Y in range(max(0, int(y_h * LOUPE)), min(image.height, int((y_b + ombre) * LOUPE))):
            y = (Y + 0.5) / LOUPE
            if y < y_h:
                continue
            if y < y_b:
                t = (y - y_h) / max(0.01, y_b - y_h)
                pixels[X, Y] = melange(NEIGE_HAUT, NEIGE_BAS, t ** 1.6) + (255,)
            else:
                pixels[X, Y] = sur(pixels[X, Y], (0, 0, 0, int(110 * (1 - (y - y_b) / ombre))))


def boule(image, cx, cy, rayon=7.5):
    """Boule de Noël sous une rune d'angle : rouge profond, cerclée d'or, reflet discret en haut à gauche."""
    pixels = image.load()
    for Y in range(int((cy - rayon - 1) * LOUPE), int((cy + rayon + 1) * LOUPE)):
        for X in range(int((cx - rayon - 1) * LOUPE), int((cx + rayon + 1) * LOUPE)):
            x, y = (X + 0.5) / LOUPE - cx, (Y + 0.5) / LOUPE - cy
            d = math.hypot(x, y) / rayon
            if d > 1 or not (0 <= X < image.width and 0 <= Y < image.height):
                continue
            if d > 0.88:
                couleur = VIN
            elif d > 0.74:
                # Or éclairé en haut à gauche, plus sombre en bas à droite
                couleur = melange(OR_CLAIR, OR_SOMBRE, 0.5 + 0.5 * (x + y) / (math.hypot(x, y) * math.sqrt(2))) + (255,)
            else:
                couleur = melange((178, 40, 48), (80, 10, 16), min(1.0, math.hypot(x + 2, y + 2.5) / (rayon * 0.95))) + (255,)
                angle = math.degrees(math.atan2(y, x)) % 360
                if 0.46 < d < 0.62 and 200 < angle < 255:
                    couleur = sur(couleur, (255, 236, 236, 60))
            pixels[X, Y] = couleur


def cadre_noel(nom):
    """Bordure de fenêtre du Voile d'hiver (découpe 16 partout) : liseré givré sur les quatre bords, neige posée
    sur le bord haut (8 à 9 pixels, elle s'arrête avant le logo, posé à 11 pixels du haut), une boule rouge cerclée
    d'or dans chaque angle, sous la rune d'angle (centre à 8 pixels des bords). Le milieu reste transparent. Les
    bords s'étirent : la neige n'y fait que de longues ondulations, les détails sont dans les angles."""
    l, h = 128, 64
    image = Image.new('RGBA', (l * LOUPE, h * LOUPE), (0, 0, 0, 0))
    givre = [GIVRE_SOMBRE, GIVRE_CLAIR, (194, 219, 235, 255), GIVRE_BLEU, (18, 34, 38, 230), (0, 0, 0, 90)]
    cadre(ImageDraw.Draw(image, 'RGBA'), (0, 0, l * LOUPE - 1, h * LOUPE - 1), [(LOUPE, c, c) for c in givre])
    milieu = l - 32

    def bas(x):
        return 8 + 1.1 * math.sin(2 * math.pi * 2 * (x - 16) / milieu + 0.5) + 0.45 * math.sin(2 * math.pi * 5 * (x - 16) / milieu + 1.7)
    neige(image, lambda x: 1, bas, 1, l - 1)
    for cx in (8, l - 8):
        for cy in (8, h - 8):
            boule(image, cx, cy)
    finir(image, nom, (l, h), bords=True)


def temoin_noel(nom):
    """Cadre de la case témoin et du faux groupe (découpe 8, 14, 8, 8 ; débord 3, 5, 3, 3) : liseré givré à cheval
    sur le bord de la zone, neige posée sur le bord haut, plus épaisse dans les angles, bouts arrondis. La neige
    monte au plus de 5 pixels : le texte posé 7 pixels au-dessus de la case témoin garde son jour."""
    l, h = 128, 32
    image = Image.new('RGBA', (l * LOUPE, h * LOUPE), (0, 0, 0, 0))
    givre = [GIVRE_SOMBRE, GIVRE_CLAIR, GIVRE_BLEU, (0, 0, 0, 80)]
    cadre(ImageDraw.Draw(image, 'RGBA'), (2 * LOUPE, 4 * LOUPE, (l - 2) * LOUPE - 1, (h - 2) * LOUPE - 1), [(LOUPE, c, c) for c in givre])

    def haut(x):
        tas = 1.2 * math.exp(-((x - 6) / 3) ** 2) + 1.2 * math.exp(-((x - (l - 7)) / 3) ** 2)
        return 1.4 + 0.8 * math.sin(2 * math.pi * 1.5 * x / l + 0.4) + 0.35 * math.sin(2 * math.pi * 4 * x / l + 2.1) - tas

    def bas(x):
        return 5.9 + 0.5 * math.sin(2 * math.pi * 3 * x / l + 1.0)
    neige(image, haut, bas, 1, l - 1, arrondi=2.5, ombre=2.5)
    finir(image, nom, (l, h), bords=True)


def main():
    os.makedirs(os.path.join(ROOT, 'Media'), exist_ok=True)
    plaque_mmo('ThemeMMOPlaque', (88, 64, 38), (38, 26, 16))
    plaque_mmo('ThemeMMOPlaqueClic', (30, 21, 13), (62, 45, 27), enfoncee=True)
    onglet('ThemeMMOOnglet', (52, 38, 24), (26, 18, 11), OR_SOMBRE, (70, 48, 20, 255))
    onglet('ThemeMMOOngletActif', (104, 76, 44), (46, 32, 19), OR_CLAIR, OR_SOMBRE, filet=(255, 214, 120, 255))
    champ('ThemeMMOChamp', (14, 11, 8), (0, 0, 0, 255), (70, 50, 22, 255), (150, 108, 46, 255))
    case('ThemeMMOCase')
    onglet('ThemeClassiqueOnglet', (58, 58, 58), (24, 24, 24), (120, 120, 120, 255), (40, 40, 40, 255))
    onglet('ThemeClassiqueOngletActif', (92, 84, 66), (36, 34, 30), (170, 170, 170, 255), (60, 60, 60, 255), filet=(255, 209, 0, 255))
    champ('ThemeClassiqueChamp', (8, 8, 8), (0, 0, 0, 255), (44, 44, 44, 255), (128, 128, 128, 255))
    # Noël (Voile d'hiver)
    plaque_velours('ThemeNoelPlaque', (156, 30, 40), (82, 12, 20))
    plaque_velours('ThemeNoelPlaqueClic', (60, 10, 16), (104, 20, 28), enfoncee=True)
    onglet('ThemeNoelOnglet', (84, 22, 28), (40, 10, 14), (150, 104, 52, 255), (64, 24, 18, 255))
    onglet('ThemeNoelOngletActif', (150, 36, 44), (78, 16, 22), OR_CLAIR, OR_SOMBRE, filet=(255, 220, 140, 255))
    champ('ThemeNoelChamp', (10, 24, 18), (0, 0, 0, 255), (70, 100, 112, 255), (186, 216, 232, 255))
    case('ThemeNoelCase', GIVRE_SOMBRE, (96, 128, 144, 255), (206, 228, 240, 255), (12, 30, 22, 255))
    fond_noel('ThemeNoelFond')
    cadre_noel('ThemeNoelCadre')
    temoin_noel('ThemeNoelTemoin')


if __name__ == '__main__':
    main()
