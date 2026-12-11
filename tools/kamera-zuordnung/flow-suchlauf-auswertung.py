import csv,json,collections,math,sys,glob
S=sys.argv[1]
rows=list(csv.DictReader(open(f'{S}/suchlauf.tsv'),delimiter='\t'))
kat={e['key']:e for e in json.load(open('catalog/gymtavo.json'))['exercises']}
zu=json.load(open('data/koerperbild/zuordnung.json'))
fz=json.load(open('data/koerperbild/flow-zuordnung.json'))
sg=json.load(open('data/koerperbild/seitlich-geprueft.json'))
zyk={l.split()[0]:int(l.split()[3]) for l in open(f'{S}/zyklen.txt')}
zyk['bw_skater_jump']=2
for k in ['bw_march_in_place','bw_standing_knee_raise','bw_straight_punch','bw_bicycle_crunch','bw_thread_the_needle','kb_triceps_extension_overhead']: zyk[k]=2  # Kontaktbogen 11.12.
UNKLAR={'kb_push_press','kb_row_supported','kb_row_bent_single'}  # Seitwechsel-Sprung: ein Bildzyklus, zwei Spruenge (Bericht 29.11.)
# Gruppen: Profil, Signale in Vorzugsreihenfolge, Seite
ST=('ganzkoerper_stehend',['knie','huefte','hueft_hoehe','knie_zu_schulter'])
HINGE=('ganzkoerper_stehend',['huefte','hand_hoehe','knie'])
ARM=('oberkoerper',['ellbogen','schulter','hand_hoehe'])
ARMSCH=('oberkoerper',['schulter','ellbogen','hand_hoehe'])
LH=('liegend',['huefte','knie','hueft_hoehe','fuss_hoehe','knie_zu_schulter','fuss_zu_schulter'])
BR=('liegend',['becken_hoehe','huefte','hueft_hoehe'])  # Bruecken: Becken ohne sichere Huefte (11.12.)
DB=('liegend',['schulter_knie_fuss','huefte','knie'])  # Dead Bug: Bein streckt, Huefte fehlt
LCR=('liegend',['schulter','huefte','hand_hoehe','ellbogen'])
LARM=('liegend',['ellbogen','schulter','hand_hoehe'])
SB=('stuetz_boden',['ellbogen','schulter','huefte'])
SBB=('stuetz_boden',['huefte','knie','knie_zu_schulter','fuss_hoehe','fuss_zu_schulter','hueft_hoehe'])
PRONE=('liegend',['schulter','ellbogen','hand_hoehe','huefte'])
CARDIO=('ganzkoerper_stehend',['knie','huefte','knie_zu_schulter','fuss_hoehe','fuss_zu_schulter'])
ROT=('oberkoerper',['haende_seitlich','schulter','ellbogen'])
G={
 'band_fire_hydrant':SBB,'band_glute_bridge':BR,'band_lateral_walk':CARDIO,'band_pull_apart':ARMSCH,'band_squat':ST,
 'band_supine_hip_abduction':LH,'bw_back_extension_floor':('liegend',['huefte','schulter']),'bw_bicycle_crunch':LH,'bw_bird_dog':SBB,
 'bw_burpee_jump':('ganzkoerper_stehend',['hand_hoehe']),'bw_burpee_slow':('ganzkoerper_stehend',['hand_hoehe']),
 'bw_butt_kicks':CARDIO,'bw_calf_raise':('ganzkoerper_stehend',['hueft_hoehe','fuss_hoehe','knie']),'bw_clamshell':LH,'bw_crunch':LCR,
 'bw_dead_bug':DB,'bw_donkey_kick':SBB,'bw_forward_lunge':ST,'bw_glute_bridge':BR,'bw_glute_bridge_long':BR,
 'bw_glute_bridge_march':BR,'bw_glute_bridge_single':BR,'bw_high_kicks':('ganzkoerper_stehend',['fuss_zu_schulter']),
 'bw_inchworm':('ganzkoerper_stehend',['hand_hoehe','huefte']),'bw_jumping_jack':('oberkoerper',['schulter']),'bw_lateral_lunge':ST,
 'bw_leg_raise_lying':LH,'bw_march_in_place':CARDIO,'bw_mountain_climber':('stuetz_boden',['knie_zu_schulter']),
 'bw_pike_pushup':SB,'bw_plank_shoulder_tap':('stuetz_boden',['ellbogen','schulter','hand_hoehe']),'bw_prone_lat_pull':PRONE,'bw_prone_row':PRONE,
 'bw_pushup':SB,'bw_pushup_close':SB,'bw_pushup_knee':SB,'bw_reverse_crunch':LH,'bw_reverse_fly_prone':PRONE,'bw_reverse_lunge':ST,
 'bw_russian_twist':('oberkoerper',['haende_seitlich']),'bw_side_adduction':LH,'bw_side_leg_raise':LH,'bw_single_leg_rdl':HINGE,
 'bw_skater_jump':('ganzkoerper_frontal',['fuss_hoehe']),'bw_squat':ST,'bw_squat_floor_touch':ST,'bw_squat_jump':ST,'bw_squat_pulse':ST,
 'bw_standing_cross_knee':CARDIO,'bw_standing_knee_raise':CARDIO,'bw_step_jack':('ganzkoerper_frontal',['schulter','knie','fuss_hoehe']),
 'bw_step_touch':CARDIO,'bw_straight_punch':ARM,'bw_supine_heel_tap':LH,'bw_thread_the_needle':('stuetz_boden',['schulter','hand_hoehe','ellbogen']),
 'bw_toe_tap_forward':CARDIO,'bw_v_up':LH,'bw_y_raise_prone':PRONE,'bw_scissor_kicks':LH,'bw_flutter_kicks':LH,
 'db_bench_press':LARM,'db_calf_raise':('ganzkoerper_stehend',['hueft_hoehe','fuss_hoehe','knie']),'db_calf_raise_single':('ganzkoerper_stehend',['hueft_hoehe','fuss_hoehe','knie']),
 'db_cross_hammer':ARM,'db_crunch_chest_loaded':LCR,'db_curl_standing':ARM,'db_floor_fly':LARM,'db_floor_press':LARM,
 'db_front_hold_march':CARDIO,'db_glute_bridge':BR,'db_goblet_squat':ST,'db_hammer_curl':ARM,'db_lateral_lunge':ST,
 'db_lateral_raise':ARMSCH,'db_press_standing':ARM,'db_pullover':LARM,'db_reverse_curl':ARM,'db_reverse_fly':ARMSCH,
 'db_reverse_lunge':ST,'db_romanian_deadlift':HINGE,'db_row_bent':ARM,'db_row_supported':ARM,'db_russian_twist':ROT,
 'db_side_bend':ROT,'db_step_up':ST,'db_sumo_squat':ST,'db_triceps_extension_floor':LARM,'db_triceps_lying':LARM,
 'db_triceps_overhead':ARM,'db_wood_chop_high_low':('oberkoerper',['hand_hoehe','haende_seitlich','schulter']),
 'kb_clean':('ganzkoerper_stehend',['ellbogen','huefte','hand_hoehe']),'kb_deadlift':HINGE,'kb_floor_press_single':LARM,'kb_goblet_curl':ARM,
 'kb_goblet_squat':ST,'kb_halo':ROT,'kb_press_single':ARM,'kb_push_press':ARM,'kb_reverse_lunge':ST,'kb_row_bent_single':ARM,
 'kb_row_supported':ARM,'kb_russian_twist':ROT,'kb_single_leg_rdl':HINGE,'kb_swing':HINGE,'kb_triceps_extension_overhead':ARM,
 'kb_windmill':('ganzkoerper_stehend',['huefte','hand_hoehe','haende_seitlich']),
}
HALTEN={'bw_plank','bw_plank_knee','bw_side_plank_knee','bw_hollow_hold','bw_child_pose','bw_squat_hold','bw_hip_90_90_hold','bw_crunch_hold','kb_suitcase_carry'}
# Blick aus dem Skelett: Schulterbreite / Rumpf
def blick(k):
    d=json.load(open(f'data/koerperbild/skelette/{k}.skelett.json'))
    v=[]
    for b in d['bilder']:
        if not b: continue
        try:
            sl,sr,h,w=b['schulterL'],b['schulterR'],b['hals'],b['wurzel']
        except KeyError: continue
        if min(sl[2],sr[2],h[2],w[2])<0.3: continue
        r=math.dist(sl[:2],sr[:2])/max(1e-6,math.dist(h[:2],w[:2]))
        v.append(r)
    if not v: return None
    v.sort(); return v[len(v)//2]
by=collections.defaultdict(list)
for r in rows: by[r['key']].append(r)
flows=collections.defaultdict(set)
for f in glob.glob('tools/flow-import/flows/*.json'):
    d=json.load(open(f))
    for s in d['schritte']: flows[s['uebung']].add(d['key'])
out=[]
for k in sorted(by):
    rs=by[k]; L=int(rs[0]['durchlaeufe']); E=zyk[k]*L
    b=blick(k); bl='?' if b is None else ('frontal' if b>0.45 else ('seitlich' if b<0.2 else 'schräg'))
    if k in UNKLAR:
        out.append(dict(key=k,ergebnis='unklar',L=L,E=None,blick=bl,flows=len(flows[k]))); continue
    if k in HALTEN:
        out.append(dict(key=k,ergebnis='halten',L=L,E=None,blick=bl,flows=len(flows[k]))); continue
    prof,sigs=G[k]
    best=None
    for rank,s in enumerate(sigs):
        cand=[r for r in rs if r['profil']==prof and r['signal']==s]
        ok=[r for r in cand if abs(int(r['gezaehlt'])-E)<=max(1,E//10) and float(r['erkannt'])>=0.8]
        if ok:
            # Vorzug: Seite, bei der beide Beginn-Varianten bestehen
            gruppen=collections.defaultdict(list)
            for r in ok: gruppen[r['seite']].append(r)
            seite=max(gruppen,key=lambda x:(len(gruppen[x]), x==('jede' if zyk[k]==2 else 'beide')))
            r=min(gruppen[seite],key=lambda r:abs(int(r['gezaehlt'])-E))
            best=(rank,r,len(gruppen[seite])); break
    if best:
        rank,r,n=best
        out.append(dict(key=k,ergebnis='bestanden',profil=prof,signal=r['signal'],seite=r['seite'],beginnt=r['beginnt'],gezaehlt=int(r['gezaehlt']),E=E,L=L,erkannt=float(r['erkannt']),robust=n==2,rang=rank,blick=bl,flows=len(flows[k])))
    else:
        # bester Fehlversuch im Profil
        cand=[r for r in rs if r['profil']==prof and r['signal'] in sigs]
        r=min(cand,key=lambda r:(abs(int(r['gezaehlt'])-E), -float(r['erkannt'])))
        out.append(dict(key=k,ergebnis='durchgefallen',profil=prof,signal=r['signal'],seite=r['seite'],beginnt=r['beginnt'],gezaehlt=int(r['gezaehlt']),E=E,L=L,erkannt=float(r['erkannt']),blick=bl,flows=len(flows[k])))
json.dump(out,open(f'{S}/auswertung.json','w'),ensure_ascii=False,indent=1)
c=collections.Counter(o['ergebnis'] for o in out); print(c)
for o in out:
    if o['ergebnis'] in ('halten','unklar'): print(f"{o['key']:30} {o['ergebnis'].upper()} {o['blick']}"); continue
    print(f"{o['key']:30} {o['ergebnis']:13} {o['profil']}/{o['signal']}/{o['seite']}/{o['beginnt']} {o['gezaehlt']}/{o['E']} erk={o['erkannt']:.2f} {'robust' if o.get('robust') else ''} rang={o.get('rang','')} {o['blick']} flows={o['flows']}")
