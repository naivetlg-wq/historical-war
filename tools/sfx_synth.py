#!/usr/bin/env python3
"""Historical War – yeni savaş seslerini koddan üretir (telifsiz, tamamen sentez).
Kullanım:  python3 tools/sfx_synth.py assets/audio
Üretilenler: at nalı, süvari hücumu, arbalet, cirit, yay germe, harbi, ok yağmuru,
ok isabeti, tüfek salvosu, savaş borusu, hücum borazanı, trampet, ordu narası,
kalkan duvarı, mancınık ve taş sesleri.
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(1453)


def t_axis(d):
    return np.arange(int(SR * d)) / SR


def env_exp(n, tau):
    return np.exp(-np.arange(n) / (SR * tau))


def lp(x, f, order=2):
    b, a = signal.butter(order, min(f / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, f, order=2):
    b, a = signal.butter(order, min(f / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def noise(n):
    return rng.standard_normal(n)


def reverb(x, decay=0.6, mix=0.25, pre=0.01):
    n = int(SR * decay * 1.5)
    ir = noise(n) * env_exp(n, decay / 4.0)
    ir = lp(ir, 5000)
    ir[: int(SR * pre)] = 0
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    wet = signal.fftconvolve(x, ir)
    out = np.zeros(len(wet))
    out[: len(x)] += x
    return out * (1 - mix) + wet * mix * 0.6


def norm(x, peak=0.9):
    m = np.max(np.abs(x)) + 1e-9
    return x / m * peak


def fade(x, fin=0.002, fout=0.05):
    a = int(SR * fin)
    b = int(SR * fout)
    x = x.copy()
    if a > 0:
        x[:a] *= np.linspace(0, 1, a)
    if b > 0 and b < len(x):
        x[-b:] *= np.linspace(1, 0, b)
    return x


def save(path, x, peak=0.9):
    x = fade(norm(x, peak))
    d = (np.clip(x, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())


def load(path):
    with wave.open(path) as w:
        d = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768
    return d


def place(buf, x, at):
    i = int(at * SR)
    if i >= len(buf):
        return
    n = min(len(x), len(buf) - i)
    buf[i:i + n] += x[:n]


# ------------------------------------------------------------------ parçalar
def hoof(var=0):
    n = int(SR * 0.18)
    t = np.arange(n) / SR
    f0 = 85 + var * 12
    body = np.sin(2 * np.pi * (f0 * t - 40 * t * t)) * env_exp(n, 0.035)
    thud = lp(noise(n), 420 + var * 60) * env_exp(n, 0.02) * 1.4
    click = hp(noise(n), 2500) * env_exp(n, 0.003) * 0.35
    dirt = bp(noise(n), 800, 3000) * env_exp(n, 0.05) * 0.15
    return body + thud + click + dirt


def whoosh(d=0.5, f_lo=400, f_hi=3000, up=True):
    n = int(SR * d)
    x = noise(n)
    out = np.zeros(n)
    seg = 512
    for i in range(0, n, seg):
        k = i / n
        f = f_lo + (f_hi - f_lo) * (k if up else 1 - k)
        out[i:i + seg] = bp(x[i:i + seg], f * 0.7, f * 1.4, 1)
    e = np.sin(np.pi * np.linspace(0, 1, n)) ** 2
    return out * e


def string_snap(f=180, d=0.25):
    n = int(SR * d)
    t = np.arange(n) / SR
    fr = f * (1 + 0.6 * np.exp(-t * 60))
    ph = 2 * np.pi * np.cumsum(fr) / SR
    s = signal.sawtooth(ph) * env_exp(n, 0.04)
    return lp(s, 2500)


def wood_knock(f=320, d=0.15):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * f * t) * env_exp(n, 0.02) + 0.6 * np.sin(2 * np.pi * f * 2.3 * t) * env_exp(n, 0.012)
    x += bp(noise(n), 500, 2500) * env_exp(n, 0.01) * 0.6
    return x


def metal_ting(f=2200, d=0.5):
    n = int(SR * d)
    t = np.arange(n) / SR
    x = sum(np.sin(2 * np.pi * f * r * t) * env_exp(n, 0.15 / r) / r for r in (1.0, 2.76, 5.4))
    return x + hp(noise(n), 4000) * env_exp(n, 0.004)


def glottal_voice(f0, d, vowel=(750, 1150, 2600), shout=1.0, jitter=0.02):
    """Formantlı insan sesi ("aaa" narası)."""
    n = int(SR * d)
    t = np.arange(n) / SR
    vib = 1 + 0.015 * np.sin(2 * np.pi * (5 + rng.random()) * t) + jitter * lp(noise(n), 8) * 3
    bend = 1 + 0.12 * np.sin(np.pi * np.clip(t / d, 0, 1)) * shout
    ph = 2 * np.pi * np.cumsum(f0 * vib * bend) / SR
    src = signal.sawtooth(ph, 0.02) + 0.25 * noise(n) * shout
    out = np.zeros(n)
    for i, (f, bw, g) in enumerate(zip(vowel, (110, 130, 200), (1.0, 0.7, 0.35))):
        out += bp(src, f - bw, f + bw, 2) * g
    return out


# ------------------------------------------------------------------ sesler
def make_all(out):
    def S(name, x, peak=0.9):
        save(os.path.join(out, name + ".wav"), x, peak)
        print("  ", name)

    for i in range(3):
        S("hoof_%d" % (i + 1), hoof(i), 0.8)

    # Süvari hücumu: birçok atın dörtnal ritmi + gürleme + kişneme
    d = 4.5
    buf = np.zeros(int(SR * d))
    for h in range(9):
        tt = rng.random() * 0.3
        period = rng.uniform(0.36, 0.46)
        while tt < d - 0.3:
            for k, off in enumerate((0.0, 0.07, 0.15)):
                place(buf, hoof(rng.integers(0, 3)) * rng.uniform(0.4, 0.9), tt + off)
            tt += period
    rumble = lp(noise(len(buf)), 120) * 2.0
    buf += rumble * np.linspace(0.4, 1.0, len(buf))
    for at in (0.6, 2.4):
        n = int(SR * 1.1)
        tn = np.arange(n) / SR
        f = 900 + 500 * np.sin(2 * np.pi * 9 * tn) * np.exp(-tn * 1.2) - 350 * tn
        neigh = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tn / 1.1) ** 0.7
        place(buf, bp(neigh + 0.3 * noise(n) * np.sin(np.pi * tn / 1.1), 500, 3500) * 0.35, at)
    S("cavalry_charge", reverb(buf, 0.8, 0.2))

    # Arbalet atışı: kiriş vuruşu + tahta + hava sesi
    x = string_snap(140, 0.3) * 1.2 + np.pad(wood_knock(260, 0.12), (0, int(SR * 0.18)))
    x = np.concatenate([x, np.zeros(int(SR * 0.3))])
    place(x, whoosh(0.35, 1500, 4000, False) * 0.5, 0.01)
    S("crossbow_shot", reverb(x, 0.5, 0.18))

    # Arbalet dolumu: kol çevirme (cırcır) + gıcırtı + yerine oturma
    d = 1.1
    x = np.zeros(int(SR * d))
    for k in range(14):
        place(x, hp(noise(int(SR * 0.012)), 2000) * env_exp(int(SR * 0.012), 0.003) * 0.7, 0.05 + k * 0.055)
    creak = bp(noise(len(x)), 300, 900) * (0.3 + 0.7 * np.abs(np.sin(np.linspace(0, 14, len(x))))) * 0.25
    x += creak * np.linspace(1, 0.2, len(x))
    place(x, wood_knock(420, 0.1) * 1.2, 0.95)
    S("crossbow_reload", x)

    # Cirit / balta fırlatma: hızlı hava sesi
    x = whoosh(0.55, 300, 1800, True) * 1.0
    S("javelin_throw", np.concatenate([x, np.zeros(int(SR * 0.1))]))

    # Yay germe: gıcırtı
    n = int(SR * 0.7)
    fr = 180 + 80 * np.linspace(0, 1, n)
    ph = 2 * np.pi * np.cumsum(fr) / SR
    grain = (np.abs(lp(noise(n), 40)) > 0.6).astype(float) * 0.5 + 0.5
    x = bp(signal.sawtooth(ph) * grain + 0.3 * noise(n), 200, 1600) * np.linspace(0.2, 1, n) ** 1.5
    S("bow_draw", x, 0.6)

    # Harbi (şiş): namluya metal sürtünme
    d = 0.6
    x = np.zeros(int(SR * d))
    for at, dur in ((0.0, 0.22), (0.3, 0.2)):
        m = int(SR * dur)
        sc = bp(noise(m), 2500, 7000) * np.sin(np.pi * np.linspace(0, 1, m)) * 0.5
        place(x, sc, at)
        place(x, metal_ting(3100, 0.15) * 0.25, at + dur)
    S("ramrod", x, 0.6)

    # Ok yağmuru: onlarca ok vızıltısı + kiriş sesleri
    d = 3.2
    x = np.zeros(int(SR * d))
    for k in range(40):
        place(x, string_snap(rng.uniform(150, 260), 0.15) * 0.25, rng.uniform(0.0, 0.5))
    for k in range(70):
        place(x, whoosh(rng.uniform(0.4, 0.9), rng.uniform(600, 1500), rng.uniform(2500, 5000), rng.random() < 0.5) * rng.uniform(0.2, 0.5), rng.uniform(0.2, 2.2))
    for k in range(30):
        m = int(SR * 0.06)
        place(x, (lp(noise(m), 900) * env_exp(m, 0.01) + hp(noise(m), 3000) * env_exp(m, 0.002) * 0.4) * rng.uniform(0.3, 0.7), rng.uniform(1.8, 3.0))
    S("arrow_volley", reverb(x, 0.9, 0.22))

    # Ok isabeti
    m = int(SR * 0.25)
    x = lp(noise(m), 700) * env_exp(m, 0.02) + wood_knock(500, 0.25) * 0.4
    S("arrow_impact", x, 0.7)

    # Tüfek salvosu: gerçek atış sesinden 14 asker, hafif dağınık
    shot = load(os.path.join(out, "musket_shot.wav"))
    d = 4.5
    x = np.zeros(int(SR * d))
    for k in range(14):
        rate = rng.uniform(0.9, 1.08)
        idx = np.arange(0, len(shot) - 1, rate)
        s2 = np.interp(idx, np.arange(len(shot)), shot)
        place(x, s2 * rng.uniform(0.4, 0.8), rng.uniform(0.0, 0.25) + (0.0 if k < 10 else rng.uniform(0.3, 0.8)))
    S("musket_volley", reverb(x, 1.6, 0.3), 0.95)

    # Savaş borusu (boynuz / karniks): alçak, tok
    d = 2.8
    n = int(SR * d)
    t = np.arange(n) / SR
    f = 98 * (1 + 0.04 * np.minimum(t / 0.4, 1) - 0.03 * np.maximum(t - 2.2, 0))
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t))) / SR
    src = signal.sawtooth(ph) + 0.5 * signal.sawtooth(2 * ph)
    e = np.minimum(t / 0.35, 1) * np.minimum((d - t) / 0.5, 1)
    x = (lp(src, 900) + bp(src, 400, 700) * 0.6) * e + noise(n) * 0.02 * e
    S("war_horn", reverb(x, 1.8, 0.35))

    # Hücum borazanı (doğal trompet): sol-do-mi-sol
    notes = [(392, 0.18), (523, 0.18), (659, 0.18), (784, 0.5), (659, 0.15), (784, 0.7)]
    parts = []
    for fq, dur in notes:
        m = int(SR * dur)
        tm = np.arange(m) / SR
        ph = 2 * np.pi * fq * tm * (1 + 0.003 * np.sin(2 * np.pi * 6 * tm))
        s = signal.sawtooth(ph)
        s = lp(s, 3500) + bp(s, 1000, 1600) * 0.5
        s *= np.minimum(tm / 0.02, 1) * np.minimum((dur - tm) / 0.04, 1)
        parts.append(s)
        parts.append(np.zeros(int(SR * 0.03)))
    S("trumpet_charge", reverb(np.concatenate(parts), 1.2, 0.3))

    # Trampet / davul gürlemesi
    d = 2.4
    x = np.zeros(int(SR * d))
    tt = 0.0
    k = 0
    while tt < d - 0.4:
        m = int(SR * 0.08)
        amp = 0.3 + 0.7 * (tt / d)
        hit = (bp(noise(m), 1500, 6000) * 0.8 + np.sin(2 * np.pi * 190 * np.arange(m) / SR) * 0.5) * env_exp(m, 0.03)
        place(x, hit * amp * (1.0 if k % 2 == 0 else 0.8), tt)
        tt += 0.045
        k += 1
    for at in (0.0, d - 0.4):
        m = int(SR * 0.4)
        bd = np.sin(2 * np.pi * (60 * np.arange(m) / SR)) * env_exp(m, 0.12) + lp(noise(m), 200) * env_exp(m, 0.03)
        place(x, bd * 1.5, at)
    S("drum_roll", reverb(x, 0.8, 0.2))

    # Ordu narası (dile bağlı olmayan toplu "Aaaa!")
    d = 3.4
    x = np.zeros(int(SR * d))
    vowels = [(750, 1150, 2600), (700, 1100, 2550), (650, 1250, 2500)]
    for k in range(34):
        f0 = rng.uniform(95, 190)
        dur = rng.uniform(1.6, 2.9)
        v = glottal_voice(f0, dur, vowels[k % 3], 1.0)
        v *= np.minimum(np.arange(len(v)) / (SR * 0.25), 1) * np.minimum((len(v) - np.arange(len(v))) / (SR * 0.5), 1)
        place(x, v * rng.uniform(0.3, 0.8), rng.uniform(0.0, 0.6))
    x += lp(noise(len(x)), 1500) * 0.08
    S("crowd_charge", reverb(x, 1.4, 0.35))

    # Kalkan duvarı: kalkanlar kilitlenir (üç güçlü vuruş)
    d = 2.2
    x = np.zeros(int(SR * d))
    for beat in (0.0, 0.55, 1.1):
        for k in range(16):
            place(x, wood_knock(rng.uniform(180, 320), 0.2) * rng.uniform(0.3, 0.7), beat + rng.uniform(0, 0.04))
        place(x, metal_ting(rng.uniform(1500, 2500), 0.4) * 0.15, beat + 0.01)
    S("shield_wall", reverb(x, 0.9, 0.25))

    m = int(SR * 0.4)
    x = np.pad(wood_knock(220, 0.2), (0, m - int(SR * 0.2))) * 1.2 + metal_ting(1800, 0.4) * 0.2
    S("shield_hit", x, 0.8)

    # Mancınık: gıcırtı + kol çarpması + hava sesi
    d = 1.6
    x = np.zeros(int(SR * d))
    n = int(SR * 0.5)
    place(x, bp(noise(n), 200, 700) * np.linspace(0.2, 1, n) * 0.4, 0.0)
    place(x, wood_knock(110, 0.35) * 2.0, 0.5)
    place(x, lp(noise(int(SR * 0.3)), 300) * env_exp(int(SR * 0.3), 0.05) * 1.5, 0.5)
    place(x, whoosh(0.9, 200, 900, False) * 0.8, 0.5)
    S("trebuchet", reverb(x, 1.0, 0.25))

    S("stone_whoosh", whoosh(1.0, 150, 700, True), 0.7)

    d = 2.0
    x = np.zeros(int(SR * d))
    m = int(SR * 0.6)
    place(x, (np.sin(2 * np.pi * 55 * np.arange(m) / SR) * env_exp(m, 0.15) + lp(noise(m), 400) * env_exp(m, 0.08)) * 2.0, 0.0)
    for k in range(25):
        place(x, hp(noise(int(SR * 0.02)), 1500) * env_exp(int(SR * 0.02), 0.004) * rng.uniform(0.1, 0.4), rng.uniform(0.05, 1.0))
    S("stone_impact", reverb(x, 1.0, 0.25))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    make_all(out)
