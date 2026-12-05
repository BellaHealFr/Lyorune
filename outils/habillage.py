# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Dessine les images des thèmes de fenêtre (Media/Theme*.tga) : plaques, onglets, champs et cases.
#   pip install pillow
#   python outils/habillage.py
# Chaque image est découpée en 9 par le jeu (SetTextureSliceMargins, marge MARGE) : les bords gardent leur
# taille, le milieu s'étire. Les couleurs sont dans l'image (pas de teinte en jeu), tailles en puissances de 2.
#   MMORPG    : ThemeMMOPlaque, ThemeMMOPlaqueClic, ThemeMMOOnglet, ThemeMMOOngletActif, ThemeMMOChamp, ThemeMMOCase
#   Classique : ThemeClassiqueOnglet, ThemeClassiqueOngletActif, ThemeClassiqueChamp
#   Noël      : les six du MMORPG (ThemeNoelPlaque...) ; forêt, cadre et guirlande sont des images du jeu.
#   Druide    : les six, plus ThemeDruideFond (mosaïque) et ThemeDruideTemoin (case témoin découpée 20 partout,
#               débord 4, UI.skins.DRUID). Le cadre de fenêtre des thèmes de classe est celui des talents du jeu.
#   Chaman    : les six, plus Fond et Temoin (case témoin découpée 8 partout, débord 3, UI.skins.SHAMAN).
#   Prêtre    : les six, plus Fond et Temoin (case témoin découpée 12 partout, débord 4, UI.skins.PRIEST). Fond et
#               case témoin en gris neutres, à teindre en jeu : blanc-or pour la Lumière, mauve pour l'Ombre.
#   Ombre     : six seulement (ThemeOmbrePlaque, PlaqueClic, Onglet, OngletActif, Champ, Case) ; fond et case
#               témoin du prêtre, teints de mauve (UI.skins.SHADOW).
#   Paladin   : les six, plus Fond et Temoin (case témoin découpée 12 partout, débord 4, UI.skins.PALADIN).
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


# Voile d'hiver (thème de Noël) : velours rouge, liseré d'or, givre
VIN = (36, 6, 10, 255)
GIVRE_SOMBRE = (14, 26, 32, 255)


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


# Outils communs aux thèmes de classe
def bruit(c, nx, ny, graine):
    """Bruit doux qui se raccorde d'un bord à l'autre (grille de nx sur ny points, reprise modulo) : valeurs de 0 à 1.
    nx petit et ny grand donnent des fibres verticales, l'inverse des fibres horizontales."""
    hasard = random.Random(graine)
    grille = [[hasard.random() for _ in range(nx)] for _ in range(ny)]

    def lisse(t):
        return t * t * (3 - 2 * t)
    valeurs = []
    for y in range(c):
        gy = y * ny / c
        j0, ty = int(gy) % ny, lisse(gy - int(gy))
        j1, ligne = (j0 + 1) % ny, []
        for x in range(c):
            gx = x * nx / c
            i0, tx = int(gx) % nx, lisse(gx - int(gx))
            i1 = (i0 + 1) % nx
            haut = grille[j0][i0] + (grille[j0][i1] - grille[j0][i0]) * tx
            bas = grille[j1][i0] + (grille[j1][i1] - grille[j1][i0]) * tx
            ligne.append(haut + (bas - haut) * ty)
        valeurs.append(ligne)
    return valeurs


def profil(couches, d):
    """Couleur d'un bord à la distance d (pixels de l'image finale) : couches = liste de (épaisseur, couleur ou
    fonction de la distance dans la couche). Hors des couches : transparent."""
    for epaisseur, couleur in couches:
        if d < epaisseur:
            return couleur(d) if callable(couleur) else couleur
        d -= epaisseur
    return (0, 0, 0, 0)


def bordure(l, h, couches, d0=0.0):
    """Bordure en couches dessinée pixel par pixel (en grand) : chaque pixel prend la couleur de sa distance au bord
    le plus proche, moins d0 ; les angles sont coupés en biais. Les bords ne changent pas le long de leur côté :
    l'étirement de la découpe en 9 ne les déforme pas."""
    image = Image.new('RGBA', (l * LOUPE, h * LOUPE), (0, 0, 0, 0))
    pixels = image.load()
    for Y in range(h * LOUPE):
        y = (Y + 0.5) / LOUPE
        for X in range(l * LOUPE):
            x = (X + 0.5) / LOUPE
            d = min(x, y, l - x, h - y) - d0
            if d >= 0:
                pixels[X, Y] = profil(couches, d)
    return image


def galet(image, cx, cy, rx, ry, couleur, graine, rotation=0.0, contour=(20, 17, 13), relief=0.24, bosses=0.07):
    """Forme ronde et irrégulière (nœud de bois, pierre) en relief : éclairée en haut à gauche, contour sombre,
    grain léger. Rayon modulé par l'angle (bosses) : aucune forme n'est un cercle parfait."""
    hasard = random.Random(graine)
    phases = [hasard.uniform(0, 2 * math.pi) for _ in range(3)]
    pixels = image.load()
    cos_r, sin_r = math.cos(math.radians(rotation)), math.sin(math.radians(rotation))
    grand = max(rx, ry) * (1 + 2 * bosses) + 1
    for Y in range(int((cy - grand) * LOUPE), int((cy + grand) * LOUPE) + 1):
        for X in range(int((cx - grand) * LOUPE), int((cx + grand) * LOUPE) + 1):
            if not (0 <= X < image.width and 0 <= Y < image.height):
                continue
            x, y = (X + 0.5) / LOUPE - cx, (Y + 0.5) / LOUPE - cy
            u, v = x * cos_r + y * sin_r, -x * sin_r + y * cos_r
            angle = math.atan2(v / ry, u / rx)
            forme = 1 + bosses * (math.sin(3 * angle + phases[0]) + 0.6 * math.sin(5 * angle + phases[1]))
            s = math.hypot(u / rx, v / ry) / forme
            if s > 1:
                continue
            if s > 0.86:
                pixels[X, Y] = contour + (255,)
                continue
            r = math.hypot(x, y) or 1
            f = 1 + relief * (-(x + y) / (r * math.sqrt(2))) * min(1.0, s * 1.6) - 0.18 * s ** 3
            f += hasard.uniform(-0.035, 0.035)
            pixels[X, Y] = tuple(max(0, min(255, int(c * f))) for c in couleur) + (255,)


# Songe d'émeraude (thème du druide) : écorce, mousse, bois sombre et bronze clair ; aucun éclat
ECORCE_NUIT, ECORCE_CLAIRE, ECORCE_SOMBRE = (20, 15, 9), (124, 98, 62), (62, 47, 29)
BRONZE_CLAIR, BRONZE_SOMBRE, MOUSSE = (186, 150, 94, 255), (88, 64, 36, 255), (86, 120, 54)


def fibres(image, force, graine):
    """Grain de bois : traits horizontaux (chaque ligne un peu plus claire ou plus sombre), puis grain léger. Les
    traits suivent l'étirement des plaques, qui se fait en largeur."""
    hasard = random.Random(graine)
    pixels, decalage = image.load(), 0.0
    for y in range(image.height):
        decalage = 0.7 * decalage + hasard.uniform(-force, force)
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            d = int(decalage + 0.5)
            pixels[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)), a)
    return grain(image, max(1, force // 2), graine + 1)


def plaque_bois(nom, haut, bas, enfoncee=False):
    """Bouton du druide : bois vert forêt au grain léger, liseré de bronze clair, sans rivet."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = fibres(degrade(l, h, haut, bas), 7, 61)
    dessin = ImageDraw.Draw(image, 'RGBA')
    clair, sombre = (BRONZE_SOMBRE, BRONZE_CLAIR) if enfoncee else (BRONZE_CLAIR, BRONZE_SOMBRE)
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, ECORCE_NUIT + (255,), ECORCE_NUIT + (255,)), (2 * LOUPE, clair, sombre),
                                         (LOUPE, (0, 0, 0, 110), (220, 255, 190, 40))])
    finir(arrondir(image, 3 * LOUPE), nom, (64, 32))


def fond_druide(nom):
    """Fond du druide, posé en mosaïque : écorce brun-vert à sillons verticaux qui ondulent, plaques fendues en
    travers, mousse au creux des sillons. Tout se raccorde (périodes entières, bruit repris modulo). Vu à travers
    le voile de la fenêtre (environ 22 %) : une matière, jamais un dessin qui gêne la lecture."""
    c, n = 128, 6
    fibre, plaque, mousse = bruit(c, 32, 4, 71), bruit(c, 8, 8, 72), bruit(c, 4, 4, 73)
    derive = bruit(c, 8, 6, 75)
    hasard = random.Random(76)
    # Chaque crête a ses propres fentes : nombre par tuile et décalage, pour qu'elles ne s'alignent jamais
    fentes = [(hasard.randint(2, 4), hasard.uniform(0, c)) for _ in range(n)]
    image = Image.new('RGBA', (c, c))
    pixels = image.load()
    for y in range(c):
        ondule = 1.0 * math.sin(2 * math.pi * y / c + 0.7) + 0.6 * math.sin(2 * math.pi * 3 * y / c + 2.0)
        for x in range(c):
            # Six sillons par tuile, déportés par un bruit lent (jamais deux pareils), plus ou moins larges
            u = ((x + ondule + 12 * (derive[y][x] - 0.5) + 3 * fibre[y][x]) * n / c) % n
            k, bord = int(u) % n, min(u % 1, 1 - u % 1)  # crête k, distance au sillon le plus proche
            sillon = max(0.0, 1 - bord / (0.08 + 0.14 * plaque[y][x]))
            # Fentes en travers de la crête, à son rythme
            compte, decale = fentes[k]
            fente = max(0.0, 1 - abs(((y + decale + 5 * plaque[y][x]) * compte / c) % 1 - 0.5) / 0.035) * (bord > 0.2)
            t = 0.35 + 0.5 * fibre[y][x]
            couleur = melange(ECORCE_CLAIRE, ECORCE_SOMBRE, t)
            couleur = melange(couleur, (26, 21, 14), max(sillon ** 1.5, 0.5 * fente))
            # Mousse au creux des sillons, là où le bruit lent le veut
            m = max(0.0, (mousse[y][x] - 0.45) / 0.55) * sillon
            couleur = melange(couleur, MOUSSE, min(0.75, 1.6 * m))
            pixels[x, y] = tuple(int(v * 0.62) for v in couleur) + (255,)
    grain(image, 3, 74)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, c, c))


def ronce(dessin, coin, depart, fin, vrille, graine, rayon=13.0):
    """Fine ronce posée en travers d'un angle : tige brun rouge en arc (centre à 1 pixel du coin), épines vers le
    dehors et le dedans à tour de rôle, deux feuilles, une vrille au bout. coin(x, y) passe des coordonnées de
    l'angle haut gauche à celles de l'angle voulu (pixels de l'image finale)."""
    hasard = random.Random(graine)

    def point(t, r=rayon):
        return coin(1 + r * math.cos(t), 1 + r * math.sin(t))

    def grand(p):
        return (p[0] * LOUPE, p[1] * LOUPE)
    pas = [depart + (fin - depart) * i / 48 for i in range(49)]
    dessin.line([grand(point(t)) for t in pas], fill=(92, 50, 38, 255), width=int(1.5 * LOUPE), joint='curve')
    dessin.line([grand(point(t, rayon - 0.35)) for t in pas], fill=(176, 124, 94, 220), width=max(1, int(0.45 * LOUPE)))
    # Épines : petits triangles, la pointe hors de la tige
    for i, t in enumerate(pas[4:-4:6]):
        sens = 1 if i % 2 == 0 else -1
        base1, base2 = point(t - 0.045), point(t + 0.045)
        pointe = point(t + 0.025 * sens, rayon + sens * (2.0 + hasard.uniform(0, 0.4)))
        dessin.polygon([grand(base1), grand(pointe), grand(base2)], fill=(200, 150, 112, 255))
    # Deux feuilles en amande, l'une vers l'angle, l'autre vers la zone ; nervure sombre
    for t, vers in (((depart + fin) / 2 + 0.16, -1), ((depart + fin) / 2 - 0.3, 1)):
        attache, bout = point(t, rayon), point(t + 0.12 * vers, rayon + vers * 4.6)
        milieu = ((attache[0] + bout[0]) / 2, (attache[1] + bout[1]) / 2)
        nx, ny = bout[1] - attache[1], attache[0] - bout[0]
        n = math.hypot(nx, ny) or 1
        cotes = [(milieu[0] + s * 1.3 * nx / n, milieu[1] + s * 1.3 * ny / n) for s in (1, -1)]
        dessin.polygon([grand(attache), grand(cotes[0]), grand(bout), grand(cotes[1])], fill=(110, 168, 74, 255))
        dessin.line([grand(attache), grand(bout)], fill=(48, 82, 32, 255), width=max(1, int(0.4 * LOUPE)))
    # Vrille : spirale qui se resserre au bout de la tige, dans son prolongement (centre côté angle)
    b = fin if vrille > 0 else depart
    cx, cy = 1 + (rayon - 2.4) * math.cos(b), 1 + (rayon - 2.4) * math.sin(b)
    spirale = []
    for i in range(30):
        a, r = b + vrille * 4.4 * i / 29, 2.4 * (1 - 0.75 * i / 29)
        spirale.append(grand(coin(cx + r * math.cos(a), cy + r * math.sin(a))))
    dessin.line(spirale, fill=(92, 50, 38, 255), width=max(1, int(0.8 * LOUPE)), joint='curve')


def temoin_druide(nom):
    """Cadre de la case témoin et du faux groupe du druide (découpe 20 partout, débord 4) : liseré d'écorce à
    cheval sur le bord de la zone ; fines ronces dans les angles, sauf en haut à droite, laissé à l'emblème de la
    classe (posé à cheval sur cet angle). Les ronces montent au plus de 3 pixels au-dessus de la zone."""
    l, h = 64, 64  # bords sans motif : la largeur ne sert à rien
    couches = [(1, ECORCE_NUIT + (255,)), (1, ECORCE_CLAIRE + (255,)), (1, ECORCE_SOMBRE + (255,)), (1, (0, 0, 0, 80))]
    image = bordure(l, h, couches, d0=3)
    dessin = ImageDraw.Draw(image, 'RGBA')
    ronce(dessin, lambda x, y: (x, y), 0.08, 1.49, 1, 91)                 # haut gauche
    ronce(dessin, lambda x, y: (x, h - y), 0.08, 1.49, -1, 92)            # bas gauche
    ronce(dessin, lambda x, y: (l - x, h - y), 0.1, 1.47, 1, 93)          # bas droit
    finir(image, nom, (l, h), bords=True)


# Les Quatre Éléments (thème du chaman) : bois, pierre brute, et l'eau pour seul accent lumineux
PIERRE_NUIT, PIERRE_CLAIRE, PIERRE_SOMBRE = (18, 16, 14), (150, 142, 128), (66, 61, 55)
EAU, EAU_SOMBRE = (88, 168, 224, 255), (36, 88, 136, 255)


def plaque_pierre(nom, haut, bas, enfoncee=False):
    """Bouton du chaman : pierre brute grenue, biseau, filet bleu eau à l'intérieur du liseré."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = grain(degrade(l, h, haut, bas), 8, 101)
    dessin = ImageDraw.Draw(image, 'RGBA')
    clair, sombre = (PIERRE_SOMBRE + (255,), PIERRE_CLAIRE + (255,)) if enfoncee else (PIERRE_CLAIRE + (255,), PIERRE_SOMBRE + (255,))
    filet = (EAU_SOMBRE, EAU) if enfoncee else (EAU, EAU_SOMBRE)
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, PIERRE_NUIT + (255,), PIERRE_NUIT + (255,)), (LOUPE, clair, sombre),
                                         (LOUPE,) + filet, (LOUPE, (0, 0, 0, 110), (255, 255, 255, 36))])
    finir(arrondir(image, 2 * LOUPE), nom, (64, 32))


def fond_chaman(nom):
    """Fond du chaman, posé en mosaïque : dalles de pierre brute aux bords arrondis, quelques dalles de bois veiné,
    joints où l'eau affleure (bleu profond, seul accent). Les distances sont prises d'un bord à l'autre : aucun
    raccord. Vu à travers le voile de la fenêtre (environ 22 %)."""
    c = 128
    hasard = random.Random(111)
    germes = [(hasard.uniform(0, c), hasard.uniform(0, c)) for _ in range(13)]
    teintes = [hasard.choice(((96, 92, 86), (104, 96, 84), (88, 86, 84), (100, 90, 76))) for _ in germes]
    bois = {2: 0.4, 7: 2.0, 11: 1.1}  # dalle : sens des veines
    pierre = bruit(c, 16, 16, 112)
    image = Image.new('RGBA', (c, c))
    pixels = image.load()

    def ecart(a, b):
        d = (a - b) % c
        return d - c if d > c / 2 else d
    for y in range(c):
        for x in range(c):
            distances = sorted((math.hypot(ecart(x, gx), ecart(y, gy)), i) for i, (gx, gy) in enumerate(germes))
            (d1, i), (d2, _) = distances[0], distances[1]
            joint = d2 - d1
            rx, ry = ecart(x, germes[i][0]), ecart(y, germes[i][1])
            if joint < 1.6:
                # Joint : l'eau au fond, plus claire au milieu
                pixels[x, y] = melange((14, 26, 40), (30, 62, 98), max(0.0, 1 - joint / 0.9)) + (255,)
                continue
            couleur = teintes[i]
            if i in bois:
                a = bois[i]
                veine = math.sin(2 * math.pi * (rx * math.cos(a) + ry * math.sin(a)) / 3.4 + 3 * pierre[y][x])
                couleur = melange((98, 70, 44), (60, 42, 26), 0.5 + 0.4 * veine)
            # Bords de dalle arrondis : clairs face à la lumière (haut gauche), sombres à l'opposé
            r = math.hypot(rx, ry) or 1
            bord = 1 - min(1.0, (joint - 1.6) / 5)
            f = 1 + 0.16 * bord * (-(rx + ry) / (r * math.sqrt(2))) - 0.12 * bord + 0.12 * (pierre[y][x] - 0.5)
            pixels[x, y] = tuple(max(0, min(255, int(v * f * 0.6))) for v in couleur) + (255,)
    grain(image, 4, 113)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, c, c))


def temoin_chaman(nom):
    """Cadre de la case témoin et du faux groupe du chaman (découpe 8 partout, débord 3) : liseré de pierre à
    cheval sur le bord de la zone, d'une teinte discrète par bord : l'air en haut (gris clair), la terre en bas
    (ocre), l'eau à gauche (bleu), le feu à droite (braise). Angles coupés en biais, sans dessin : l'emblème de la
    classe est posé à cheval sur l'angle haut droit."""
    l, h = 128, 32
    elements = {'haut': (196, 202, 210), 'bas': (176, 128, 66), 'gauche': (80, 152, 212), 'droite': (212, 98, 48)}
    gris = (118, 112, 102)
    image = Image.new('RGBA', (l * LOUPE, h * LOUPE), (0, 0, 0, 0))
    pixels = image.load()
    for Y in range(h * LOUPE):
        y = (Y + 0.5) / LOUPE
        for X in range(l * LOUPE):
            x = (X + 0.5) / LOUPE
            d, cote = min((y, 'haut'), (h - y, 'bas'), (x, 'gauche'), (l - x, 'droite'))
            teinte = melange(gris, elements[cote], 0.62)
            pixels[X, Y] = profil([(2, (0, 0, 0, 0)), (1, PIERRE_NUIT + (255,)), (1, teinte + (255,)),
                                   (1, tuple(int(c * 0.62) for c in teinte) + (255,)), (1, (0, 0, 0, 80))], d)
    finir(image, nom, (l, h), bords=True)


# Lumière et Ombre (thème du prêtre et de sa variante Ombre) : nacre sombre, plomb et verre de vitrail, or pâle.
# Le fond, le cadre et la case témoin sont en gris neutres, teints en jeu (blanc-or pour la Lumière, mauve pour
# l'Ombre) : l'Ombre les reprend et n'a à elle que ses plaques, ses onglets, son champ et sa case.
PLOMB, VERRE = (22, 22, 24), (232, 232, 232)
OR_PALE, OR_PALE_SOMBRE = (236, 210, 146, 255), (126, 100, 54, 255)
ARGENT, ARGENT_SOMBRE = (200, 190, 226, 255), (78, 64, 104, 255)


def nacre(l, h, haut, bas, eclat, graine, moire=7):
    """Nacre sombre : dégradé et reflet du velours, plus des moires irisées en bandes obliques (rose, vert et bleu
    à tour de rôle, très peu saturés). Quand la plaque s'étire en largeur, les bandes s'aplatissent : elles restent
    des moires."""
    image = velours(l, h, haut, bas, eclat)
    pixels = image.load()
    phase = random.Random(graine).uniform(0, 2 * math.pi)
    for y in range(h):
        onde = 0.9 * math.sin(2 * math.pi * 1.3 * y / h + phase)
        for x in range(l):
            m = 2 * math.pi * 1.7 * (x + 1.8 * y) / l + onde
            r, g, b, a = pixels[x, y]
            pixels[x, y] = (max(0, min(255, int(r + moire * math.sin(m)))), max(0, min(255, int(g + moire * math.sin(m + 2.09)))),
                            max(0, min(255, int(b + moire * math.sin(m + 4.19)))), a)
    return grain(image, 3, graine + 1)


def plaque_nacre(nom, haut, bas, clair, sombre, nuit, graine, enfoncee=False):
    """Bouton du prêtre (liseré or pâle) et de l'Ombre (liseré d'argent mauve) : nacre sombre, liseré fin d'un seul
    pixel, sans rivet ; enfoncé : plus sombre, sans reflet, liseré inversé."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = nacre(l, h, haut, bas, 0.06 if enfoncee else 0.22, graine)
    dessin = ImageDraw.Draw(image, 'RGBA')
    if enfoncee:
        clair, sombre = sombre, clair
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, nuit, nuit), (LOUPE, clair, sombre), (LOUPE, (0, 0, 0, 120), (255, 255, 255, 40))])
    finir(arrondir(image, 3 * LOUPE), nom, (64, 32))


def fond_pretre(nom):
    """Fond du prêtre et de l'Ombre, posé en mosaïque et teint en jeu : filigrane de vitrail en losanges (plomb
    sombre, reflet fin du côté de la lumière, en haut), verres d'un gris à peine différent l'un de l'autre, d'une
    nuance irisée très faible, voilés d'un nuage lent. Losanges de 64 pixels, deux par tuile dans chaque sens :
    aucun raccord. Vu à travers le voile de la fenêtre (environ 22 %) : un filigrane, à peine."""
    c, p = 128, 64
    hasard = random.Random(131)
    verres = [[hasard.uniform(0.86, 1.0) for _ in range(2)] for _ in range(2)]
    irise = ((1.0, 1.0, 1.0), (1.03, 0.98, 0.97), (0.97, 1.02, 0.99), (0.97, 0.99, 1.03))
    nuances = [[hasard.choice(irise) for _ in range(2)] for _ in range(2)]
    nuage = bruit(c, 4, 4, 132)
    image = Image.new('RGBA', (c, c))
    pixels = image.load()
    demi = 0.9  # demi-largeur du plomb
    for y in range(c):
        for x in range(c):
            u, v = x + y + 1.0, x - y + c  # centres des pixels ; v toujours positif
            du, dv = u % p, v % p
            # Distance (perpendiculaire) au plomb le plus proche de chaque famille, et côté éclairé (le haut)
            eu, ev = min(du, p - du) / math.sqrt(2), min(dv, p - dv) / math.sqrt(2)
            haut_u, haut_v = du > p / 2, dv < p / 2
            i, j = int(u // p) % 2, int(v // p) % 2
            f = verres[i][j] * (0.94 + 0.12 * nuage[y][x])
            couleur = tuple(78 * f * k for k in nuances[i][j])
            for e, haut in ((eu, haut_u), (ev, haut_v)):
                plomb = max(0.0, min(1.0, demi + 0.5 - e))
                reflet = max(0.0, min(1.0, demi + 1.5 - e)) - plomb if haut else 0.0
                couleur = melange(couleur, (104, 104, 106), 0.3 * reflet)
                couleur = melange(couleur, (40, 40, 42), 0.8 * plomb)
            pixels[x, y] = tuple(int(v + 0.5) for v in couleur) + (255,)
    grain(image, 2, 133)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, c, c))


def quadrilobe(image, cx, cy, rayon=2.0):
    """Petit quadrilobe de vitrail (quatre lobes de verre cerclés de plomb, cœur de plomb), posé sur un angle."""
    pixels = image.load()
    centres = [(cx + rayon * dx, cy + rayon * dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
    grand = 2 * rayon + 1.2
    for Y in range(int((cy - grand) * LOUPE), int((cy + grand) * LOUPE) + 1):
        for X in range(int((cx - grand) * LOUPE), int((cx + grand) * LOUPE) + 1):
            if not (0 <= X < image.width and 0 <= Y < image.height):
                continue
            x, y = (X + 0.5) / LOUPE, (Y + 0.5) / LOUPE
            d = min(math.hypot(x - a, y - b) for a, b in centres) / rayon
            if d > 1.38:
                continue
            if d > 1.0 or math.hypot(x - cx, y - cy) < 0.7:
                pixels[X, Y] = PLOMB + (255,)
            else:
                lumiere = -((x - cx) + (y - cy)) / (2 * rayon)
                pixels[X, Y] = tuple(min(255, int(c * (0.9 + 0.12 * lumiere))) for c in VERRE) + (255,)


def temoin_pretre(nom):
    """Cadre de la case témoin et du faux groupe du prêtre et de l'Ombre, teint en jeu (découpe 12 partout, débord
    4) : halo doux qui s'éteint vers le dehors, filet de vitrail (plomb, verre, plomb) à cheval sur le bord de la
    zone, ombre légère au dedans ; un petit quadrilobe de verre sur trois angles, le haut droit laissé à l'emblème
    de la classe. Le halo et les quadrilobes montent au plus de 4 pixels au-dessus de la zone."""
    l, h = 64, 32  # bords sans motif : la largeur ne sert à rien
    couches = [(3, lambda d: VERRE + (int(110 * (d / 3) ** 2),)), (1, PLOMB + (255,)),
               (1, lambda d: melange((176, 176, 178), VERRE, 0.6) + (255,)), (1, PLOMB + (255,)), (1, (0, 0, 0, 80))]
    image = bordure(l, h, couches)
    for cx, cy in ((4.8, 4.8), (4.8, h - 4.8), (l - 4.8, h - 4.8)):
        quadrilobe(image, cx, cy)
    finir(image, nom, (l, h), bords=True)


# Lumière incarnée (thème du paladin) : or martelé, bronze sombre, fer et acier bleuté
FER = (16, 17, 21)
ACIER_CLAIR, ACIER_SOMBRE = (150, 172, 198, 255), (48, 58, 74, 255)
OR_CHAUD, OR_CHAUD_SOMBRE = (240, 198, 104), (116, 80, 30)


def martele(l, h, cellule, graine, relief, tuile=False, etire=1.0):
    """Coups de marteau : facteur de lumière par pixel, autour de 1. Chaque coup est un creux (cellule de Voronoï) :
    son flanc bas droit, tourné vers la lumière (en haut à gauche), est plus clair, l'autre plus sombre ; l'arête
    entre deux coups accroche un peu la lumière. tuile : distances prises d'un bord à l'autre (mosaïque sans
    raccord) ; etire : coups plus étroits en largeur (ceux d'une plaque s'élargissent quand elle s'étire)."""
    hasard = random.Random(graine)
    germes = [(hasard.uniform(0, l), hasard.uniform(0, h)) for _ in range(max(4, int(l * h / cellule ** 2)))]

    def ecart(a, b, c):
        d = a - b
        if tuile:
            d = (d + c / 2) % c - c / 2
        return d
    facteurs = []
    for y in range(h):
        ligne = []
        for x in range(l):
            proches = sorted((math.hypot(etire * ecart(x, gx, l), ecart(y, gy, h)), gx, gy) for gx, gy in germes)[:2]
            (d1, gx, gy), (d2, _, _) = proches
            rx, ry = etire * ecart(x, gx, l), ecart(y, gy, h)
            s = d1 / max(0.001, (d1 + d2) / 2)  # 0 au fond du coup, 1 sur l'arête
            f = 1 + relief * s * (rx + ry) / ((d1 or 1) * math.sqrt(2))
            if d2 - d1 < 0.12 * cellule:
                f += 0.4 * relief
            ligne.append(f)
        facteurs.append(ligne)
    return facteurs


def eclairer(image, facteurs):
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            r, g, b, a = pixels[x, y]
            f = facteurs[y][x]
            pixels[x, y] = (max(0, min(255, int(r * f))), max(0, min(255, int(g * f))), max(0, min(255, int(b * f))), a)
    return image


def plaque_or(nom, haut, bas, enfoncee=False):
    """Bouton du paladin : or martelé (coups fins, plus étroits en largeur), liseré d'acier bleuté sur un filet de
    fer, sans rivet (les rivets dorés sont au grimoire de MMORPG) ; enfoncé : plus sombre, coups moins marqués,
    liseré inversé."""
    l, h = 64 * LOUPE, 32 * LOUPE
    image = eclairer(degrade(l, h, haut, bas), martele(l, h, 7 * LOUPE, 161, 0.05 if enfoncee else 0.11, etire=1.5))
    grain(image, 4, 162)
    dessin = ImageDraw.Draw(image, 'RGBA')
    clair, sombre = (ACIER_SOMBRE, ACIER_CLAIR) if enfoncee else (ACIER_CLAIR, ACIER_SOMBRE)
    cadre(dessin, (0, 0, l - 1, h - 1), [(LOUPE, FER + (255,), FER + (255,)), (2 * LOUPE, clair, sombre),
                                         (LOUPE, (0, 0, 0, 110), (255, 230, 160, 50))])
    finir(arrondir(image, 2 * LOUPE), nom, (64, 32))


def fond_paladin(nom):
    """Fond du paladin, posé en mosaïque : bronze sombre martelé (coups ronds de tailles diverses, l'arête entre deux
    coups accroche la lumière), patine lente. Distances prises d'un bord à l'autre : aucun raccord. Vu à travers le
    voile de la fenêtre (environ 22 %)."""
    c = 128
    image = Image.new('RGBA', (c, c))
    pixels = image.load()
    patine = bruit(c, 4, 4, 172)
    for y in range(c):
        for x in range(c):
            pixels[x, y] = melange((118, 86, 50), (92, 70, 48), patine[y][x]) + (255,)
    eclairer(image, martele(c, c, 13, 171, 0.2, tuile=True))
    for y in range(c):
        for x in range(c):
            pixels[x, y] = tuple(int(v * 0.6) for v in pixels[x, y][:3]) + (255,)
    grain(image, 3, 173)
    image.save(os.path.join(ROOT, 'Media', nom + '.tga'))
    print('Media/%s.tga : %d x %d' % (nom, c, c))


def piece(image, masque, couleur, clair, sombre, biseau=1.0):
    """Pose une pièce de métal plate (dessinée en grand par son masque) : contour de fer d'un pixel, biseau clair en
    haut à gauche, sombre en bas à droite."""
    m, p = masque.load(), image.load()
    b, l, h = int(biseau * LOUPE), image.width, image.height

    def dedans(X, Y):
        return 0 <= X < l and 0 <= Y < h and m[X, Y] > 0
    for Y in range(h):
        for X in range(l):
            if not m[X, Y]:
                continue
            if not all(dedans(X + dx, Y + dy) for dx, dy in ((LOUPE, 0), (-LOUPE, 0), (0, LOUPE), (0, -LOUPE))):
                p[X, Y] = FER + (255,)
            elif not dedans(X - b, Y - b):
                p[X, Y] = clair
            elif not dedans(X + b, Y + b):
                p[X, Y] = sombre
            else:
                p[X, Y] = couleur


def temoin_paladin(nom):
    """Cadre de la case témoin et du faux groupe du paladin (découpe 12 partout, débord 4) : filet de fer et d'or à
    cheval sur le bord de la zone ; trois angles sertis (losange d'or qui tient une pierre bleu acier), le haut
    droit laissé à l'emblème de la classe. Les sertis montent au plus de 4 pixels au-dessus de la zone."""
    l, h = 64, 32  # bords sans motif : la largeur ne sert à rien
    couches = [(1, FER + (255,)), (1, OR_CHAUD + (255,)), (1, OR_CHAUD_SOMBRE + (255,)), (1, (0, 0, 0, 80))]
    image = bordure(l, h, couches, d0=3)
    masque = Image.new('L', image.size, 0)
    dessin = ImageDraw.Draw(masque)
    angles = ((5, 5), (5, h - 5), (l - 5, h - 5))
    for cx, cy in angles:
        r = 4.8
        dessin.polygon([((cx + dx) * LOUPE, (cy + dy) * LOUPE) for dx, dy in ((0, -r), (r, 0), (0, r), (-r, 0))], fill=255)
    piece(image, masque, OR_CHAUD + (255,), (255, 236, 170, 255), OR_CHAUD_SOMBRE + (255,), biseau=0.8)
    for n, (cx, cy) in enumerate(angles):
        galet(image, cx, cy, 2.4, 2.4, (92, 132, 186), 200 + n, contour=(20, 26, 40), relief=0.45, bosses=0.0)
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
    # Druide (Songe d'émeraude)
    plaque_bois('ThemeDruidePlaque', (60, 92, 48), (28, 46, 24))
    plaque_bois('ThemeDruidePlaqueClic', (22, 36, 19), (44, 68, 36), enfoncee=True)
    onglet('ThemeDruideOnglet', (44, 58, 32), (22, 30, 17), (122, 98, 62, 255), (52, 40, 24, 255))
    onglet('ThemeDruideOngletActif', (70, 102, 52), (34, 52, 26), BRONZE_CLAIR, BRONZE_SOMBRE, filet=(170, 232, 130, 255))
    champ('ThemeDruideChamp', (14, 17, 10), (0, 0, 0, 255), (52, 60, 34, 255), (128, 146, 92, 255))
    case('ThemeDruideCase', (14, 16, 9, 255), BRONZE_SOMBRE, BRONZE_CLAIR, (16, 22, 12, 255))
    fond_druide('ThemeDruideFond')
    temoin_druide('ThemeDruideTemoin')
    # Chaman (Les Quatre Éléments)
    plaque_pierre('ThemeChamanPlaque', (90, 84, 76), (52, 48, 44))
    plaque_pierre('ThemeChamanPlaqueClic', (40, 37, 34), (66, 61, 56), enfoncee=True)
    onglet('ThemeChamanOnglet', (62, 58, 54), (32, 30, 28), (120, 112, 100, 255), (50, 46, 42, 255))
    onglet('ThemeChamanOngletActif', (96, 90, 82), (48, 44, 40), PIERRE_CLAIRE + (255,), (70, 64, 58, 255), filet=(110, 190, 240, 255))
    champ('ThemeChamanChamp', (14, 14, 15), (0, 0, 0, 255), (50, 48, 46, 255), (126, 120, 110, 255))
    case('ThemeChamanCase', PIERRE_NUIT + (255,), (60, 56, 52, 255), (100, 166, 214, 255), (18, 18, 20, 255))
    fond_chaman('ThemeChamanFond')
    temoin_chaman('ThemeChamanTemoin')
    # Prêtre (Lumière et Ombre) : fond, cadre et case témoin teints en jeu, repris par l'Ombre
    plaque_nacre('ThemePretrePlaque', (88, 86, 94), (38, 38, 44), OR_PALE, OR_PALE_SOMBRE, (12, 12, 14, 255), 141)
    plaque_nacre('ThemePretrePlaqueClic', (32, 32, 37), (56, 55, 61), OR_PALE, OR_PALE_SOMBRE, (12, 12, 14, 255), 141, enfoncee=True)
    onglet('ThemePretreOnglet', (58, 57, 62), (28, 28, 32), (150, 140, 112, 255), (52, 50, 46, 255))
    onglet('ThemePretreOngletActif', (96, 94, 102), (44, 44, 50), OR_PALE, OR_PALE_SOMBRE, filet=(255, 240, 190, 255))
    champ('ThemePretreChamp', (14, 14, 16), (0, 0, 0, 255), (52, 50, 46, 255), (150, 142, 120, 255))
    case('ThemePretreCase', (12, 12, 14, 255), OR_PALE_SOMBRE, OR_PALE, (18, 18, 20, 255))
    fond_pretre('ThemePretreFond')
    temoin_pretre('ThemePretreTemoin')
    # Ombre : ses plaques, onglets, champ et case ; le reste est celui du prêtre, teint de mauve
    plaque_nacre('ThemeOmbrePlaque', (70, 52, 96), (32, 22, 48), ARGENT, ARGENT_SOMBRE, (12, 8, 18, 255), 145)
    plaque_nacre('ThemeOmbrePlaqueClic', (26, 18, 38), (46, 34, 64), ARGENT, ARGENT_SOMBRE, (12, 8, 18, 255), 145, enfoncee=True)
    onglet('ThemeOmbreOnglet', (48, 36, 66), (24, 17, 34), (120, 100, 156, 255), (44, 34, 60, 255))
    onglet('ThemeOmbreOngletActif', (84, 62, 116), (38, 27, 54), ARGENT, ARGENT_SOMBRE, filet=(214, 180, 255, 255))
    champ('ThemeOmbreChamp', (14, 10, 20), (0, 0, 0, 255), (52, 40, 70, 255), (140, 120, 176, 255))
    case('ThemeOmbreCase', (12, 8, 18, 255), ARGENT_SOMBRE, ARGENT, (18, 13, 26, 255))
    # Paladin (Lumière incarnée)
    plaque_or('ThemePaladinPlaque', (116, 86, 38), (58, 40, 16))
    plaque_or('ThemePaladinPlaqueClic', (46, 32, 13), (82, 60, 26), enfoncee=True)
    onglet('ThemePaladinOnglet', (70, 52, 30), (34, 24, 13), (110, 128, 150, 255), (44, 52, 64, 255))
    onglet('ThemePaladinOngletActif', (124, 92, 42), (58, 42, 18), ACIER_CLAIR, ACIER_SOMBRE, filet=(255, 220, 130, 255))
    champ('ThemePaladinChamp', (14, 12, 10), (0, 0, 0, 255), (46, 54, 66, 255), (124, 140, 162, 255))
    case('ThemePaladinCase', FER + (255,), ACIER_SOMBRE, ACIER_CLAIR, (22, 17, 11, 255))
    fond_paladin('ThemePaladinFond')
    temoin_paladin('ThemePaladinTemoin')


if __name__ == '__main__':
    main()
