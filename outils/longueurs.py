# Lyorune (c) 2026 BellaDroode. Tous droits réservés, voir LICENSE.
# Textes trop longs dans une langue : ouvre les fenêtres de Lyorune dans le faux client des tests, mesure chaque texte
# avec une vraie police et dit lesquels sortent de leur place, alors que le français y tient.
#
#   pip install lupa pillow
#   python outils/longueurs.py deDE --police "chemin/vers/friz.ttf"      (--tout : aussi ceux que le français dépasse ;
#                                                                         --lignes : ceux qui prennent une ligne de plus)
#
# La police du jeu (Friz Quadrata) n'est pas fournie : prenez la vôtre. Un texte est jugé sur sa largeur donnée, ou sur
# l'écart entre ses ancres de gauche et de droite ; sans l'un ni l'autre, sur le
# bord droit de son cadre et sur son voisin de ligne.
# Limites : ni les retours à la ligne du jeu au pixel près, ni les autres polices ; un regard en jeu reste nécessaire.
import argparse, concurrent.futures, os, re, sys
import lupa.lua51 as lua51
from PIL import ImageFont

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
lire = lambda *p: open(os.path.join(RACINE, *p), encoding='utf-8').read()

# Géométrie horizontale : { gauche, droite } d'un élément d'après ses ancres, nil si on ne sait pas
SONDE = r'''
local methods = PROTO
local function plain(text) return (tostring(text or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "MM"):gsub("|A.-|a", "MM"):gsub("|H.-|h", ""):gsub("|h", "")) end
function methods:SetWordWrap(on) self._nowrap = not on end
function methods:SetMaxLines(n) self._maxLines = n end
function methods:SetScrollChild(child) child._scrollOf = self self._child = child end
function methods:GetScrollChild() return self._child end
local setWidth, setSize = methods.SetWidth, methods.SetSize
function methods:SetWidth(w) self._w, self._given = w, w > 0 end
function methods:SetSize(w, h) self._w, self._h, self._given = w, h, w > 0 end
local function widest(text, size)
  local w = 0
  for line in text:gmatch("[^\n]+") do w = math.max(w, MEASURE(line, size)) end
  return w
end
function methods:GetStringWidth() return widest(plain(self._text), self._size or 12) end
-- (point, cadre, point du cadre, x, y) d'une ancre, sous toutes les formes que le jeu accepte
local function anchor(f, p)
  local point, a, b, c, d = unpack(p, 1, 5)
  if type(a) == "number" then return point, f._parent, point, a, b or 0 end
  if type(a) == "string" and _G[a] == nil then return point, f._parent, a, b or 0, c or 0 end
  if type(a) == "string" then a = _G[a] end
  if type(b) ~= "string" then return point, a or f._parent, point, b or 0, c or 0 end
  return point, a or f._parent, b, c or 0, d or 0
end
function methods:GetStringHeight()
  local w = self._given and self._w or nil
  return LINES(plain(self._text), self._size or 12, not self._nowrap and w or 0) * (self._size or 12) * 1.15
end
local function side(point) return point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5 end
local busy, known = {}, {}
function RECT(f)
  if f == nil or f == UIParent then return nil end
  local hit = known[f]
  if hit then f._stretched = hit[3] return hit[1], hit[2] end
  if busy[f] then return nil end
  busy[f] = true
  local l, r
  local function edge(p)
    local point, rel, relPoint, x = anchor(f, p)
    local rl, rr = RECT(rel)
    if not rl then return nil end
    return side(point), rl + (rr - rl) * side(relPoint) + (tonumber(x) or 0)
  end
  if f._all then l, r = RECT(f._all)
  else
    local at = {}
    for _, p in pairs(f._points or {}) do local s, x = edge(p) if s then at[s] = x end end
    local w = f._w
    if f._kind == "FontString" and not f._given then w = f:GetStringWidth() end
    if at[0] and at[1] then l, r, f._stretched = at[0], at[1], true
    elseif at[0] then l, r = at[0], at[0] + w
    elseif at[1] then l, r = at[1] - w, at[1]
    elseif at[0.5] then l, r = at[0.5] - w / 2, at[0.5] + w / 2 end
  end
  -- page qui défile, ou fenêtre posée sur l'écran : le bord gauche suffit, sa largeur est donnée
  if not l and not (f._points and next(f._points)) and f._scrollOf then l = RECT(f._scrollOf) r = l and l + f._w end
  if not l and f._kind ~= "FontString" and (f._parent == UIParent or f._parent == nil) then l, r = 0, f._w end
  busy[f] = nil
  if not next(busy) then known[f] = { l, r, f._stretched } end -- (pas au milieu d'une chaîne d'ancres en boucle)
  return l, r
end
-- Hauteur d'un élément ancré à son cadre : même mot, même hauteur (nil : ancré ailleurs)
function Height(f)
  local n, key = 0, nil
  for _, p in pairs(f._points or {}) do
    local point, rel, relPoint, _, y = anchor(f, p)
    if rel ~= f._parent or side(relPoint) ~= side(point) then return nil end
    n, key = n + 1, (point:find("TOP") and "T" or point:find("BOTTOM") and "B" or "M") .. math.floor(tonumber(y) or 0)
  end
  return n == 1 and key or nil
end
function Neighbours(parent)
  local out = {}
  for _, f in ipairs(MOCK_FRAMES) do
    if f._parent == parent and (f._kind == "FontString" or f._kind == "Button" or f._kind == "CheckButton" or f._kind == "EditBox") then
      local key = Height(f)
      if key then out[key] = out[key] or {} table.insert(out[key], f) end
    end
  end
  return out
end
function SCAN(out)
  local rows = {}
  known = {}
  for i, f in ipairs(MOCK_FRAMES) do
    -- (un texte déjà relevé et inchangé ne l'est pas deux fois ; ceux d'un onglet caché comptent aussi)
    if f._kind == "FontString" and f._text and f._text ~= "" and f._shown and f._scanned ~= f._text then
      f._scanned = f._text
      local text, size = plain(f._text), f._size or 12
      local need = widest(text, size)
      f._stretched = nil
      local l, r = RECT(f)
      local room, how
      if f._given then room, how = f._w, "largeur"
      elseif f._stretched then room, how = r - l, "ancres"
      elseif l then
        local pl, pr = RECT(f._parent)
        if pl and pr - pl > 1 then room, how = need - math.max(r - pr, pl - l, 0), "cadre" end
      end
      local lines = 1
      if room and how ~= "cadre" and not f._nowrap then
        -- plusieurs lignes permises : le mot le plus long doit tenir (les lignes en plus : main les liste à part)
        lines = LINES(text, size, room)
        need = WORD(text, size)
      end
      if room then out(i, text, size, need, room, how, lines, f._maxLines or 0) end
      -- un voisin du même cadre, posé à la même hauteur, que ce texte recouvre
      local key = l and not f._given and Height(f)
      if key then
        if not rows[f._parent] then rows[f._parent] = Neighbours(f._parent) end
        local near
        for _, other in ipairs(rows[f._parent][key] or {}) do
          if other ~= f and other._shown and (other._kind ~= "FontString" or (other._text or "") ~= "") then
            local ol, right = RECT(other)
            if ol and ol > l + 1 then near = math.min(near or ol, ol) end
          end
        end
        if near then out(-i, text, size, r, near, "voisin", 1, 0) end
      end
    end
  end
end
'''


# Le chinois n'a pas d'espaces : le jeu passe à la ligne entre deux lettres, un signe de ponctuation suit la sienne.
# (en coréen, comme ailleurs, seulement aux espaces : la mesure la plus sévère)
CHINOIS = re.compile('[“（《]*(?:[\u3400-\u9fff]|[^\u3400-\u9fff“（《，。：；！？、）》”…]+)[，。：；！？、）》”…]*|.')


def bouts_de(mot):
    """Les morceaux entre lesquels le jeu peut passer à la ligne : le mot entier s'il n'a pas de lettre chinoise."""
    return CHINOIS.findall(mot) if re.search('[\u3400-\u9fff]', mot) else [mot]


def releve(langue, police):
    """{(fenêtre, numéro du texte): (texte, taille, besoin, place, comment, lignes, lignes permises)} de toutes les fenêtres ouvertes."""
    rt = lua51.LuaRuntime(encoding='utf-8', unpack_returned_tuples=True)
    g = rt.globals()
    g.TOC_VERSION = re.search(r'## Version: (\S+)', lire('Lyorune.toc')).group(1)
    memoire, grande = {}, ImageFont.truetype(police, 200)

    def mesure(texte, taille):
        if texte not in memoire:
            memoire[texte] = grande.getlength(texte) / 200
        return memoire[texte] * taille

    def lignes(texte, taille, place):
        total = 0
        for morceau in texte.split('\n'):
            total += 1
            x = 0
            for mot in morceau.split(' ') if place > 0 else []:
                bouts = bouts_de(mot)
                for i, bout in enumerate(bouts):
                    fin = ' ' if i == len(bouts) - 1 else ''
                    w = mesure(bout + fin, taille)
                    if x and x + w > place + (mesure(' ', taille) if fin else 0): # (l'espace de fin ne compte pas)
                        total, x = total + 1, 0
                    x += w
        return total

    def mot_large(texte, taille):
        return max([mesure(b, taille) for mot in re.split('[ \n]+', texte) for b in bouts_de(mot)])
    g.MEASURE, g.LINES, g.WORD = mesure, lignes, mot_large
    rt.execute(lire('tests', 'mock.lua').replace('local Obj = {}\n', 'local Obj = {}\nPROTO = Obj\n', 1))
    rt.execute(SONDE)
    rt.execute('NS = {} function GetLocale() return "%s" end' % langue)
    charge = rt.eval('function(src, name) local f, err = loadstring(src, name) if not f then error(err) end f("Lyorune", NS) end')
    for toc in ('Lyorune.toc', 'Lyorune_Options/Lyorune_Options.toc'):
        for l in lire(toc).splitlines():
            if l.strip().endswith('.lua'):
                f = toc[:toc.rfind('/') + 1] + l.strip().replace('\\', '/')
                charge(lire(f), '@' + f)
    vus = {}

    def note(i, texte, taille, besoin, place, comment, nb, permis):
        cle = (page[0], i)
        vus[cle] = (texte, taille, besoin, place, comment, nb, permis)
    page = ['']
    g.NOTE = note
    if langue != 'frFR' and not rt.eval('NS.translations["%s"]' % langue):
        sys.exit('%s : langue inconnue de Lyorune (Z.languages, dossier Locales).' % langue)
    rt.execute('function NS:Log(kind, text) FAUTE = tostring(kind) .. " : " .. tostring(text) end') # rien n'est avalé
    rt.execute('FireEvent("ADDON_LOADED", "Lyorune") FireEvent("PLAYER_LOGIN")')
    for nom, code in FENETRES(rt):
        page[0] = nom
        ok, err = rt.eval('function(src) local f, e = loadstring(src) if not f then return false, e end local ok, err = pcall(f) return ok, tostring(err) end')(code)
        faute = err if not ok else g.FAUTE
        if faute:
            print('ATTENTION, %s, fenêtre « %s » mal ouverte : %s' % (langue, nom, str(faute)[:200]))
            g.FAUTE = None
        rt.execute('SCAN(NOTE)')
    return vus


def FENETRES(rt):
    yield 'Assistant', 'NS:StartWizard()'
    yield 'Options', 'SlashCmdList.LYORUNE("") NS:OptionLabels() for _, c in ipairs(NS:OptionsWindow().chapters) do NS:OptionsWindow().Select(c.name) end'
    for nom, fonction in (('Aide et signalement', 'ShowHelp'), ('Rapport de bug', 'ShowBug'), ('Journal', 'ShowLog'), ('Nouveautés', 'ShowNews'),
                          ('Répartition des soigneurs', 'OpenAssign'), ('Répartition des buffs', 'OpenBuffAssign'), ('Macros', 'OpenMacros'),
                          ('Assistant de macro', 'OpenMacroWizard'), ('Import de macro', 'OpenMacroImport'), ('Performances', 'ShowMeasure'),
                          ('Placement', 'OpenPlacement'), ('Mode test', 'TogglePreview')):
        yield nom, 'NS:%s()' % fonction
    # Talents de soin : le jeu donne des talents au personnage, puis un build regardé, suivi, et des points hors du build
    yield 'Talents de soin', '''local Z = NS local nodes = Z.healTrees[Z.class].nodes
      TALENTS, FREE = {}, 5
      C_ClassTalents = { GetActiveConfigID = function() return 7 end }
      C_Traits = { GetConfigInfo = function() return { treeIDs = { 1 } } end, GetTreeCurrencyInfo = function() return { { quantity = FREE } } end,
        GetGroupDisplayInfoByTreeID = function() local g = {} for id in pairs(Z.classTrees[Z.class]) do g[#g + 1] = { groupID = id, displayName = "Restauration" } end return g end,
        GetTreeNodes = function() local ids = {} for id in pairs(nodes) do ids[#ids + 1] = id end return ids end,
        GetNodeInfo = function(_, id) return { entryIDs = { id }, ranksPurchased = TALENTS[id] or 0, maxRanks = nodes[id][2] } end,
        GetEntryInfo = function(_, id) return { definitionID = id } end, GetDefinitionInfo = function(id) return { spellID = nodes[id][1] } end,
        ConfigHasStagedChanges = function() return false end }
      Z:OpenTalents()'''
    yield 'Talents, build suivi', 'local w = NS:TalentsWindow() if w.follow:IsShown() then w.follow:Click() w.all:Click() end'
    yield 'Talents, hors du build', 'local w = NS:TalentsWindow() w.ask:Hide() for id in pairs(NS.healTrees[NS.class].nodes) do TALENTS[id] = 1 end FREE = 0 FireEvent("TRAIT_CONFIG_UPDATED", 7)'
    yield 'Visite', 'NS:StartTutorial()'
    for carte in range(2, 12): # une carte après l'autre, jusqu'à la dernière
        yield 'Visite, carte %d' % carte, 'if NS:TutorialRunning() then CARTE = CARTE or (function() for _, f in ipairs(MOCK_FRAMES) do if f.progress and f.next and f.back and f.body then return f end end end)() assert(CARTE, "carte introuvable") CARTE.next:Click() end'


def main():
    p = argparse.ArgumentParser()
    p.add_argument('langue')
    p.add_argument('--police', required=True)
    p.add_argument('--police-langue', help="police de la traduction, si l'autre n'a pas ses lettres (coréen : malgun.ttf de Windows ; chinois : msyh.ttc, msjh.ttc pour le traditionnel)")
    p.add_argument('--tout', action='store_true')
    p.add_argument('--lignes', action='store_true')
    a = p.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    with concurrent.futures.ProcessPoolExecutor(2) as groupe: # les deux langues à la fois
        fr, autre = groupe.map(releve, ('frFR', a.langue), (a.police, a.police_langue or a.police))
    print('%d textes mesurés (%d en français)' % (len(autre), len(fr)))
    if abs(len(autre) - len(fr)) > 20:
        print('ATTENTION : les deux langues ne créent pas les mêmes textes, la comparaison avec le français est moins sûre')
    deja, compte = set(), 0
    for (page, i), (texte, taille, besoin, place, comment, nb, permis) in autre.items():
        ref = fr.get((page, i))
        trop = besoin > place + 1 or permis and nb > permis
        trop_fr = ref and (ref[2] > ref[3] + 1 or ref[6] and ref[5] > ref[6])
        if not trop or trop_fr and not a.tout or (texte, round(place)) in deja:
            continue
        deja.add((texte, round(place)))
        compte += 1
        print('%-34s %4d px pour %4d (%s%s)  %s  <- %s' % (page[:34], besoin, place, comment, ', %d lignes' % nb if nb > 1 else '',
                                                        texte.replace('\n', ' / ')[:90], (ref[0] if ref else '?').replace('\n', ' / ')[:60]))
    print('%d textes trop longs' % compte)
    if a.lignes:
        print('Textes qui prennent une ligne de plus que le français (sans gravité si leur page suit la hauteur du texte) :')
        for cle, (texte, _, _, place, comment, nb, _) in autre.items():
            ref = fr.get(cle)
            if ref and comment not in ('cadre', 'voisin') and nb > ref[5] and texte not in deja:
                deja.add(texte)
                print('%-26s %d -> %d lignes  %s' % (cle[0][:26], ref[5], nb, texte.replace('\n', ' / ')[:110]))


if __name__ == '__main__':
    main()
