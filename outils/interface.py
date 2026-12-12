# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Suit le numéro d'interface de WoW Forever et prépare la mise à jour de Lyorune.toc, sans jamais rien publier.
#
#   python outils/interface.py --essai              lit les sources et dit ce qui serait fait, sans rien écrire
#   python outils/interface.py --simuler 16100      même chose avec un numéro inventé (toujours en essai)
#   python outils/interface.py                      écrit le nouveau numéro s'il y a lieu (circuit « Interface du jeu »)
#   options du circuit : --sortie FICHIER (variables pour GitHub Actions), --corps FICHIER (texte de la demande)
#
# Sources :
#   1. le serveur de versions de Blizzard, produit « wowf » (colonne VersionsName de la ligne « us », par exemple
#      1.60.1.71139 ; interface = majeur*10000 + mineur*100 + correctif, ici 16001) ;
#   2. la liste des versions du jeu de WoWInterface (entrée « Forever », champ « interface »), en recoupement ;
#   3. outils/interface.txt (numéro attendu, modifiable à la main), seulement si les deux sources sont injoignables.
# Règles :
#   - un build qui change sans changer l'interface ne déclenche rien ;
#   - deux sources en désaccord : rien n'est modifié, une demande (issue) explique l'écart ;
#   - un numéro qui ne commence plus par 16 : rien n'est modifié, une issue demande de revoir publication.yml
#     (l'outil d'empaquetage ne range que les numéros 16??? dans le jeu « forever ») ;
#   - une source injoignable ou illisible n'efface ni ne baisse jamais le numéro.
# Seules les lignes « ## Interface: » de Lyorune.toc, « Z.testedInterface » de Log.lua et outils/interface.txt
# sont réécrites. Un numéro à jour n'est pas une preuve de compatibilité : la demande de fusion rappelle l'essai en jeu.
# Code de sortie : 0 (même quand il y a quelque chose à signaler), 1 si Lyorune.toc est illisible.

import argparse
import http.client
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLIZZARD_URL = 'https://us.version.battle.net/v2/products/wowf/versions'
WOWI_URL = 'https://api.wowinterface.com/addons/compatible.json'
AGENT = 'Lyorune-interface'
REPLI = 'outils/interface.txt'
ECART = "Interface de WoW Forever : sources en désaccord"
REVOIR = "Interface de WoW Forever : publication à revoir"
# Fichiers où le numéro est le réglage lui-même (réécrits) ou une simple valeur de test (laissée telle quelle)
TOC_OPTIONS = 'Lyorune_Options/Lyorune_Options.toc'
REECRITS = ('Lyorune.toc', TOC_OPTIONS, 'Log.lua', REPLI)
IGNORES = ('tests/mock.lua',)


def read(path):
    with open(os.path.join(ROOT, path), encoding='utf-8', newline='') as f:  # fins de ligne gardées telles quelles
        return f.read()


def write(path, text):
    with open(os.path.join(ROOT, path), 'w', encoding='utf-8', newline='') as f:
        f.write(text)


def interface_of(version):
    """1.60.1 ou 1.60.1.71139 -> 16001 ; None si illisible."""
    m = re.fullmatch(r'\s*(\d+)\.(\d+)\.(\d+)(?:\.\d+)?\s*', version or '')
    if not m:
        return None
    major, minor, patch = (int(x) for x in m.groups())
    if minor > 99 or patch > 99:
        return None
    return major * 10000 + minor * 100 + patch


def blizzard_version(text):
    """Réponse du serveur de versions (tableau séparé par des |) -> version de la ligne « us »
    (par exemple 1.60.1.71139), ou None. Aussi utilisé par outils/impact_api.py."""
    lines = [l for l in (text or '').splitlines() if l.strip() and not l.startswith('#')]
    if not lines:
        return None
    columns = [c.split('!')[0] for c in lines[0].split('|')]
    if 'Region' not in columns or 'VersionsName' not in columns:
        return None
    region, name = columns.index('Region'), columns.index('VersionsName')
    for line in lines[1:]:
        cells = line.split('|')
        if len(cells) == len(columns) and cells[region] == 'us':
            return cells[name]
    return None


def parse_blizzard(text):
    """Réponse du serveur de versions -> interface de la ligne « us », ou None."""
    return interface_of(blizzard_version(text))


def parse_wowi(text):
    """Liste des versions de WoWInterface (JSON) -> interface la plus haute du jeu « Forever », ou None."""
    try:
        versions = json.loads(text)
    except (ValueError, TypeError):
        return None
    found = [int(v['interface']) for v in versions if isinstance(v, dict) and v.get('game') == 'Forever'
             and re.fullmatch(r'\d{5,6}', str(v.get('interface', '')))] if isinstance(versions, list) else []
    return max(found) if found else None


def parse_repli(text):
    """outils/interface.txt : premier nombre hors commentaires, ou None."""
    for line in (text or '').splitlines():
        line = line.split('#')[0].strip()  # strip enlève aussi un \r final
        if line:
            return int(line) if re.fullmatch(r'\d{5,6}', line) else None
    return None


def toc_interface(toc):
    """Le plus grand numéro de WoW Forever (16???) de la ligne « ## Interface: », les autres numéros mis à part."""
    m = re.search(r'^## Interface:[ \t]*([\d, \t]+)\r?$', toc, re.M)
    numbers = [int(n) for n in re.findall(r'\d+', m.group(1)) if 16000 <= int(n) <= 16999] if m else []
    return max(numbers) if numbers else None


def decide(current, blizzard, wowi, repli):
    """Ce qu'il faut faire. Renvoie (action, numéro, explication), action parmi rien, maj, ecart, revoir."""
    if blizzard and wowi and blizzard != wowi:
        return 'ecart', None, 'Blizzard donne %d, WoWInterface donne %d.' % (blizzard, wowi)
    if blizzard or wowi:
        target = blizzard or wowi
        origin = ('Blizzard et WoWInterface' if blizzard and wowi else
                  'Blizzard seul (WoWInterface injoignable ou illisible)' if blizzard else
                  'WoWInterface seul (Blizzard injoignable ou illisible)')
    elif repli:
        target, origin = repli, 'outils/interface.txt (les deux sources sont injoignables ou illisibles)'
    else:
        return 'rien', None, 'Aucune source lisible : rien ne change.'
    if target <= current:
        return 'rien', target, 'Interface %d d\'après %s, Lyorune.toc indique %d : rien ne change.' % (target, origin, current)
    if not 16000 <= target <= 16999:  # après la comparaison : un .toc déjà changé à la main ne relance rien
        return 'revoir', target, 'Nouvelle interface %d d\'après %s : elle ne commence plus par 16.' % (target, origin)
    return 'maj', target, 'Nouvelle interface %d d\'après %s (Lyorune.toc indique %d).' % (target, origin, current)


def fetch(url):
    request = urllib.request.Request(url, headers={'User-Agent': AGENT})
    try:
        with urllib.request.urlopen(request, timeout=30) as answer:
            return answer.read().decode('utf-8', 'replace')
    except (urllib.error.URLError, http.client.HTTPException, OSError, ValueError) as error:
        print('Injoignable : %s (%s)' % (url, error))
        return None


def apply(texts, old, new):
    """Nouveaux textes des fichiers réécrits (dictionnaire chemin -> texte). Dans chaque .toc, seul l'ancien numéro
    de Forever change : les autres numéros de la ligne « ## Interface: », s'il y en a, restent."""
    tocs = {path: re.sub(r'^## Interface:[^\r\n]*', lambda m: re.sub(r'\b%d\b' % old, str(new), m.group(0)),
                         text, count=1, flags=re.M) for path, text in texts.items() if path.endswith('.toc')}
    log = re.sub(r'^Z\.testedInterface = \d+', 'Z.testedInterface = %d' % new, texts['Log.lua'], count=1, flags=re.M)
    repli = re.sub(r'^([ \t]*)\d{5,6}\b', r'\g<1>%d' % new, texts[REPLI], count=1, flags=re.M)  # le premier, quel qu'il soit
    if repli == texts[REPLI]:
        repli = texts[REPLI].rstrip('\n') + '\n%d\n' % new
    return {**tocs, 'Log.lua': log, REPLI: repli}


def mentions(old):
    """Fichiers publiés qui citent encore l'ancien numéro (textes du site, des plateformes...), à revoir à la main."""
    try:
        files = subprocess.run(['git', '-C', ROOT, 'ls-files'], capture_output=True, text=True,
                               encoding='utf-8').stdout.splitlines()
    except OSError:
        return []
    found = []
    for path in files:
        if path in REECRITS or path in IGNORES or not os.path.isfile(os.path.join(ROOT, path)):
            continue
        try:
            if re.search(r'\b%d\b' % old, read(path)):
                found.append(path)
        except (UnicodeDecodeError, OSError):
            pass
    return found


def body(action, number, current, why, blizzard, wowi, old_mentions):
    seen = '- Blizzard (`%s`) : %s\n- WoWInterface (`%s`) : %s\n- Lyorune.toc : %s\n' % (
        BLIZZARD_URL, blizzard or 'injoignable ou illisible', WOWI_URL, wowi or 'injoignable ou illisible', current)
    if action == 'maj':
        lines = ['Le circuit « Interface du jeu » a vu une nouvelle version de WoW Forever. ' + why, '', seen,
                 'Modifié : `## Interface:` de Lyorune.toc, `Z.testedInterface` de Log.lua et outils/interface.txt. '
                 'Rien n\'est publié.', '',
                 'Un numéro à jour n\'est pas une preuve de compatibilité. Avant de fusionner :',
                 '- [ ] `python outils/impact_api.py --depuis <dernier build essayé>` : rien ne touche Lyorune ;',
                 '- [ ] essai en jeu, et `/dump select(4, GetBuildInfo())` donne bien %d ;' % number,
                 '- [ ] `/lyorune diag` ne nomme aucune fonction manquante (liste `Z.requiredAPI` de Log.lua) ;',
                 '- [ ] WoWInterface connaît le numéro (sinon l\'envoi de outils/wowinterface.py échoue).']
        if old_mentions:
            lines += ['', 'Textes qui citent encore %d, à revoir à la main :' % current] + ['- `%s`' % p for p in old_mentions]
        lines += ['', 'Après la fusion, la publication reste la même : `python outils/publier.py X.Y.Z "nouveauté"`, '
                  'puis l\'étiquette.']
    elif action == 'ecart':
        lines = ['Les deux sources ne donnent pas le même numéro d\'interface pour WoW Forever. ' + why, '', seen,
                 'Rien n\'a été modifié. WoWInterface met souvent quelques jours à suivre : le circuit réessaie chaque '
                 'jour et ferme cette demande dès que les deux sources sont d\'accord.',
                 'Pour passer outre : modifier à la main `## Interface:` de Lyorune.toc, `Z.testedInterface` de Log.lua '
                 'et `outils/interface.txt`.']
    else:
        lines = [why, '', seen,
                 'Rien n\'a été modifié. L\'outil d\'empaquetage (BigWigsMods/packager) ne range dans le jeu « forever » '
                 'que les numéros 16??? : avant de changer Lyorune.toc, il faut revoir `.github/workflows/publication.yml` '
                 '(jeu visé sur CurseForge et Wago, nom de l\'archive) et `outils/wowinterface.py`.']
    return '\n'.join(lines) + '\n'


def main(argv=None):
    parser = argparse.ArgumentParser(description='Suit le numéro d\'interface de WoW Forever.')
    parser.add_argument('--essai', action='store_true', help='ne rien écrire')
    parser.add_argument('--simuler', type=int, help='numéro inventé donné par les deux sources (toujours en essai)')
    parser.add_argument('--sortie', help='fichier de variables pour GitHub Actions')
    parser.add_argument('--corps', help='fichier où écrire le texte de la demande')
    args = parser.parse_args(argv)
    essai = args.essai or args.simuler is not None

    texts = {path: read(path) for path in REECRITS}
    current = toc_interface(texts['Lyorune.toc'])
    if not current:
        print('Lyorune.toc : ligne « ## Interface: » absente, illisible ou sans numéro 16???.')
        return 1
    if args.simuler is not None:
        blizzard = wowi = args.simuler
    else:
        blizzard, wowi = parse_blizzard(fetch(BLIZZARD_URL)), parse_wowi(fetch(WOWI_URL))
    action, number, why = decide(current, blizzard, wowi, parse_repli(texts[REPLI]))
    print(why)

    old_mentions = mentions(current) if action == 'maj' else []
    if action != 'rien':
        text = body(action, number, current, why, blizzard, wowi, old_mentions)
        if args.corps and not essai:
            write(args.corps, text)
        if essai:
            print('\n--- texte de la demande ---\n' + text)
    if action == 'maj':
        if essai:
            print('Essai : rien n\'est écrit (Lyorune.toc, Log.lua et %s garderaient %d).' % (REPLI, current))
        else:
            for path, text in apply(texts, current, number).items():
                write(path, text)
            print('Écrit : interface %d dans Lyorune.toc, Log.lua et %s.' % (number, REPLI))
    if args.sortie and not essai:
        title = {'maj': 'Interface de WoW Forever : %s' % number, 'ecart': ECART,
                 'revoir': '%s (%s)' % (REVOIR, number)}.get(action, '')
        with open(args.sortie, 'a', encoding='utf-8') as f:
            accord = '1' if blizzard and wowi and blizzard == wowi else ''  # seulement si les deux ont répondu
            f.write('action=%s\ninterface=%s\ntitre=%s\necart=%s\naccord=%s\n' % (action, number or '', title, ECART, accord))
    return 0


if __name__ == '__main__':
    sys.exit(main())
