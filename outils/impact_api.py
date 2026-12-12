# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Dit ce qu'un nouveau build de WoW Forever change dans l'API du jeu et qui touche Lyorune, avec le fichier et la
# ligne, même quand le numéro d'interface ne change pas. Ne corrige et ne publie jamais rien : il signale.
#
#   python outils/impact_api.py                 builds des 7 derniers jours, chacun comparé à son précédent
#   python outils/impact_api.py --depuis 71037  tout ce qui a changé depuis ce build (par exemple le dernier essayé)
#   python outils/impact_api.py --tout          affiche aussi les changements qui ne touchent pas Lyorune
#
# Sources (lues avec git, clone partiel gardé dans .git/impact-api/, rien n'en est recopié dans Lyorune) :
#   1. Gethe/wow-ui-source, branche forever : documentation officielle de l'API (Blizzard_APIDocumentationGenerated),
#      un commit par build ; fonctions, paramètres, retours, événements, énumérations, marques de valeurs secrètes ;
#   2. Ketho/BlizzardInterfaceResources, branche forever : listes extraites du jeu (fonctions globales, FrameXML,
#      événements, méthodes des cadres, mixins), pour ce que la documentation ne décrit pas ;
#   3. le serveur de versions de Blizzard (lu par outils/interface.py) : garde-fou, dit si les dépôts sont en retard.
# Seuls les éléments que Lyorune emploie (fichiers chargés par Lyorune.toc, Z.requiredAPI et événements compris)
# sont détaillés ; les ajouts purs sont seulement comptés. Une source injoignable ou en retard est toujours dite :
# le script ne conclut jamais « rien n'a changé » sans avoir tout lu.
#   python outils/impact_api.py --demandes DOSSIER   écrit aussi le texte des demandes GitHub (circuit impact-api.yml) :
#       build-NNNNN.md pour chaque build qui touche Lyorune, retard.md si une source est en retard
# Code de sortie : 0 Lyorune n'est pas touché, 1 Lyorune est touché, 2 analyse incomplète (source injoignable ou en
# retard) sans rien de touché dans ce qui a pu être lu.

import argparse
import datetime
import difflib
import os
import re
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import interface  # noqa: E402  (lecture du serveur de versions de Blizzard, sans copie)

ROOT = interface.ROOT
CACHE = os.path.join(ROOT, '.git', 'impact-api')
DOCS = 'Interface/AddOns/Blizzard_APIDocumentationGenerated'
KETHO_FILES = ('GlobalAPI', 'FrameXML', 'Events', 'WidgetAPI', 'Mixins', 'AtlasInfo')
# Noms des atlas du jeu (AtlasInfo.lua : ["fichier"] = { ["nom"] = { largeur, hauteur, ... } }), lus sans le
# lecteur de tables : 26 000 lignes. Lyorune les écrit en entier, entre guillemets (UI.lua : thème Classique).
ATLAS_NAME = re.compile(r'^\s*\["([^"]+)"\]\s*=\s*\{\s*-?\d', re.M)
SOURCES = {
    'doc': ('wow-ui-source', 'https://github.com/Gethe/wow-ui-source.git', 4),
    'ketho': ('BlizzardInterfaceResources', 'https://github.com/Ketho/BlizzardInterfaceResources.git', 14),
}
BRANCH = 'forever'
EMPTY_TREE = '4b825dc642cb6eb9a060e54bf8d69288fbee4904'
SECRET = re.compile(r'^(Secret|NeverSecret|ConditionalSecret|Requires|HasRestrictions)')
NOT_FLAGS = {'Name', 'Type', 'Arguments', 'Returns', 'Payload', 'Documentation', 'LiteralName'}
SHOWN = 5  # lignes de Lyorune montrées par élément


# ---------------------------------------------------------------- lecture des tables Lua (sans exécuter de Lua)

TOKEN = re.compile(r'\s+|--[^\n]*|"((?:[^"\\]|\\.)*)"|\'((?:[^\'\\]|\\.)*)\'|(-?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?)'
                   r'|([A-Za-z_]\w*)|(.)', re.S)


def lua_tokens(text):
    for m in TOKEN.finditer(text):
        dq, sq, num, name, sym = m.groups()
        if dq is not None or sq is not None:
            yield ('str', dq if dq is not None else sq)
        elif num is not None:
            yield ('num', float(num) if '.' in num or 'e' in num.lower() else int(num))
        elif name is not None:
            yield ('name', name)
        elif sym is not None:
            yield ('sym', sym)


def lua_table(text):
    """Première table { ... } du texte -> dict (clés nommées) avec la partie liste sous la clé 1, 2... ; None si
    illisible. Seules les formes des fichiers lus ici sont comprises (chaînes, nombres, booléens, tables)."""
    tokens = list(lua_tokens(text or ''))
    try:
        start = tokens.index(('sym', '{'))
    except ValueError:
        return None
    pos = [start]

    def value():
        kind, val = tokens[pos[0]]
        pos[0] += 1
        if (kind, val) == ('sym', '{'):
            table, index = {}, 0
            while tokens[pos[0]] != ('sym', '}'):
                kind2, val2 = tokens[pos[0]]
                if kind2 == 'name' and tokens[pos[0] + 1] == ('sym', '='):
                    pos[0] += 2
                    table[val2] = value()
                else:
                    index += 1
                    table[index] = value()
                if tokens[pos[0]] in (('sym', ','), ('sym', ';')):
                    pos[0] += 1
            pos[0] += 1
            return table
        if kind == 'name':
            return {'true': True, 'false': False, 'nil': None}.get(val, val)
        return val

    try:
        return value()
    except (IndexError, KeyError):
        return None


def items(table, key=None):
    """Partie liste d'une table (ou de table[key]) dans l'ordre."""
    if key is not None:
        table = table.get(key) if isinstance(table, dict) else None
    if not isinstance(table, dict):
        return []
    return [table[i] for i in range(1, len(table) + 1) if i in table]


# ---------------------------------------------------------------- éléments de l'API

def doc_elements(text):
    """Fichier de documentation -> {clé: (genre, détail)}. Clés : C_X.F ou F (fonction), Système:F (méthode),
    NOM_EVENEMENT, Enum.X, Enum.X.Y, Structure.champ, Constants.X.Y."""
    doc = lua_table(text)
    out = {}
    if not isinstance(doc, dict):
        return out
    space = doc.get('Namespace')
    script = doc.get('Type') == 'ScriptObject'
    for fn in items(doc, 'Functions'):
        if isinstance(fn, dict) and fn.get('Name'):
            key = '%s:%s' % (doc.get('Name'), fn['Name']) if script else (
                '%s.%s' % (space, fn['Name']) if space else fn['Name'])
            out[key] = ('méthode' if script else 'fonction', {
                'Arguments': fields(fn, 'Arguments'), 'Returns': fields(fn, 'Returns'), 'flags': flags(fn)})
    for ev in items(doc, 'Events'):
        if isinstance(ev, dict) and ev.get('LiteralName'):
            out[ev['LiteralName']] = ('événement', {'Payload': fields(ev, 'Payload'), 'flags': flags(ev)})
    for table in items(doc, 'Tables'):
        if not isinstance(table, dict) or not table.get('Name'):
            continue
        name, kind = table['Name'], table.get('Type')
        if kind == 'Enumeration':
            out['Enum.' + name] = ('énumération', {})
            for f in items(table, 'Fields'):
                if isinstance(f, dict) and f.get('Name'):
                    out['Enum.%s.%s' % (name, f['Name'])] = ('valeur', {'valeur': f.get('EnumValue')})
        elif kind == 'Constants':
            for f in items(table, 'Values'):
                if isinstance(f, dict) and f.get('Name'):
                    out['Constants.%s.%s' % (name, f['Name'])] = ('constante', {'valeur': f.get('Value')})
        else:
            for f in items(table, 'Fields'):
                if isinstance(f, dict) and f.get('Name'):
                    out['%s.%s' % (name, f['Name'])] = ('champ', {'Type': f.get('Type'), 'Nilable': f.get('Nilable')})
    return out


def fields(entry, key):
    return [{k: v for k, v in f.items() if k != 'Documentation'} for f in items(entry, key) if isinstance(f, dict)]


def flags(entry):
    return {k: v for k, v in entry.items() if isinstance(k, str) and k not in NOT_FLAGS}


def ketho_elements(name, text):
    """Fichier de Ketho -> {clé: (genre, {})}."""
    if name == 'AtlasInfo':
        return {atlas: ('atlas', {}) for atlas in ATLAS_NAME.findall(text or '')}
    table = lua_table(text)
    out = {}
    if not isinstance(table, dict):
        return out
    if name == 'WidgetAPI':  # une méthode compte tant qu'au moins un type de cadre l'a encore
        for widget in table.values():
            for method in items(widget, 'methods'):
                if isinstance(method, str):
                    out[':' + method] = ('méthode de cadre', {})
    elif name == 'Events':
        for group in table.values():
            for event in items(group):
                if isinstance(event, str):
                    out[event] = ('événement', {})
    else:
        genre = {'GlobalAPI': 'fonction globale', 'FrameXML': 'fonction de l\'interface', 'Mixins': 'mixin'}[name]
        for value in items(table):
            if isinstance(value, str):
                out[value] = (genre, {})
    return out


# ---------------------------------------------------------------- différences

def describe_list(label, old, new, is_return=False):
    """Paramètres, retours ou contenu d'un événement : ce qui change. Les éléments sont alignés par nom, pour qu'un
    paramètre inséré au milieu soit dit « ajouté » et non « type changé » pour tous ceux qui suivent."""
    out = []
    if len(old) != len(new):
        out.append('%s : %d -> %d' % (label, len(old), len(new)))
    aligned = []  # (ancien ou None, nouveau ou None, position dans le nouveau ou l'ancien)
    matcher = difflib.SequenceMatcher(None, [f.get('Name') for f in old], [f.get('Name') for f in new], autojunk=False)
    for op, i1, i2, j1, j2 in matcher.get_opcodes():
        if op in ('equal', 'replace'):
            for k in range(max(i2 - i1, j2 - j1)):
                a = old[i1 + k] if i1 + k < i2 else None
                b = new[j1 + k] if j1 + k < j2 else None
                aligned.append((a, b, (j1 + k if b else i1 + k) + 1))
        elif op == 'insert':
            aligned += [(None, new[j], j + 1) for j in range(j1, j2)]
        else:
            aligned += [(old[i], None, i + 1) for i in range(i1, i2)]
    for a, b, i in aligned:
        if a is None:
            out.append('%s %d `%s` ajouté (%s, %s)' % (label, i, b.get('Name'), b.get('Type'),
                                                     'facultatif' if b.get('Nilable') else 'obligatoire'))
        elif b is None:
            out.append('%s %d `%s` retiré' % (label, i, a.get('Name')))
        else:
            if a.get('Type') != b.get('Type'):
                out.append('%s %d `%s` : type %s -> %s' % (label, i, b.get('Name'), a.get('Type'), b.get('Type')))
            if bool(a.get('Nilable')) != bool(b.get('Nilable')):
                if is_return:
                    state = 'peut maintenant être nil' if b.get('Nilable') else 'n\'est plus jamais nil'
                else:
                    state = 'devient facultatif' if b.get('Nilable') else 'devient obligatoire'
                out.append('%s %d `%s` %s' % (label, i, b.get('Name'), state))
            for k in sorted((set(a) | set(b)) - {'Name', 'Type', 'Nilable'}):
                if a.get(k) != b.get(k):
                    out.append('%s %d `%s` : %s %s -> %s' % (label, i, b.get('Name'), k, a.get(k), b.get(k)))
    return out


def describe_flags(old, new):
    out = []
    for k in sorted(set(old) | set(new)):
        if old.get(k) != new.get(k):
            what = 'valeur secrète' if SECRET.match(k) else 'marque'
            if k not in old:
                out.append('%s ajoutée : %s = %s' % (what, k, new[k]))
            elif k not in new:
                out.append('%s retirée : %s (était %s)' % (what, k, old[k]))
            else:
                out.append('%s changée : %s %s -> %s' % (what, k, old[k], new[k]))
    return out


def compare(old, new):
    """Deux dictionnaires d'éléments -> (changements [(clé, genre, [textes], arguments_ajoutés)], nombre d'ajouts)."""
    changes, added = [], 0
    for key in sorted(set(old) | set(new)):
        if key not in old:
            added += 1
            continue
        genre, a = old[key]
        if key not in new:
            changes.append((key, genre, ['retiré'], False))
            continue
        b = new[key][1]
        texts = []
        for label, field, ret in (('paramètre', 'Arguments', False), ('retour', 'Returns', True),
                                  ('contenu', 'Payload', False)):
            if field in a or field in b:
                texts += describe_list(label, a.get(field, []), b.get(field, []), ret)
        texts += describe_flags(a.get('flags', {}), b.get('flags', {}))
        for k in ('valeur', 'Type'):
            if a.get(k) != b.get(k):
                texts.append('%s %s -> %s' % ('valeur' if k == 'valeur' else 'type', a.get(k), b.get(k)))
        if genre == 'champ' and bool(a.get('Nilable')) != bool(b.get('Nilable')):
            texts.append('peut maintenant être nil' if b.get('Nilable') else 'n\'est plus jamais nil')
        if texts:
            more_args = len(b.get('Arguments', [])) > len(a.get('Arguments', []))
            changes.append((key, genre, texts, more_args))
    return changes, added


# ---------------------------------------------------------------- Lyorune

def lyorune_files():
    """Fichiers chargés par le jeu : ceux des deux .toc (et Bindings.xml)."""
    files = []
    for toc in ('Lyorune.toc', interface.TOC_OPTIONS):
        for line in interface.read(toc).splitlines():
            line = line.strip()
            if line and not line.startswith('#'):
                files.append(toc[:toc.rfind('/') + 1] + line.replace('\\', '/'))
    if os.path.isfile(os.path.join(ROOT, 'Bindings.xml')):
        files.append('Bindings.xml')
    code = {}
    for path in files:
        try:
            # commentaires Lua retirés (approximation suffisante : aucune chaîne de Lyorune ne contient « -- »)
            code[path] = [re.sub(r'--.*', '', l) for l in interface.read(path).splitlines()]
        except OSError:
            pass
    return code


def pattern(key, genre):
    if genre == 'atlas':  # un atlas est appelé par son nom entier, entre guillemets
        return re.compile(r"""["']%s["']""" % re.escape(key))
    if genre in ('méthode', 'méthode de cadre'):
        return re.compile(r':%s\s*\(' % re.escape(key.split(':')[-1]))
    if genre == 'champ':
        return re.compile(r'\.%s\b|\b%s\s*=' % ((re.escape(key.split('.')[-1]),) * 2))
    if '.' in key:
        return re.compile(r'\b%s\b' % re.escape(key))
    return re.compile(r'(?<![\w.:])%s\b' % re.escape(key))


def uses(code, key, genre):
    found = []
    rx = pattern(key, genre)
    for path, lines in code.items():
        for n, line in enumerate(lines, 1):
            if rx.search(line):
                found.append((path, n, line.strip()))
    return found


def multiple_last_argument(line, name):
    """Appel name(..., f(x)) ou name(..., ...) : le dernier argument peut donner plusieurs valeurs, qui glisseraient
    dans un paramètre ajouté (cas réel de C_ClassColor.GetClassColor en 12.1.5)."""
    m = re.search(r'%s\s*\(' % re.escape(name), line)
    if not m:
        return False
    depth, args, current = 1, [], ''
    for ch in line[m.end():]:
        if ch in '({[':
            depth += 1
        elif ch in ')}]':
            depth -= 1
            if depth == 0:
                break
        if ch == ',' and depth == 1:
            args.append(current)
            current = ''
        else:
            current += ch
    args.append(current)
    last = args[-1].strip()
    return last == '...' or bool(re.search(r'[\w\]\)]\s*\(.*\)$', last))


_WORDS = [None, set()]


def struct_types(elements, code):
    """Structures que Lyorune reçoit : types des retours et contenus des fonctions et événements employés, puis les
    structures qu'elles contiennent. Sert à ne pas signaler un champ d'une table que Lyorune ne lit jamais."""
    if _WORDS[0] is not code:  # mots du code de Lyorune, calculés une fois pour tout le lancement
        words = set()
        for lines in code.values():
            for line in lines:
                words.update(re.findall(r'[A-Za-z_]\w*(?:\.[A-Za-z_]\w*)*', line))
                words.update(re.findall(r':([A-Za-z_]\w*)\s*\(', line))
        _WORDS[:] = [code, words]
    words = _WORDS[1]
    types = set()
    for key, (genre, d) in elements.items():
        if genre in ('fonction', 'événement', 'méthode'):
            short = key.split(':')[-1]
            if key in words or short in words:
                types.update(f.get('Type') for f in d.get('Returns', []) + d.get('Payload', []))
    fields_of = {}
    for key, (genre, d) in elements.items():
        if genre == 'champ':
            fields_of.setdefault(key.rsplit('.', 1)[0], []).append(d.get('Type'))
    todo = list(types)
    while todo:
        for t in fields_of.get(todo.pop(), []):
            if t not in types:
                types.add(t)
                todo.append(t)
    return types


# ---------------------------------------------------------------- dépôts

def git(repo, *args, data=None):
    result = subprocess.run(['git', '-c', 'gc.auto=0', '-C', repo] + list(args), input=data,
                            capture_output=True, timeout=600)
    if result.returncode:
        raise RuntimeError(result.stderr.decode('utf-8', 'replace').strip() or 'git a échoué')
    return result.stdout


def update(source):
    """Clone partiel (sans contenu de fichier) au premier lancement, puis mise à jour. Renvoie (dossier, alerte,
    perdue) : perdue si GitHub répond que le dépôt ou la branche n'existe plus (pas une simple panne de réseau)."""
    name, url, _ = SOURCES[source]
    repo = os.path.join(CACHE, name + '.git')
    try:
        if not os.path.isdir(repo):
            os.makedirs(CACHE, exist_ok=True)
            result = subprocess.run(['git', 'clone', '-q', '--bare', '--filter=blob:none', '--single-branch',
                                     '--branch', BRANCH, url, repo], capture_output=True, timeout=600)
            if result.returncode:
                raise RuntimeError(result.stderr.decode('utf-8', 'replace').strip() or 'git a échoué')
        else:
            git(repo, 'fetch', '-q', 'origin', '+refs/heads/%s:refs/heads/%s' % (BRANCH, BRANCH))
        return repo, None, False
    except (subprocess.SubprocessError, RuntimeError, OSError) as error:
        text = str(error)
        lost = isinstance(error, RuntimeError) and bool(re.search(r'not found|couldn\'t find remote ref', text, re.I))
        if lost:
            return None, ('%s : GitHub répond que le dépôt ou la branche %s n\'existe plus (%s). Analyse impossible '
                          'pour cette source.' % (name, BRANCH, text.splitlines()[-1][:120])), True
        if os.path.isdir(repo):
            return repo, '%s injoignable (%s) : copie locale non mise à jour.' % (name, text.splitlines()[-1][:120]), False
        return None, '%s injoignable : analyse impossible pour cette source.' % name, False


def builds(repo):
    """[(build, commit, date)] du plus ancien au plus récent, d'après les messages « 1.60.1 (71139) »."""
    seen = {}
    for line in git(repo, 'log', '--format=%H %ct %s', BRANCH).decode('utf-8', 'replace').splitlines():
        sha, stamp, subject = line.split(' ', 2)
        m = re.search(r'\((\d{5,})\)', subject)
        if m and int(m.group(1)) not in seen:  # le plus récent commit d'un build l'emporte
            seen[int(m.group(1))] = (sha, datetime.datetime.fromtimestamp(int(stamp), datetime.timezone.utc))
    return sorted((b, sha, date) for b, (sha, date) in seen.items())


def read_blobs(repo, specs):
    """{« commit:chemin »: texte ou None}, lu en une fois (les contenus manquants sont téléchargés par git)."""
    if not specs:
        return {}
    raw = git(repo, 'cat-file', '--batch', data=''.join(s + '\n' for s in specs).encode('utf-8'))
    out, pos = {}, 0
    for spec in specs:
        end = raw.index(b'\n', pos)
        header = raw[pos:end].split()
        pos = end + 1
        if len(header) == 3 and header[1] == b'blob':
            size = int(header[2])
            out[spec] = raw[pos:pos + size].decode('utf-8', 'replace')
            pos += size + 1
        else:
            out[spec] = None
    return out


def prefetch(repo, old, new, paths):
    """Fait venir en un seul échange les contenus des fichiers comparés (sinon git les demande un par un)."""
    git(repo, 'diff', '--numstat', old, new, '--', *paths)


def read_pair(repo, old, new, paths, parse):
    """Éléments avant et après, pour les seuls fichiers changés parmi paths ; parse(texte, chemin) lit un fichier.
    Renvoie (avant, après, nb)."""
    changed = [p for p in git(repo, 'diff', '--name-only', old, new, '--', *paths).decode('utf-8').splitlines() if p]
    if not changed:
        return {}, {}, 0
    prefetch(repo, old, new, changed)
    blobs = read_blobs(repo, ['%s:%s' % (c, p) for c in (old, new) for p in changed])
    before, after = {}, {}
    for p in changed:
        before.update(parse(blobs['%s:%s' % (old, p)], p))
        after.update(parse(blobs['%s:%s' % (new, p)], p))
    return before, after, len(changed)


PAIR = {  # source -> (chemins lus, lecture d'un fichier)
    'doc': ([DOCS], lambda text, path: doc_elements(text)),
    'ketho': (['Resources/%s.lua' % n for n in KETHO_FILES],
              lambda text, path: ketho_elements(path.split('/')[-1][:-4], text)),
}

DOC_ALL = {}  # commit -> documentation entière (deux comparaisons qui se suivent partagent un build)


def doc_all(repo, commit):
    if commit not in DOC_ALL:
        paths = [p for p in git(repo, 'ls-tree', '--name-only', commit, DOCS + '/').decode('utf-8').splitlines() if p]
        prefetch(repo, EMPTY_TREE, commit, [DOCS])
        elements = {}
        for text in read_blobs(repo, ['%s:%s' % (commit, p) for p in paths]).values():
            elements.update(doc_elements(text))
        DOC_ALL[commit] = elements
    return DOC_ALL[commit]


# ---------------------------------------------------------------- rapport

def pairs(history, since, days, now, recent=None):
    """Comparaisons à faire : [(ancien, nouveau)] parmi [(build, commit, date)]. recent : builds récents d'après
    toutes les sources (une source publie parfois un build des jours après l'autre : la fenêtre doit être la même,
    sinon la demande d'un build perdrait les lignes de la source sortie de la fenêtre)."""
    if not history:
        return []
    if since is not None:
        base = [h for h in history if h[0] <= since]
        if not base:
            return [(None, history[-1])]
        return [(base[-1], history[-1])] if base[-1] != history[-1] else []
    limit = now - datetime.timedelta(days=days)
    return [(history[i - 1], history[i]) for i in range(1, len(history))
            if history[i][2] >= limit or (recent is not None and history[i][0] in recent)]


def report_pair(title, changes, added, count, code, elements_for_struct, show_all, out):
    """Écrit le rapport d'une comparaison ; renvoie le nombre d'éléments qui touchent Lyorune."""
    touched, others = [], []
    struct = None
    for key, genre, texts, more_args in changes:
        if genre == 'champ':
            if struct is None:
                struct = struct_types(elements_for_struct(), code)
            found = uses(code, key, genre) if key.rsplit('.', 1)[0] in struct else []
        elif genre in ('valeur', 'constante') and texts != ['retiré']:
            found = []  # nouvelle valeur numérique : Lyorune passe par Enum.X.Y, le nom suffit
        else:
            found = uses(code, key, genre)
        (touched if found else others).append((key, genre, texts, more_args, found))
    out.append('%s : %d fichier(s) changé(s), %d ajout(s) sans effet sur Lyorune' % (title, count, added))
    if touched:
        out.append('  TOUCHE LYORUNE :')
        for key, genre, texts, more_args, found in touched:
            out.append('  - %s (%s) : %s' % (key, genre, ' ; '.join(texts)))
            if more_args:
                short = key.split(':')[-1].split('.')[-1]
                for path, n, line in found:
                    if multiple_last_argument(line, short):
                        out.append('      PIÈGE %s:%d : le dernier argument donne peut-être plusieurs valeurs, '
                                   'elles iraient dans le paramètre ajouté.' % (path, n))
            for path, n, line in found[:SHOWN]:
                out.append('      %s:%d   %s' % (path, n, line[:90]))
            if len(found) > SHOWN:
                out.append('      ... et %d autre(s) ligne(s)' % (len(found) - SHOWN))
    if others:
        if show_all:
            out.append('  Sans effet sur Lyorune :')
            for key, genre, texts, _, _ in others:
                out.append('  - %s (%s) : %s' % (key, genre, ' ; '.join(texts)))
        else:
            out.append('  %d changement(s) sans effet sur Lyorune (--tout pour les voir).' % len(others))
    if not touched and not others and not added:
        out.append('  Rien dans ce qui est lu ici.')
    return len(touched)


REMINDERS = '''À faire :
- corriger ce qui est listé (fichier:ligne) ;
- essai en jeu, puis `/lyorune diag` ;
- `python outils/erreurs.py` pour lire les erreurs du jeu ;
- détail en local : `python outils/impact_api.py --depuis %s`.

La documentation ne dit pas tout : un comportement qui change en jeu (valeur secrète en donjon, boutons sécurisés)
ne se voit qu'à l'essai en jeu.'''


def write_requests(folder, per_build, late, incomplete=False):
    """Textes des demandes GitHub : build-NNNNN.md par build qui touche Lyorune, retard.md si une source est en
    retard, incomplet.txt si l'analyse est incomplète. per_build = {build: (date, précédent, [lignes])}.
    Renvoie les noms des fichiers écrits."""
    os.makedirs(folder, exist_ok=True)
    written = []
    for build, (date, old, lines) in sorted(per_build.items()):
        name = 'build-%d.md' % build
        with open(os.path.join(folder, name), 'w', encoding='utf-8', newline='\n') as f:
            f.write('Le build %d de WoW Forever (%s) change dans l\'API du jeu des éléments que Lyorune emploie.\n\n'
                    '```text\n%s\n```\n\n%s\n' % (build, date, '\n'.join(lines), REMINDERS % old))
        written.append(name)
    if late:
        with open(os.path.join(folder, 'retard.md'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('Une source de `outils/impact_api.py` ne suit plus WoW Forever : les builds qu\'elle ne connaît '
                    'pas ne sont pas analysés.\n\n%s\n\nSi cela dure, il faudra en reparler (autre source ou '
                    'analyse à la main). Cette demande se ferme toute seule quand la source a rattrapé son retard.\n'
                    % '\n'.join('- ' + w for w in late))
        written.append('retard.md')
    if incomplete:  # le circuit ne ferme pas la demande de retard sur une analyse incomplète
        with open(os.path.join(folder, 'incomplet.txt'), 'w', encoding='utf-8', newline='\n') as f:
            f.write('analyse incomplète\n')
        written.append('incomplet.txt')
    return written


def label(entry):
    return '%d (%s)' % (entry[0], entry[2].strftime('%d/%m/%Y'))


def main(argv=None):
    parser = argparse.ArgumentParser(description='Ce que les builds de WoW Forever changent pour Lyorune.')
    parser.add_argument('--depuis', type=int, metavar='BUILD', help='tout ce qui a changé depuis ce build')
    parser.add_argument('--jours', type=int, default=7, help='builds des N derniers jours (7 par défaut)')
    parser.add_argument('--tout', action='store_true', help='montrer aussi ce qui ne touche pas Lyorune')
    parser.add_argument('--demandes', metavar='DOSSIER', help='écrire le texte des demandes GitHub dans ce dossier')
    args = parser.parse_args(argv)
    now = datetime.datetime.now(datetime.timezone.utc)
    out, warnings, late, touched = [], [], [], 0
    per_build = {}  # build qui touche Lyorune -> (date, précédent, lignes du rapport)
    code = lyorune_files()

    version = interface.blizzard_version(interface.fetch(interface.BLIZZARD_URL))
    m = re.search(r'\.(\d{5,})$', version or '')
    blizzard = int(m.group(1)) if m else None
    out.append('Blizzard (serveur de versions) : %s' % (version or 'injoignable ou illisible'))
    if blizzard is None:
        warnings.append('Blizzard injoignable : impossible de savoir si les dépôts suivent le dernier build.')

    readable = []  # (source, dossier, [(build, commit, date)])
    for source in ('doc', 'ketho'):
        name = SOURCES[source][0]
        repo, alert, lost = update(source)
        if alert:
            warnings.append(alert)
            if lost:  # source perdue : demande de retard, une panne de réseau d'un jour n'en fait pas
                late.append(alert)
        if not repo:
            out.append('%s : injoignable' % name)
            continue
        try:
            history = builds(repo)
        except (RuntimeError, subprocess.SubprocessError, OSError) as error:
            warnings.append('%s illisible (%s) : analyse impossible pour cette source.' % (name, error))
            continue
        if not history:
            warnings.append('%s : aucun build trouvé sur la branche %s.' % (name, BRANCH))
            late.append(warnings[-1])
            continue
        readable.append((source, repo, history))
    limit = now - datetime.timedelta(days=args.jours)
    recent = {b for _, _, h in readable for b, _, d in h if d >= limit}
    # date où un build plus récent que le dernier d'une source est apparu ailleurs : sert à mesurer un retard
    # depuis l'arrivée du build, pas depuis le dernier build de la source (écart normal de plusieurs jours)
    known = sorted(e[2] for _, _, h in readable for e in h if blizzard and e[0] >= blizzard)

    for source, repo, history in readable:
        name, _, late_days = SOURCES[source]
        last = history[-1]
        out.append('%s : dernier build %s' % (name, label(last)))
        if blizzard and blizzard > last[0]:
            age = (now - (known[0] if known else last[2])).days
            if age > late_days:
                warnings.append('%s EN RETARD : Blizzard annonce %d, le dépôt s\'arrête à %d ; %s. '
                                'Ce build n\'est pas analysé.' % (name, blizzard, last[0], (
                                    'l\'autre source l\'a depuis %d jours' % age if known else
                                    'rien de publié depuis %d jours' % age)))
                late.append(warnings[-1])
            else:
                warnings.append('%s ne connaît pas encore le build %d (attente normale jusqu\'à %d jours) : '
                                'à relancer plus tard.' % (name, blizzard, late_days))
        todo = pairs(history, args.depuis, args.jours, now, recent)
        if args.depuis is not None and todo and todo[0][0] is None:
            warnings.append('%s : aucun build connu avant %d, comparaison impossible.' % (name, args.depuis))
            continue
        if args.depuis is not None and todo and todo[0][0][0] != args.depuis:
            out.append('  (pas de liste pour %d : comparaison depuis %d, le build précédent le plus proche)'
                       % (args.depuis, todo[0][0][0]))
        if not todo:
            out.append('  Aucun build à comparer %s.' % (
                'après %d' % args.depuis if args.depuis is not None else 'dans les %d derniers jours' % args.jours))
        for old, new in todo:
            title = '%s : build %s comparé à %d' % (name, label(new), old[0])
            try:
                before, after, count = read_pair(repo, old[1], new[1], *PAIR[source])
                if source == 'doc':
                    def all_elements(repo=repo, old=old, new=new):  # champs : documentation entière des deux builds
                        return {**doc_all(repo, old[1]), **doc_all(repo, new[1])}
                else:
                    all_elements = dict
                changes, added = compare(before, after)
                if source == 'ketho':  # les listes de Ketho ne disent que présent ou absent : seuls les retraits comptent
                    changes = [c for c in changes if c[2] == ['retiré']]
                section = []
                found = report_pair(title, changes, added, count, code, all_elements, args.tout, section)
                out.extend(section)
                if found:
                    touched += found
                    date, previous, lines = per_build.get(new[0], (new[2].strftime('%d/%m/%Y'), old[0], []))
                    per_build[new[0]] = (date, min(previous, old[0]), lines + section)
            except (RuntimeError, subprocess.SubprocessError, OSError, ValueError) as error:
                warnings.append('%s : lecture impossible (%s).' % (title, error))

    print('\n'.join(out))
    if args.demandes:
        written = write_requests(args.demandes, per_build, late, bool(warnings))
        print('\nDemandes GitHub préparées : %s' % (', '.join(written) or 'aucune'))
    if warnings:
        print('\nATTENTION :')
        for w in warnings:
            print('- ' + w)
    print()
    if touched:
        print('Conclusion : Lyorune est touché (%d élément(s) ci-dessus). Corriger, puis essai en jeu, '
              '/lyorune diag et python outils/erreurs.py.' % touched)
        return 1
    if warnings:
        print('Conclusion : rien ne touche Lyorune dans ce qui a pu être lu, mais l\'analyse est INCOMPLÈTE '
              '(voir ATTENTION) : ne pas en conclure que rien n\'a changé.')
        return 2
    print('Conclusion : Lyorune n\'est pas touché. La documentation ne dit pas tout : l\'essai en jeu reste '
          'nécessaire (valeurs secrètes en donjon, boutons sécurisés).')
    return 0


if __name__ == '__main__':
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    sys.exit(main())
