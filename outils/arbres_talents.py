# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Fabrique TalentTrees.lua (arbres des quatre classes de soin) depuis l'export du site.
#   python outils/arbres_talents.py chemin/talents-soin-1.60.1.NNNNN.json
# Le fichier est contrôlé avant d'écrire : le moindre champ étrange arrête tout, et l'ancien fichier reste.
import json, os, re, sys

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLASSES = ('PRIEST', 'PALADIN', 'SHAMAN', 'DRUID')
POINTS = 51 # TraitCurrency, SourcedMax ; le fichier des builds donnera cette limite par classe


def controle(donnees):
    fautes, vus = [], {}
    if not re.fullmatch(r'\d+\.\d+\.\d+\.\d+', str(donnees.get('build'))):
        fautes.append('numero du jeu : %r' % donnees.get('build'))
    for t in donnees['talents']:
        n = t.get('node')
        for champ in ('node', 'spell', 'group', 'max_rank', 'row', 'column', 'points_required', 'tree'):
            if type(t.get(champ)) is not int or t[champ] < 0:
                fautes.append('%s : %s = %r' % (n, champ, t.get(champ)))
        if t.get('spell') == 0 or t.get('max_rank') == 0 or t.get('points_required') != (t.get('row') or 0) * 5 - 5:
            fautes.append('%s : sort, rang maximum ou points exiges impossibles' % n)
        if t.get('class') not in CLASSES:
            fautes.append('%s : classe %r' % (n, t.get('class')))
        if n in vus:
            fautes.append('%s : deux fois' % n)
        vus[n] = t
    for n, t in vus.items():
        exige = t.get('required_node')
        if exige is not None and (exige not in vus or vus[exige]['class'] != t['class']):
            fautes.append('%s : talent exige %r inconnu' % (n, exige))
        elif exige is not None and (vus[exige]['group'] != t['group'] or vus[exige]['row'] > t['row']):
            fautes.append('%s : talent exige %r dans une autre branche, ou plus bas' % (n, exige))
    for c in CLASSES:
        if len({t['group'] for t in vus.values() if t['class'] == c}) != 3:
            fautes.append('%s : il faut trois branches' % c)
        if len({t['tree'] for t in vus.values() if t['class'] == c}) != 1:
            fautes.append('%s : il faut un seul arbre du jeu' % c)
    places = [(t['group'], t['row'], t['column']) for t in vus.values()]
    if len(set(places)) != len(places) or any(not (1 <= r <= 7 and 1 <= k <= 4) for _, r, k in places):
        fautes.append('place prise deux fois, ou hors de la grille de 7 rangees et 4 colonnes')
    return fautes


def main():
    if len(sys.argv) != 2:
        sys.exit('usage : python outils/arbres_talents.py export.json')
    donnees = json.load(open(sys.argv[1], encoding='utf-8'))
    fautes = controle(donnees)
    if fautes:
        sys.exit('rien ecrit :\n  ' + '\n  '.join(fautes[:20]))
    versions = donnees.get('versions', {}) # pas encore donné par le site : 1
    with open(os.path.join(RACINE, 'TalentTrees.lua'), encoding='utf-8') as f:
        meme_jeu = 'Z.healTreesBuild = "%s"' % donnees['build'] in f.read()
    if not meme_jeu and any(c not in versions for c in CLASSES):
        sys.exit('rien ecrit : le jeu a change, il faut la version des arbres de chaque classe (« versions » de l\'export)')
    lignes = ['-- Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.',
              '-- Lyorune - TalentTrees.lua : arbres de talents des classes de soin, pour lire un code de build (TalentCode.lua)',
              '-- et dessiner la fenêtre Talents de soin (Lyorune_Options/TalentWindow.lua).',
              "-- Fichier fabriqué par outils/arbres_talents.py, à ne pas modifier à la main. Jeu %s." % donnees['build'],
              '-- La pose, elle, demande toujours au jeu (Talents.lua) : un écart ne peut pas poser un mauvais point.',
              '-- numéro du talent = { sort, rang maximum, branche, rangée, points exigés au-dessus, colonne, talent exigé au rang maximum }',
              '-- tree : numéro de l\'arbre du jeu, pour demander le nom de ses branches', '',
              'local _, Z = ...', '', 'Z.healTreesBuild = "%s"' % donnees['build'], 'Z.healTrees = {']
    for c in CLASSES:
        arbre = next(t['tree'] for t in donnees['talents'] if t['class'] == c)
        lignes.append('\t%s = { version = %d, points = %d, tree = %d, nodes = {' % (c, versions.get(c, 1), POINTS, arbre))
        for t in sorted((t for t in donnees['talents'] if t['class'] == c), key=lambda t: t['node']):
            valeurs = [t['spell'], t['max_rank'], t['group'], t['row'], t['points_required'], t['column']]
            if t.get('required_node') is not None:
                valeurs.append(t['required_node'])
            lignes.append('\t\t[%d] = { %s },' % (t['node'], ', '.join(map(str, valeurs))))
        lignes.append('\t} },')
    lignes += ['}', '']
    with open(os.path.join(RACINE, 'TalentTrees.lua'), 'w', encoding='utf-8', newline='') as f:
        f.write('\n'.join(lignes))
    print('TalentTrees.lua : %d talents, jeu %s' % (len(donnees['talents']), donnees['build']))


if __name__ == '__main__':
    main()
