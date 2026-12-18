import subprocess,numpy as np,wave,os
SRC="/home/claude/snd_in"; OUT="/home/claude/snd_out"; SR=44100
S={"mx":"musket-explosion-6383","m82":"musket-82280","ms":"musket-shot-86526","old":"old-musket-bang-95873",
   "ge":"gun-shot-and-echo-549910","g247":"sound-effects-single-gun-shot-247124","g1":"gun-shot-1-7069","g350":"gun-shot-350315",
   "p233":"pistol-shot-233473","p278":"pistol-shot-278821","p3":"single-pistol-gunshot-3-101923","p33":"single-pistol-gunshot-33-37187",
   "tw":"arrow-twang-01-306041","sw":"arrow-swish-03-306040","br4":"bow-release-bow-and-arrow-4-101936","rh":"arrow-release-and-hit-88839",
   "rf":"arrow-release-from-bow-sound-effect-string-snap-and-projectile-304271","kg":"kiraful-go-arrow-release-sound-319709",
   "cf":"crossbow-firing-95020","cs":"crossbow-shot-85570"}
def load(key,start,dur,speed=1.0,lp=None,hp=None):
    af=[f"atrim={start}:{start+dur}","asetpts=PTS-STARTPTS"]
    if speed!=1.0: af.append(f"asetrate={int(SR*speed)},aresample={SR}")
    if hp: af.append(f"highpass=f={hp}")
    if lp: af.append(f"lowpass=f={lp},lowpass=f={lp}")
    r=subprocess.run(["ffmpeg","-nostdin","-v","error","-i",f"{SRC}/{S[key]}.mp3","-ac","1","-ar",str(SR),"-af",",".join(af),"-f","f32le","-"],capture_output=True,check=True).stdout
    return np.frombuffer(r,np.float32).copy()
def onset(x):
    e=np.abs(x); th=e.max()*0.25; i=int(np.argmax(e>th)); return max(0,i-int(0.004*SR))
def room(x,amt,dly=0.07,decay=0.45):
    if amt<=0: return x
    y=x.copy(); d=int(dly*SR)
    for k in range(1,6):
        sh=d*k+int(0.011*SR*k*k); g=amt*decay**k
        if sh<len(y): y[sh:]+=x[:len(x)-sh]*g
    return y
def build(name,layers,tail=1.4,rm=0.0,fade=0.35,peak=-1.0):
    out=np.zeros(int(SR*(tail+0.4)),np.float32)
    for L in layers:
        key,start,dur=L[0],L[1],L[2]; o=L[3] if len(L)>3 else {}
        x=load(key,start,dur,o.get("speed",1.0),o.get("lp"),o.get("hp"))
        x=x[onset(x):]*10**(o.get("g",0)/20)
        d=int(o.get("delay",0)*SR); n=min(len(x),len(out)-d)
        out[d:d+n]+=x[:n]
    out=room(out,rm)
    n=int(tail*SR); out=out[:n]; f=int(fade*SR); out[-f:]*=np.linspace(1,0,f)**2
    out=out/np.abs(out).max()*10**(peak/20)
    with wave.open(f"{OUT}/{name}.wav","wb") as w:
        w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((out*32767).astype(np.int16).tobytes())
# Kara barut gövdesi: her ateşli silaha alçak "gümm" katmanı
BODY=lambda g=-6,sp=1.0:("mx",0.0,1.8,{"lp":380,"g":g,"speed":sp})
R={}
# --- Fitilli tüfekler (ağır, çatırtılı)
R["w_yeniceri_tufegi"]=([("mx",0.0,1.9),("m82",0.0,1.6,{"lp":900,"g":-9})],1.8,0.18)
R["w_ar_moukahla"]=([("mx",0.0,1.9,{"speed":0.93}),("ms",0.6,1.2,{"g":-8,"lp":5000})],1.9,0.22)
R["w_in_arkebuz"]=([("old",0.25,1.0,{"g":0}),("mx",0.0,1.8,{"g":-4,"speed":1.04,"lp":2500})],1.7,0.25)
# --- Çakmaklı tüfekler
R["w_cakmakli"]=([("m82",0.0,1.7),BODY(-7)],1.6,0.15)
R["w_fn_charleville"]=([("m82",0.0,1.7,{"speed":1.05}),("ms",0.6,1.2,{"g":-6,"lp":6000}),BODY(-8)],1.7,0.2)
R["w_en_brownbess"]=([("m82",0.0,1.7,{"speed":0.95}),BODY(-5,0.95)],1.8,0.2)
R["w_dn_tufek"]=([("ms",0.6,1.2),("m82",0.0,1.7,{"g":-6,"lp":1500}),BODY(-6)],1.6,0.2)
R["w_in_tufek"]=([("ms",0.6,1.2,{"speed":1.04}),BODY(-5)],1.5,0.22)
R["w_ar_cakmakli"]=([("ms",0.6,1.2,{"speed":0.95}),("mx",0.0,1.8,{"g":-7,"lp":2000,"speed":1.06})],1.6,0.2)
# --- Yivli tüfekler (keskin "krak" ve uzun yankı)
R["w_seshane"]=([("g247",0.5,2.2,{"lp":7000}),BODY(-8)],2.2,0.0)
R["w_fn_karabina"]=([("ge",0.0,2.4,{"lp":7000}),BODY(-9)],2.3,0.0)
R["w_en_baker"]=([("g350",0.05,0.9,{"lp":6500}),BODY(-7,1.05)],1.9,0.3)
R["w_dn_jaeger"]=([("ge",0.0,2.4,{"speed":0.94,"lp":6500}),BODY(-8)],2.3,0.0)
R["w_in_karabina"]=([("g247",0.5,2.2,{"speed":1.05,"lp":7000}),BODY(-9)],2.1,0.0)
# --- Tabancalar (kısa, kuru)
R["w_yeniceri_tabancasi"]=([("p233",0.1,1.4,{"lp":6000}),BODY(-10,1.15)],1.2,0.1)
R["w_cifte_kubur"]=([("p33",0.0,1.3,{"lp":6000}),("p33",0.0,1.3,{"lp":5000,"g":-4,"delay":0.09,"speed":0.97}),BODY(-10,1.15)],1.3,0.1)
R["w_gumus_kakmali"]=([("p3",0.0,1.3,{"lp":6500}),BODY(-11,1.2)],1.2,0.12)
R["w_fn_tabanca"]=([("p278",0.05,1.2,{"lp":6000}),BODY(-9,1.1)],1.2,0.12)
R["w_fn_tabanca2"]=([("p3",0.0,1.3,{"speed":1.06,"lp":6500}),BODY(-11,1.2)],1.1,0.1)
R["w_en_tabanca"]=([("p233",0.1,1.4,{"speed":0.94,"lp":5500}),BODY(-9,1.1)],1.3,0.12)
R["w_en_tabanca2"]=([("p278",0.05,1.2,{"speed":0.95,"lp":5500}),BODY(-10,1.15)],1.2,0.12)
R["w_ar_tabanca"]=([("p33",0.0,1.3,{"speed":1.05,"lp":6000}),BODY(-10,1.2)],1.2,0.15)
R["w_ar_tabanca2"]=([("p233",0.1,1.4,{"speed":1.06,"lp":6500}),BODY(-11,1.2)],1.1,0.12)
R["w_in_tabanca"]=([("p3",0.0,1.3,{"speed":0.96,"lp":6000}),BODY(-10,1.15)],1.2,0.12)
R["w_in_tabanca2"]=([("p278",0.05,1.2,{"speed":1.05,"lp":6500}),BODY(-11,1.2)],1.1,0.1)
R["w_dn_tabanca"]=([("p33",0.0,1.3,{"speed":0.95,"lp":5500}),BODY(-9,1.1)],1.3,0.12)
R["w_dn_tabanca2"]=([("p233",0.1,1.4,{"speed":1.02,"lp":6000}),BODY(-10,1.15)],1.2,0.12)
# --- Yaylar: kiriş "tınng" + okun "vınn" geçişi
R["w_turk_yayi"]=([("tw",0.0,1.2,{"speed":1.06}),("sw",0.0,1.0,{"g":-5,"delay":0.03})],0.9,0.0)
R["w_ta_yay"]=([("br4",0.2,0.8),("sw",0.0,1.0,{"g":-6,"delay":0.02})],0.8,0.0)
R["w_ta_kompozit"]=([("tw",0.0,1.2,{"speed":1.12}),("sw",0.0,1.0,{"g":-4,"delay":0.025,"speed":1.05})],0.85,0.0)
R["w_tm_yay"]=([("rf",0.15,0.9),("sw",0.0,1.0,{"g":-7,"delay":0.03})],0.8,0.0)
R["w_tm_kompozit"]=([("tw",0.0,1.2,{"speed":1.09}),("br4",0.2,0.8,{"g":-6})],0.9,0.0)
R["w_aa_yay"]=([("rf",1.5,0.9),("sw",0.0,1.0,{"g":-7,"delay":0.03,"speed":0.95})],0.8,0.0)
R["w_am_yay"]=([("rf",2.8,0.9),("sw",0.0,1.0,{"g":-6,"delay":0.03})],0.8,0.0)
R["w_am_kompozit"]=([("tw",0.0,1.2,{"speed":1.15}),("sw",0.0,1.0,{"g":-5,"delay":0.02})],0.85,0.0)
R["w_fa_yay"]=([("br4",0.2,0.8,{"speed":0.93}),("sw",0.0,1.0,{"g":-8,"delay":0.03,"speed":0.92})],0.8,0.0)
R["w_fm_yay"]=([("rh",0.2,0.6),("sw",0.0,1.0,{"g":-8,"delay":0.03})],0.7,0.0)
R["w_ea_yay"]=([("rf",4.4,0.9),("sw",0.0,1.0,{"g":-7,"delay":0.03})],0.8,0.0)
R["w_em_longbow"]=([("tw",0.0,1.4,{"speed":0.82}),("sw",0.0,1.0,{"g":-3,"delay":0.04,"speed":0.85})],1.1,0.0)
R["w_ia_yay"]=([("tw",0.0,1.2,{"speed":1.0}),("br4",0.2,0.8,{"g":-5,"speed":1.05})],0.9,0.0)
R["w_im_yay"]=([("rh",0.2,0.6,{"speed":0.95}),("sw",0.0,1.0,{"g":-7,"delay":0.03})],0.7,0.0)
R["w_da_yay"]=([("br4",0.2,0.8,{"speed":1.05}),("sw",0.0,1.0,{"g":-7,"delay":0.03})],0.8,0.0)
R["w_dm_yay"]=([("rf",8.45,0.9,{"speed":0.97}),("sw",0.0,1.0,{"g":-7,"delay":0.03})],0.8,0.0)
# --- Arbaletler: kalın "tak" + kiriş çarpması
R["w_fm_arbalet"]=([("cf",0.0,1.4)],1.1,0.0)
R["w_em_arbalet"]=([("cs",0.55,1.2),("cf",0.0,1.4,{"g":-9,"lp":1500})],1.0,0.0)
R["w_im_arbalet"]=([("cf",0.0,1.4,{"speed":1.08})],1.0,0.0)
R["w_dm_arbalet"]=([("cf",0.0,1.4,{"speed":0.9}),("cs",0.55,1.2,{"g":-6})],1.2,0.0)
# Genel sesler (düşmanlar ve eski kayıtlar için)
R["matchlock_shot"]=R["w_yeniceri_tufegi"]; R["flintlock_shot"]=R["w_cakmakli"]; R["musket_shot"]=R["w_en_brownbess"]
R["rifle_shot"]=R["w_seshane"]; R["pistol_shot"]=R["w_yeniceri_tabancasi"]; R["pistol_shot2"]=R["w_cifte_kubur"]
R["bow_shot"]=R["w_turk_yayi"]; R["crossbow_shot"]=R["w_fm_arbalet"]
for k,(layers,tail,rm) in R.items():
    pk=-5.0 if ("yay" in k or "longbow" in k or k=="bow_shot") else (-3.0 if "arbalet" in k or k=="crossbow_shot" else -1.0)
    build(k,layers,tail,rm,peak=pk)
print(len(R))
