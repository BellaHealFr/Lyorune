# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Tous les tests de tests/run.py, plus vite : le balayage des tailles, forme par forme, et les étapes longues, à côté du reste.
#   python outils/tests_paralleles.py
# Mêmes étapes que « python tests/run.py . » (qui reste la référence). Seules les lignes utiles sont montrées.
import os, subprocess, sys, tempfile, time

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FORMES = ['BAR', 'TILE', 'SQUARE', 'BANNER']
# Étapes longues qui n'attendent rien des précédentes : début de leur nom, chacune dans son processus
LONGUES = {'codes': 'securite : codes et messages abimes', '16 px': 'icones a 16 pixels : taille de depart',
           'centre': 'formes etroites, relecture 2 : centre garde'}


def lancer(nom, dossier, **variables):
    sortie = open(os.path.join(dossier, nom + '.txt'), 'w+b')
    propre = {k: v for k, v in os.environ.items() if not k.upper().startswith('LYORUNE_')} # une mise au point oubliée sauterait des tests
    env = dict(propre, PYTHONIOENCODING='utf-8', LYORUNE_CARTES=os.path.join(dossier, nom + '-cartes.txt'), **variables)
    return nom, sortie, subprocess.Popen([sys.executable, os.path.join(RACINE, 'tests', 'run.py'), RACINE],
                                         stdout=sortie, stderr=subprocess.STDOUT, env=env)


def main():
    debut, echec, total = time.time(), False, 0
    with tempfile.TemporaryDirectory() as dossier:
        essais = [lancer('reste', dossier, LYORUNE_SANS='|'.join(['balayage'] + list(LONGUES.values())))]
        essais += [lancer(f, dossier, LYORUNE_ETAPE='balayage', LYORUNE_FORMES=f) for f in FORMES]
        essais += [lancer(nom.replace(' ', ''), dossier, LYORUNE_ETAPE=etape) for nom, etape in LONGUES.items()]
        faites = {n.replace(' ', ''): e for n, e in LONGUES.items()}
        for nom, sortie, processus in essais:
            code = processus.wait()
            sortie.seek(0)
            lignes = sortie.read().decode('utf-8', 'replace').splitlines()
            sortie.close()
            bonnes = sum(1 for l in lignes if l.strip().startswith('OK'))
            total += bonnes
            if nom in FORMES and not any(l.strip().startswith('OK    balayage') for l in lignes):
                code = code or 1 # le balayage n'a pas eu lieu
            if nom in faites and not any(l.strip().startswith('OK    ' + faites[nom]) for l in lignes):
                code = code or 1 # l'étape longue non plus
            echec = echec or code != 0
            print('%-7s %s, %d OK, %d s' % (nom, 'reussi' if code == 0 else 'ECHEC', bonnes, time.time() - debut))
            for l in lignes:
                if '[duree' in l or (code and not l.strip().startswith('OK')):
                    print('   ', l[:900])
    print('%d lignes OK, %d s' % (total, time.time() - debut))
    return 1 if echec else 0


if __name__ == '__main__':
    sys.exit(main())
