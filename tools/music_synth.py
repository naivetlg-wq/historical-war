#!/usr/bin/env python3
"""Historical War – her medeniyet ve çağ için telifsiz savaş müziği üretir.
Bütün ezgiler bu programın içinde rastgele (ama sabit tohumla) bestelenir;
hiçbir gerçek eserden alıntı yoktur. Çıktı: assets/audio/music_<dönem>.ogg (döngüye uygun).
Kullanım:  python3 tools/music_synth.py assets/audio
"""
import sys, os, subprocess, wave
import numpy as np
from scipy import signal

SR = 32000


def lp(x, f, o=2):
    b, a = signal.butter(o, min(f / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, f, o=2):
    b, a = signal.butter(o, min(f / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, o=2):
    b, a = signal.butter(o, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def env(n, a=0.01, r=0.1, sustain=True):
    t = np.arange(n) / SR
    e = np.minimum(t / max(a, 1e-4), 1.0)
    if sustain:
        rel = np.minimum((n / SR - t) / max(r, 1e-4), 1.0)
        return e * np.clip(rel, 0, 1)
    return e * np.exp(-t / r)


# ------------------------------------------------------------------ çalgılar
_PLUCK = {}


def pluck(f, d, rng, bright=0.5, damp=0.996):
    """Karplus-Strong telli çalgı (kopuz, ud, lavta, gimbri)."""
    key = (round(f, 1), round(d, 3), bright, damp)
    if key in _PLUCK:
        return _PLUCK[key]
    _PLUCK[key] = _pluck(f, d, rng, bright, damp)
    return _PLUCK[key]


def _pluck(f, d, rng, bright, damp):
    n = int(SR * d)
    p = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p) * 0.8
    buf = lp(buf, 1500 + bright * 5000)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = damp * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return out * env(n, 0.002, 0.05)


def flute(f, d, rng, breath=0.15, vib=5.0):
    n = int(SR * d)
    t = np.arange(n) / SR
    v = 1 + 0.008 * np.sin(2 * np.pi * vib * t) * np.minimum(t / 0.3, 1)
    ph = 2 * np.pi * np.cumsum(f * v) / SR
    x = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    x += bp(rng.standard_normal(n), f * 0.8, min(f * 3, SR / 2 - 100)) * breath
    return x * env(n, 0.05, 0.08)


def reed(f, d, rng, nasal=1.0):
    """Çift kamışlı nefesli (zurna, ghaita, şalmay)."""
    n = int(SR * d)
    t = np.arange(n) / SR
    v = 1 + 0.01 * np.sin(2 * np.pi * 6 * t)
    ph = 2 * np.pi * np.cumsum(f * v) / SR
    x = signal.square(ph, 0.3) * 0.6 + signal.sawtooth(ph) * 0.4
    x = lp(x, 4000) + bp(x, 1100, 1700) * 0.8 * nasal
    return x * env(n, 0.02, 0.05)


def brass(f, d, rng, bright=1.0):
    n = int(SR * d)
    t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t))) / SR
    x = signal.sawtooth(ph)
    cutoff = 600 + 2500 * bright * np.minimum(t / 0.08, 1)
    y = lp(x, 900 + 2200 * bright) * 0.8 + bp(x, 700, 1300) * 0.4
    return y * env(n, 0.04, 0.08)


def horn(f, d, rng):
    n = int(SR * d)
    t = np.arange(n) / SR
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * 4 * t))) / SR
    x = signal.sawtooth(ph) + 0.5 * signal.sawtooth(2 * ph)
    return lp(x, 700) * env(n, 0.2, 0.3)


def fife(f, d, rng):
    n = int(SR * d)
    t = np.arange(n) / SR
    ph = 2 * np.pi * f * t
    x = np.sin(ph) + 0.15 * np.sin(3 * ph) + 0.05 * rng.standard_normal(n)
    return x * env(n, 0.01, 0.04)


def drone(f, d, rng, kind="saw"):
    n = int(SR * d)
    t = np.arange(n) / SR
    ph = 2 * np.pi * f * t
    x = signal.sawtooth(ph) if kind == "saw" else np.sin(ph) + 0.4 * np.sin(2 * ph)
    x = lp(x, 900)
    if kind == "gurdy":
        x += bp(signal.sawtooth(ph * 2), 1500, 3000) * 0.15 * (1 + np.sin(2 * np.pi * 2 * t))
    return x


def drum(kind, rng):
    if kind == "davul":   # büyük davul / kös
        n = int(SR * 0.6)
        t = np.arange(n) / SR
        x = np.sin(2 * np.pi * (70 * t - 20 * t * t)) * np.exp(-t / 0.18) + lp(rng.standard_normal(n), 250) * np.exp(-t / 0.03) * 0.8
        return x
    if kind == "tek":      # davulun ince tarafı / darbuka tek
        n = int(SR * 0.15)
        t = np.arange(n) / SR
        return (bp(rng.standard_normal(n), 1500, 5000) * 0.8 + np.sin(2 * np.pi * 420 * t)) * np.exp(-t / 0.02)
    if kind == "doum":
        n = int(SR * 0.4)
        t = np.arange(n) / SR
        return np.sin(2 * np.pi * (110 * t - 30 * t * t)) * np.exp(-t / 0.12)
    if kind == "frame":    # bendir / bodhran
        n = int(SR * 0.35)
        t = np.arange(n) / SR
        return (np.sin(2 * np.pi * 95 * t) * np.exp(-t / 0.08) + lp(rng.standard_normal(n), 600) * np.exp(-t / 0.02) * 0.6)
    if kind == "snare":
        n = int(SR * 0.2)
        t = np.arange(n) / SR
        return (bp(rng.standard_normal(n), 1500, 7000) + np.sin(2 * np.pi * 200 * t) * 0.6) * np.exp(-t / 0.05)
    if kind == "bass":
        n = int(SR * 0.5)
        t = np.arange(n) / SR
        return np.sin(2 * np.pi * (55 * t - 10 * t * t)) * np.exp(-t / 0.15)
    if kind == "clap":     # qraqeb (metal çalpara)
        n = int(SR * 0.08)
        t = np.arange(n) / SR
        return hp(rng.standard_normal(n), 3000) * np.exp(-t / 0.015)
    return np.zeros(10)


# ------------------------------------------------------------------ besteler
SCALES = {
    "pent_minor": [0, 3, 5, 7, 10],
    "hicaz": [0, 1, 4, 5, 7, 8, 10],
    "bayati": [0, 2, 3, 5, 7, 8, 10],     # (çeyrek ses yok, yaklaşık)
    "dorian": [0, 2, 3, 5, 7, 9, 10],
    "mixo": [0, 2, 4, 5, 7, 9, 10],
    "major": [0, 2, 4, 5, 7, 9, 11],
    "minor": [0, 2, 3, 5, 7, 8, 10],
    "phryg": [0, 1, 3, 5, 7, 8, 10],
}

# drum desenleri: 16'lık adımlarda (çalgı, adım listesi)
PATTERNS = {
    "steppe": [("davul", [0, 6, 8, 12]), ("tek", [4, 10, 14])],
    "mehter": [("davul", [0, 8]), ("tek", [4, 6, 12, 14])],
    "maqsum": [("doum", [0, 6, 8]), ("tek", [4, 10, 12, 14])],
    "march": [("bass", [0, 8]), ("snare", [4, 12, 14, 15])],
    "celtic": [("frame", [0, 3, 6, 8, 11, 14])],
    "roman": [("bass", [0, 4, 8, 12]), ("snare", [8])],
    "medieval": [("frame", [0, 6, 8, 12]), ("tek", [4, 14])],
    "moroccan": [("doum", [0, 8, 10]), ("clap", [2, 3, 6, 7, 10, 11, 14, 15])],
}

TRACKS = {
    "music_turk_ancient": {"bpm": 104, "root": 146.8, "scale": "pent_minor", "lead": "flute", "pluck": True, "drone": "sine", "drums": "steppe", "seed": 1},
    "music_turk_medieval": {"bpm": 96, "root": 146.8, "scale": "hicaz", "lead": "flute", "pluck": True, "drone": "sine", "drums": "steppe", "seed": 2},
    "music_arab_ancient": {"bpm": 100, "root": 146.8, "scale": "bayati", "lead": "flute", "pluck": True, "drone": "sine", "drums": "maqsum", "seed": 3},
    "music_arab_medieval": {"bpm": 108, "root": 146.8, "scale": "hicaz", "lead": "reed", "pluck": True, "drone": "sine", "drums": "maqsum", "seed": 4},
    "music_arab_modern": {"bpm": 112, "root": 130.8, "scale": "phryg", "lead": "reed", "pluck": True, "drone": "sine", "drums": "moroccan", "seed": 5},
    "music_fr_ancient": {"bpm": 96, "root": 110.0, "scale": "dorian", "lead": "horn", "pluck": False, "drone": "saw", "drums": "celtic", "seed": 6},
    "music_fr_medieval": {"bpm": 100, "root": 146.8, "scale": "dorian", "lead": "reed", "pluck": True, "drone": "gurdy", "drums": "medieval", "seed": 7},
    "music_fr_modern": {"bpm": 116, "root": 196.0, "scale": "major", "lead": "fife", "pluck": False, "drone": None, "drums": "march", "seed": 8},
    "music_en_ancient": {"bpm": 100, "root": 110.0, "scale": "pent_minor", "lead": "horn", "pluck": False, "drone": "saw", "drums": "celtic", "seed": 9},
    "music_en_medieval": {"bpm": 104, "root": 146.8, "scale": "mixo", "lead": "flute", "pluck": True, "drone": "gurdy", "drums": "medieval", "seed": 10},
    "music_en_modern": {"bpm": 112, "root": 196.0, "scale": "major", "lead": "fife", "pluck": False, "drone": None, "drums": "march", "seed": 11},
    "music_it_ancient": {"bpm": 92, "root": 110.0, "scale": "minor", "lead": "brass", "pluck": False, "drone": "saw", "drums": "roman", "seed": 12},
    "music_it_medieval": {"bpm": 100, "root": 146.8, "scale": "dorian", "lead": "reed", "pluck": True, "drone": "gurdy", "drums": "medieval", "seed": 13},
    "music_it_modern": {"bpm": 116, "root": 174.6, "scale": "major", "lead": "brass", "pluck": False, "drone": None, "drums": "march", "seed": 14},
    "music_de_ancient": {"bpm": 88, "root": 98.0, "scale": "minor", "lead": "horn", "pluck": False, "drone": "saw", "drums": "celtic", "seed": 15},
    "music_de_medieval": {"bpm": 100, "root": 130.8, "scale": "phryg", "lead": "reed", "pluck": False, "drone": "gurdy", "drums": "medieval", "seed": 16},
    "music_de_modern": {"bpm": 118, "root": 174.6, "scale": "major", "lead": "fife", "pluck": False, "drone": None, "drums": "march", "seed": 17},
}


def degree_freq(root, scale, deg):
    s = SCALES[scale]
    octv, idx = divmod(deg, len(s))
    return root * 2 ** ((s[idx] + 12 * octv) / 12.0)


def compose(rng, scale, bars=16):
    """AABA biçiminde, kısa motiflerden oluşan ezgi (her öğe: (derece, 16'lık süre))."""
    n = len(SCALES[scale])

    def phrase(start, end_deg):
        notes = []
        steps = 0
        deg = start
        while steps < 64:   # 4 ölçü
            dur = rng.choice([2, 2, 4, 4, 4, 6, 8]) if steps < 56 else 64 - steps
            dur = min(dur, 64 - steps)
            notes.append((deg, dur))
            steps += dur
            deg += int(rng.choice([-2, -1, -1, 0, 1, 1, 2, 3, -3]))
            deg = int(np.clip(deg, 0, n * 2))
        notes[-1] = (end_deg, notes[-1][1])
        return notes
    a = phrase(n, n)
    a2 = phrase(n, 0)
    b = phrase(n + 2, n + 1)
    return a + a2 + b + a2


def render(name, cfg, out_dir):
    rng = np.random.default_rng(cfg["seed"] * 7919)
    bpm = cfg["bpm"]
    step = 60.0 / bpm / 4.0
    bars = 16
    total = bars * 16 * step
    n = int(SR * total)
    tail = int(SR * 2.0)
    mix = np.zeros(n + tail)
    root = cfg["root"]
    scale = cfg["scale"]

    def put(x, at, g=1.0):
        i = int(at * SR)
        m = min(len(x), len(mix) - i)
        if m > 0:
            mix[i:i + m] += x[:m] * g

    # Ezgi
    melody = compose(rng, scale)
    t = 0.0
    lead = cfg["lead"]
    for deg, dur in melody:
        f = degree_freq(root * 2, scale, deg)
        d = dur * step
        if lead == "flute":
            x = flute(f, d * 0.98, rng)
            g = 0.32
        elif lead == "reed":
            x = reed(f, d * 0.95, rng)
            g = 0.2
        elif lead == "brass":
            x = brass(f, d * 0.9, rng)
            g = 0.25
        elif lead == "fife":
            x = fife(f * 2, d * 0.85, rng)
            g = 0.22
        else:
            x = horn(f / 2, d * 0.98, rng)
            g = 0.33
        put(x, t, g)
        t += d
    # Telli eşlik (ud / kopuz / lavta): her vuruşta kök-beşli
    if cfg.get("pluck"):
        for bar in range(bars):
            for beat in range(4):
                at = (bar * 16 + beat * 4) * step
                deg = [0, 4, 2, 4][beat] if beat else 0
                f = degree_freq(root, scale, deg if deg < len(SCALES[scale]) else 0)
                put(pluck(f, step * 4, rng, 0.4), at, 0.3)
                if beat % 2 == 1:
                    put(pluck(f * 2, step * 2, rng, 0.6), at + step * 2, 0.15)
    # Dem (sürekli ses)
    if cfg.get("drone"):
        dr = drone(root / 2, total + 2.0, rng, cfg["drone"]) * 0.12
        dr[: int(SR * 0.5)] *= np.linspace(0, 1, int(SR * 0.5))
        put(dr, 0.0, 1.0)
    # Bas (marşlarda)
    if cfg["drums"] == "march":
        for bar in range(bars):
            for beat in range(4):
                deg = [0, 4, 0, 4][beat]
                put(pluck(degree_freq(root / 2, scale, deg), step * 4, rng, 0.2, 0.993), (bar * 16 + beat * 4) * step, 0.25)
    # Davullar
    for inst, steps in PATTERNS[cfg["drums"]]:
        sample = drum(inst, rng)
        for bar in range(bars):
            for s in steps:
                g = 0.55 if inst in ("davul", "bass", "doum") else 0.3
                if inst in ("tek", "snare", "clap"):
                    g *= rng.uniform(0.7, 1.0)
                put(sample, (bar * 16 + s) * step, g)
        # dolgu: son ölçüde trampet/darbuka gürlemesi
        if inst in ("snare", "tek"):
            for k in range(8):
                put(sample * 0.25, (bars * 16 - 8 + k) * step, 1.0)
    # Basit oda yankısı
    ir_n = int(SR * 1.2)
    ir = np.random.default_rng(3).standard_normal(ir_n) * np.exp(-np.arange(ir_n) / (SR * 0.35))
    ir = lp(ir, 4000)
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = signal.fftconvolve(mix, ir)[: len(mix)]
    mix = mix * 0.82 + wet * 0.18
    # Döngü: kuyruğu başa ekle
    loop = mix[:n].copy()
    loop[:tail] += mix[n:n + tail]
    loop = hp(loop, 40)
    loop = loop / (np.max(np.abs(loop)) + 1e-9) * 0.85
    wav = os.path.join(out_dir, name + "_tmp.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((loop * 32767).astype(np.int16).tobytes())
    ogg = os.path.join(out_dir, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "3", ogg], check=True)
    os.remove(wav)
    print("  %s  %.1f sn" % (name, total))


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    only = sys.argv[2:] if len(sys.argv) > 2 else list(TRACKS.keys())
    for k in only:
        render(k, TRACKS[k], out)
