#!/usr/bin/env python3
# The v82 card rebalance: edits the web build's card table in place, from a clean copy of v81.
# usage: rebalance.py <v81 index.html> <out index.html>
# Each entry changes only what it names: a/h/c numbers, kw list, and (fx) one effect from the table below, whose code
# is written in a form tools/cardart/export_cards.py can translate for Descent.
import re, sys

def fx(kind, *v):
    t = {
     'across': (lambda n: ('arrive', f'Arrive: Deal {n} damage to the unit across from it.', f"(s,l)=>{{ if (G.p[1-s].lanes[l]) dealUnit(1-s,l,{n}); }}")),
     'freeze': (lambda: ('arrive', 'Arrive: Freeze the unit across from it.', "(s,l)=>{ if (G.p[1-s].lanes[l]) freezeUnit(1-s,l); }")),
     'freezeall': (lambda: ('arrive', 'Arrive: Freeze each enemy unit.', "(s)=>eachUnit(1-s,(u,l)=>freezeUnit(1-s,l))")),
     'burn': (lambda: ('arrive', 'Arrive: Set the unit across from it Burning.', "(s,l)=>{ if (G.p[1-s].lanes[l]){ slashFX(uk(1-s,l),'fire'); setStatus(1-s,l,'burn'); } }")),
     'poison': (lambda: ('arrive', 'Arrive: Poison the unit across from it.', "(s,l)=>{ if (G.p[1-s].lanes[l]){ slashFX(uk(1-s,l),'poison'); setStatus(1-s,l,'poison'); } }")),
     'burnall': (lambda: ('arrive', 'Arrive: Set every enemy unit Burning.', "(s)=>eachUnit(1-s,(u,l)=>setStatus(1-s,l,'burn'))")),
     'poisonall': (lambda: ('arrive', 'Arrive: Poison every enemy unit.', "(s)=>eachUnit(1-s,(u,l)=>setStatus(1-s,l,'poison'))")),
     'sweep': (lambda n: ('arrive', f'Arrive: Deal {n} damage to each enemy unit.', f"(s)=>eachUnit(1-s,(u,l)=>dealUnit(1-s,l,{n}))")),
     'face': (lambda n: ('arrive', f'Arrive: Deal {n} damage to the enemy hero.', f"(s)=>dealHero(1-s,{n})")),
     'draw': (lambda n: ('arrive', 'Arrive: Draw a card.' if n == 1 else f'Arrive: Draw {n} cards.', f"(s)=>draw(s,{n})")),
     'heal': (lambda n: ('arrive', f'Arrive: Heal your hero {n}.', f"(s)=>heal(s,{n})")),
     'power': (lambda n: ('arrive', f'Arrive: Your other units get +{n} power.', f"(s,l)=>buffOthers(s,l,{n},0)")),
     'falldraw': (lambda: ('fall', 'Fall: Draw a card.', "(s)=>draw(s,1)")),
     'fallface': (lambda n: ('fall', f'Fall: Deal {n} damage to the enemy hero.', f"(s)=>dealHero(1-s,{n})")),
     'fallthrall': (lambda: ('fall', 'Fall: Summon a 2/1 Risen Thrall in its lane.', "(s,l)=>summon(s,l,'thrall')")),
     'fallsapling': (lambda: ('fall', 'Fall: Summon a 1/1 Sapling with Guard in its lane.', "(s,l)=>summon(s,l,'sapling')")),
    }[kind]
    return t(*v)

U = lambda a=None, h=None, c=None, kw=None, f=None: dict(a=a, h=h, c=c, kw=kw, fx=f)
E = {
 # ---- Ember: the weakest faction (40% against the field)
 'duelist': U(3,3), 'witch': U(2,4), 'drake': U(4,4),
 'c_ronin': U(3,2,f=fx('face',1)), 'c_minotaur': U(6,4), 'em_orcwar': U(5,2), 'dh_gunner': U(2,3,f=fx('across',2)),
 'fp_berserker': U(4,1), 'em_redcape': U(2,2,f=fx('face',1)), 'fp_gladiator': U(4,3,f=fx('across',1)),
 'em_dragonknight': U(4,3,kw=['rush','flying']), 'uw_archer': U(3,2), 'tb_frostbeast': U(3,2,kw=['rush'],f=fx('freeze')),
 'em_shrine': U(4,2), 'w_infernowitch': U(3,3,f=fx('burnall')), 'w_flamesorc': U(3,3,f=fx('burn')), 'c_flameadept': U(2,2,2),
 'w_dragonqueen': U(5,5,f=fx('face',2)), 'w_dragonmage': U(2,4,kw=['reach','burn']), 'w_pyra': U(3,3,f=fx('sweep',1)),
 'uw_brute': U(4,5), 'w_dragonguard': U(3,5,kw=['guard','burn']), 'fp_executioner': U(4,3),
 'cw_warrior': U(3,2,kw=['rush','shield']), 'dw_moonsam': U(2,4,kw=['rush','guard']), 'mindengine': U(c=3), 'overload': U(c=3),
 'em_shaman': U(3,4), 'tb_dragonrite': U(c=2), 'tb_oath': U(c=1), 'dm_arachne': U(3,3), 'dh_lilwiz': U(1,1),
 # ---- Grove
 'griffin': U(4,3,kw=['rush','flying']), 'c_shield': U(1,4,kw=['guard','armor']), 'gr_satyr3': U(3,4,f=fx('heal',3)), 'fp_hart': U(3,4,kw=['renew']),
 'fp_hunter': U(4,3), 'gv_ranger': U(2,3), 'gv_grizzly': U(6,7), 'tb_netter': U(1,3), 'tb_deckhand': U(2,2,f=fx('falldraw')),
 'gv_ranger2': U(1,3,1), 'gv_lunar': U(2,3,f=fx('draw',1)), 'gv_druid': U(3,5,f=fx('heal',4)), 'gv_butterfly': U(1,2,f=fx('draw',1)),
 'fp_bear': U(5,7), 'c_captain': U(4,6), 'gr_turtle': U(3,8), 'w_root': U(4,4,f=fx('fallsapling')), 'w_lyrien': U(3,3,f=fx('draw',1)),
 'w_coralhunt': U(3,2,kw=['rush','reach']), 'w_snowleo': U(3,2,kw=['rush','shield']), 'tb_enchantress': U(4,4,5,f=fx('freezeall')),
 'gv_fairyq': U(4,4), 'gv_thorn': U(4,5), 'fp_alpha': U(4,5), 'c_golem': U(6,9), 'spiderq': U(5,7), 'xx_herbalist': U(2,4), 'yeti': U(5,8), 'gv_nature': U(2,3),
 # ---- Gloom
 'c_gravearcher': U(1,4,kw=['reach']), 'c_nightwolf': U(4,3,kw=['drain','shield']), 'gl_vgirl': U(3,3,kw=['drain','poison']),
 'gl_panther': U(3,2,kw=['undertow','drain']), 'fp_warlock': U(3,3), 'fp_deathknight': U(4,4,kw=['undertow']), 'sk_duelist': U(3,3),
 'gl_phantom': U(1,1,kw=['flying']), 'tb_hatch': U(1,2), 'ud_king': U(4,4,f=fx('fallthrall')), 'ud_medusa': U(3,4,f=fx('poisonall')),
 'ud_bat': U(1,3,kw=['flying','drain']), 'ud_zombie': U(3,3,f=fx('fallface',2)), 'ud_mage': U(3,4,f=fx('across',2)),
 'gl_shadowsorc': U(3,2,f=fx('face',2)), 'gl_raven': U(3,3,kw=['flying'],f=fx('falldraw')), 'w_imp': U(3,1), 'w_succubus': U(3,3,f=fx('freeze')),
 'w_bloodpriest': U(2,4,f=fx('heal',2)), 'w_bonechamp': U(4,5,kw=['guard'],f=fx('fallthrall')), 'w_gothknight': U(2,5,kw=['guard','drain']),
 'w_gothwitch': U(3,2,kw=['drain','reach']), 'w_eclipse': U(3,3), 'tb_maelstrom': U(c=4), 'miasma': U(c=2), 'fp_ghost': U(1,2),
 'el_nightguard': U(2,4), 'ud_zgirl': U(2,3), 'c_bonespear': U(3,4), 'my_reaper': U(4,5), 'lg_demon': U(4,4), 'dk_archdemon': U(4,4), 'fm_demonlord': U(5,5),
 # ---- Dawn
 'dw_sentinel': U(3,4), 'fp_watchcap': U(3,4,kw=['guard','reach'],f=fx('across',1)), 'dw_holyknight': U(4,3,f=fx('heal',3)), 'w_halo': U(3,4,kw=['guard','renew']),
 'xx_jadesword': U(4,3,f=fx('heal',3)), 'dw_guard': U(1,6,kw=['guard','armor']), 'dw_nun2': U(1,4,f=fx('heal',3)), 'gm_ember': U(4,5,f=fx('across',2)),
 'dw_solarknight': U(4,4,kw=['guard','shield','reach']), 'w_dawnarcher': U(2,3,f=fx('across',2)), 'w_stormangel': U(4,3,f=fx('sweep',1)),
 'w_templar': U(4,3,kw=['shield','renew']), 'w_lion': U(5,5,kw=['guard','renew']), 'w_valkyrie': U(4,2,kw=['flying','shield']), 'w_stellar': U(1,2,f=fx('draw',2)),
 'w_recruit': U(1,1,kw=['guard','shield']), 'w_princess': U(3,4,kw=['shield'],f=fx('draw',1)), 'dawn_oracle': U(3,5), 'citadel': U(c=3),
 'fp_steamsentinel': U(3,3), 'dw_girl': U(1,3), 'sanctuary': U(c=2), 'my_serpent': U(4,5), 'fp_goldpal': U(3,5), 'fp_sunking': U(4,7), 'fp_smith': U(1,3),
 # ---- Burrowkin
 'rt_gray': U(1,1,kw=['guard','kin']), 'rt_brown': U(2,1,kw=['rush','poison']), 'w_rabbit': U(1,1,f=fx('draw',1)), 'bw_mushroom': U(2,2,f=fx('poison')),
 'bw_scorpion': U(1,2,1), 'bw_falcon': U(3,2), 'bw_tomb': U(2,6,kw=['guard','poison']), 'w_wolfranger': U(3,2,kw=['reach','kin'],f=fx('across',1)),
 'w_bear': U(4,4,kw=['kin']), 'w_cat': U(3,1), 'w_gruk': U(4,3,kw=['rush']), 'dn_dilo': U(3,3), 'bw_cobra': U(2,4), 'bk_lilyknight': U(3,4), 'my_knight': U(4,6),
}
# second look: what the first pass left behind
E.update({'fm_slime': U(1,3,f=fx('falldraw')), 'fn_faun': U(2,1), 'dw_lion': U(6,5), 'gl_witch': U(4,5), 'gl_goldbones': U(4,4), 'sg_apprentice': U(2,4),
 'gv_moonleaf': U(2,2,kw=['rush','poison']), 'gl_vamphuntress': U(3,2,kw=['rush','reach']), 'gl_kitsune': U(2,2), 'sk_seeker': U(2,1,kw=['rush','drain']), 'w_abyssassassin': U(3,2), 'w_choir': U(2,5), 'w_herald': U(5,4), 'w_owl': U(2,3,kw=['flying'])})
# third look, after 60,000 more games: Grove and Ember starters up a touch, Gloom and Dawn down one, the last outliers in
E.update({'archer': U(2,3), 'titan': U(6,6), 'sg_archer': U(4,5), 'drums': U(c=1), 'colossus': U(5,6), 'fg_golem': U(4,6), 
 'dw_jinn': U(4,5), 'tb_frostqueen': U(3,4), 'c_golem': U(6,8), 'gv_titan': U(5,8), 'fp_bear': U(5,6), 'dm_hellwing': U(3,3), 'lg_mummy': U(2,5), 'rt_white': U(2,3), 'fp_shaman': U(1,4,f=fx('heal',5)),
 'gv_puma': U(2,5), 'repairs': U(c=1), 'dw_healer': U(2,4), 'dawn_blade': U(2,3), 'gl_demon': U(5,3), 'w_vexara': U(4,4)})
# fourth look, through the web build's own rival (web_sim.js, 43,200 games with the Valley in): Burrowkin and the Valley up
E.update({'an_owl': U(2,3), 'an_frog': U(1,4)})
# the Valley's cards are written differently, so they're changed by their own words
V = [("_U('v_alex','Alex',2,3,1,", "_U('v_alex','Alex',2,3,2,"), ("_U('v_sam','Sam',2,2,1,", "_U('v_sam','Sam',2,2,2,"), ("_U('v_jas','Jas',1,1,1,", "_U('v_jas','Jas',1,1,2,"), ("_U('v_pierre','Pierre',2,1,2,", "_U('v_pierre','Pierre',2,1,3,"),
 ("_U('v_haley','Haley',2,2,2,", "_U('v_haley','Haley',2,2,3,"), ("_U('v_marlon','Marlon',4,4,3,", "_U('v_marlon','Marlon',4,4,5,"), ("_U('v_shane','Shane',2,3,1,", "_U('v_shane','Shane',2,3,2,"), ("_U('v_kent','Kent',3,3,2,", "_U('v_kent','Kent',3,3,3,"),
 ("_U('v_robin','Robin',4,3,4,", "_U('v_robin','Robin',4,3,3,"), ("_C('v_pumpkin','Pumpkin',3,3,", "_C('v_pumpkin','Pumpkin',3,2,"), ("_C('v_starfruit','Starfruit',4,3,", "_C('v_starfruit','Starfruit',4,2,"), ("_S('v_warp','Warp Totem',1,", "_S('v_warp','Warp Totem',0,")]
# found by name, because their ids aren't obvious
N = {
 'Hex-Cat Familiar': U(2,3,kw=['flying','poison']),
 'Shepherd Girl': U(2,4), 'Highforest Swordmaiden': U(3,3,kw=['rush','shield']), 'Vineblade Dancer': U(2,3,kw=['rush','poison']),
 'Tiger Samurai': U(3,4,kw=['rush','guard']), 'Greymane Werewolf': U(4,3,kw=['rush','renew']), 'King Jab': U(3,4,kw=['rush','shield']),
 'Venom Mistress': U(3,2), 'Shambling Corpse': U(2,1), 'Shadow Phantom': U(1,2,kw=['flying','shield']), 'Shadow Ninja Master': U(2,2,kw=['undertow','poison']),
 'Shadow Twinblade': U(3,2,kw=['rush','poison']), 'Bone Runner': U(1,1,kw=['rush','drain']), 'Marigold Guardian': U(1,4,kw=['guard','poison']),
 'Lilith of the Blades': U(3,3,kw=['flying','drain']), 'Kael the Shadow Rogue': U(3,1), 'Frost Guardian': U(2,4,f=fx('freeze')), 'Stoneheart Golem': U(2,7,kw=['guard','armor']),
 'Steam Knight': U(4,4), 'Venomclaw Crab': U(2,4), 'Fox Shadowblade': U(1,2,kw=['rush','shield']), 'Spirit Wolf Shaman': U(2,3,f=fx('power',1)), 'Fenr the Wolf Ranger': U(2,4,kw=['kin','guard']),
}
# whole replacements inside one line: (id, old, new)
S = [
 ('arcbolt', 'Deal 2 damage to an enemy unit.', 'Deal 3 damage to an enemy unit.'), ('arcbolt', 'hit(tg,2)', 'hit(tg,3)'),
 ('w_herald', "Deal 2 damage", "Deal 3 damage"), ('w_herald', "dealUnit(1-s,l,2)", "dealUnit(1-s,l,3)"), 
 ('my_kraken', "Deal 3 damage", "Deal 2 damage"), ('my_kraken', "dealUnit(1-s,l,3)", "dealUnit(1-s,l,2)"),
 ('aetherstaff', "+2/+0 and Reach", "+2/+2 and Reach"), ('aetherstaff', "h:0", "h:2"),
 ('sg_mist', "x:'Your Shadowstep units get +1/+1 and Shield.'", "x:'Your Shadowstep units get +1/+1 and Shield. Draw a card.'"),
 ('sg_mist', "cast:(s)=>eachUnit(s,", "cast:(s)=>{ eachUnit(s,"), ('sg_mist', "'+1/+1','buff'); } })", "'+1/+1','buff'); } }); draw(s,1); }"),
 ('bow', "+1/+1 and Reach", "+1/+2 and Reach"), ('bow', "a:1,h:1", "a:1,h:2"), ('flashfire', "Deal 4 damage", "Deal 5 damage"), ('flashfire', "hit(tg,4)", "hit(tg,5)"),
 ('fangtotem', "+2/+1 and Drain", "+2/+0 and Drain"), ('fangtotem', "a:2,h:1", "a:2,h:0"), ('voidlens', "+2/+2 and Flying", "+2/+1 and Flying"), ('voidlens', "a:2,h:2", "a:2,h:1"),
 ('tb_dragonrite', "can attack this turn.", "can attack this turn. Draw a card."), ('tb_dragonrite', "'+2/+1'); }", "'+2/+1'); draw(s,1); }"),
]

def grab_end(s, i):      # end of the value that starts at s[i], at bracket depth 0
    d = 0; q = ''
    while i < len(s):
        ch = s[i]
        if q:
            if ch == '\\': i += 1
            elif ch == q: q = ''
        elif ch in '\'"`': q = ch
        elif ch in '({[': d += 1
        elif ch in ')}]':
            if d == 0: return i
            d -= 1
        elif ch == ',' and d == 0: return i
        i += 1
    return i

def drop(body, key):
    m = re.search(r'(^|,)' + key + r':', body)
    if not m: return body
    e = grab_end(body, m.end())
    return body[:m.start()] + body[e:] if m.group(1) else body[e + 1:]

def main(src, out):
    lines = open(src).read().split('\n')
    at, name = {}, {}
    for i, l in enumerate(lines):
        m = re.match(r"^  (\w+):\{(.*)\}(,?)$", l)
        if m and re.search(r"\bt:'(unit|spell|gear)'", m[2]) and 'token:1' not in m[2]:
            at[m[1]] = i
            nm = re.search(r"\bn:(?:'((?:[^'\\]|\\.)*)'|\"([^\"]*)\")", m[2]); name[(nm[1] or nm[2]).replace("\\'", "'")] = m[1]
    ed = dict(E)
    for n, v in N.items():
        assert n in name, n
        assert name[n] not in ed, n
        ed[name[n]] = v
    for k, v in ed.items():
        assert k in at, k
        m = re.match(r"^  (\w+):\{(.*)\}(,?)$", lines[at[k]]); b = m[2]
        for f in ('c', 'a', 'h'):
            if v[f] is not None:
                b, n = re.subn(r'(^|,)' + f + r':-?\d+', lambda q: f'{q[1]}{f}:{v[f]}', b, count=1); assert n == 1, (k, f)
        if v['kw'] is not None:
            b = drop(b, 'kw'); b = re.sub(r'(,h:-?\d+)', lambda q: q[1] + ',kw:[' + ','.join(f"'{x}'" for x in v['kw']) + ']', b, count=1)
        if v['fx']:
            for z in ('arrive', 'fall', 'x'): b = drop(b, z)
            hook, x, code = v['fx']; b += f",x:'{x}',{hook}:{code}"
        lines[at[k]] = f"  {k}:{{{b}}}{m[3]}"
    for k, a, z in S:
        assert a in lines[at[k]], (k, a, lines[at[k]])
        lines[at[k]] = lines[at[k]].replace(a, z)
    html = '\n'.join(lines)
    # Dark Pact: once a round, not once on each player's turn (66% of mirror games is too many)
    for a, z in [("the first time each turn one of your units falls,", "the first time each round one of your units falls,"), ("G.p[0].pact = false; G.p[1].pact = false;", "p.pact = false;")]: assert html.count(a) == 1, a; html = html.replace(a, z)
    for a, z in V: assert html.count(a) == 1, a; html = html.replace(a, z)
    html = html.replace("flashfire:4, siphon:2, smite:3, blastcharge:2, arcbolt:2,", "flashfire:5, siphon:2, smite:3, blastcharge:2, arcbolt:3,"); assert "arcbolt:3" in html
    a = "t = /gorgon|troll|ooze|imp\\b|witch|assassin/i.test(n) ? null : 'undead';"; assert a in html
    html = html.replace(a, "t = /panther|steed/i.test(n) ? 'beast' : /gorgon|troll|ooze|imp\\b|witch|assassin|slayer|hunter|huntress|kraken|viper|mistress|thief|rogue|sniper|hatchling/i.test(n) ? null : 'undead';")
    # the rival weighs the new effects by reading what the card says, so no id list to keep up
    a = "  return sc + Math.random()*2;\n}"; assert html.count(a) == 1
    html = html.replace(a, """  if (V82FX.has(id)){ const tx = c.x||'', foes = G.p[1-s].lanes.filter(Boolean).length, own = G.p[s].lanes.filter(Boolean).length;
    if (across && /across/.test(tx)) sc += 5; if (/^Arrive: (Draw|Heal)/.test(tx)) sc += 3; if (/(each|every) enemy/.test(tx)) sc += foes*3; if (/other units/.test(tx)) sc += own*3; if (/enemy hero/.test(tx) && c.arrive) sc += 2; }
""" + a)
    ids = [k for k, v in ed.items() if v['fx']]
    html = html.replace("function laneScore(s,id,l){", "const V82FX = new Set(" + repr(ids).replace(' ', '') + ");\nfunction laneScore(s,id,l){", 1)
    html, n = re.subn(r'(Arrive|Fall): Restore (\d+) life to your hero', r'\1: Heal your hero \2', html); print(n, 'lines reworded')      # one way of saying it
    open(out, 'w').write(html)
    print(len(ed), 'cards changed')
    return ed
if __name__ == '__main__': main(sys.argv[1], sys.argv[2])
