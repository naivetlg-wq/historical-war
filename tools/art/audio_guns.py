"""Gerçek kayıtlardan tüfek/top/mancınık sesleri (NPS kamu malı, OGA CC0, Wikimedia PD, Pixabay)."""
import sys, numpy as np
sys.path.insert(0, "/home/claude/hwart")
import audio_build as ab
ab.SRC = "/home/claude/raw2/gun2"
SR = ab.SR


def shots(rel, n, win, gap=0.5, thr=0.3):
    x = ab.load(rel)
    env = np.convolve(np.abs(x), np.ones(int(0.004 * SR)) / (0.004 * SR), "same")
    peaks = []
    for i in np.argsort(env)[::-1]:
        if env[i] < env.max() * thr or len(peaks) >= n:
            break
        if all(abs(i - p) > gap * SR for p in peaks):
            peaks.append(i)
    out = []
    peaks = sorted(peaks)
    for j, p in enumerate(peaks):
        lim = (peaks[j + 1] - p) / SR - 0.03 if j + 1 < len(peaks) else win
        w = min(win, lim)
        # geriye doğru gerçek başlangıcı bul
        s = p
        while s > 0 and env[s] > env[p] * 0.05 and p - s < int(0.05 * SR):
            s -= 1
        seg = x[s:s + int(w * SR)].copy()
        f = int(min(0.12, w / 4) * SR); seg[-f:] *= np.linspace(1, 0, f) ** 2
        out.append(outdoor_tail(seg))
    return out


def outdoor_tail(x, length=1.3, amount=0.22):
    """Açık alan yankısı: kısa kesilen atışlara doğal bir kuyruk ekler."""
    rng = np.random.default_rng(len(x))
    n = int(length * SR)
    ir = rng.standard_normal(n).astype(np.float32) * np.exp(-np.linspace(0, 6.5, n)).astype(np.float32)
    ir = np.convolve(ir, np.ones(8) / 8, "same")            # tizleri yumuşat
    wet = np.convolve(x, ir)[: len(x) + n]
    wet = np.pad(wet, (0, len(x) + n - len(wet)))
    wet /= np.abs(wet).max() + 1e-9
    y = np.zeros(len(x) + n, np.float32)
    y[: len(x)] += x / (np.abs(x).max() + 1e-9)
    y += wet * amount
    return y


def mix(parts, length):
    y = np.zeros(int(length * SR), np.float32)
    for x, off, g in parts:
        o = int(off * SR)
        n = min(len(x), len(y) - o)
        if n > 0:
            y[o:o + n] += x[:n] * g
    return y


def pitch(x, f):
    idx = np.arange(0, len(x) - 1, f)
    return np.interp(idx, np.arange(len(x)), x).astype(np.float32)


if __name__ == "__main__":
    bp = shots("oga_Black_Powder.wav", 5, 1.6, gap=0.5)
    print("black powder shots", len(bp))
    ab.wav("musket_shot", bp[0])
    ab.wav("matchlock_shot", bp[1] if len(bp) > 1 else bp[0])
    ab.wav("flintlock_shot", bp[2] if len(bp) > 2 else bp[0])
    ab.wav("rifle_shot", bp[3] if len(bp) > 3 else bp[0])
    ab.wav("pistol_shot", pitch(bp[-1], 1.18)[: int(1.1 * SR)])
    ab.wav("pistol_shot2", pitch(bp[-2] if len(bp) > 1 else bp[0], 1.25)[: int(1.0 * SR)])
    # yaylım ateşi: gerçek tören yaylımı + kara barut atışları, hafif dağınık
    vs = shots("volley_salute_commons_PD.ogg", 3, 2.2, gap=3.0)
    rng = np.random.default_rng(2)
    parts = [(vs[0], 0.0, 1.0)]
    for k in range(5):
        parts.append((bp[k % len(bp)], rng.uniform(0.0, 0.35), rng.uniform(0.35, 0.6)))
    ab.wav("musket_volley", ab.trim(mix(parts, 2.6), 2.6))
    # top: gerçek tören topu; isabet/patlama: ağır top atışı
    ab.wav("cannon_fire", ab.trim(ab.load("8_Tribute_Cannon.mp3"), 5.0))
    ab.wav("explosion", ab.trim(ab.load("7_Heavy_shot_sound.mp3"), 4.0))
    # mancınık (trebuchet): ahşap gıcırtı + halat boşalması + ağır savrulma
    creak = ab.trim(ab.load("11_Wood_Creaking.mp3"), 1.2)
    rope = ab.trim(ab.load("17_Snap.mp3"), 0.6)
    whoosh = ab.trim(ab.load("25_Heavy_Whoosh_06.mp3"), 2.2)
    thump = ab.trim(ab.load("28_giant_axe_strike_hitting_solid_wood_3_.mp3"), 1.0)
    ab.wav("trebuchet", mix([(creak, 0.0, 0.7), (rope, 0.85, 0.9), (thump, 0.9, 0.8), (whoosh, 0.95, 1.0)], 3.0))
    # taş isabeti: kaya çarpması + ağaç kırılması
    rock = ab.trim(ab.load("../../raw/HW_kaynaklar/audio/sfx/stone_impact_0.mp3"), 1.6)
    crack = ab.trim(ab.load("32_Heavy_Impact_Crack_on_Wooden_Shield.mp3"), 1.2)
    ab.wav("stone_impact", mix([(rock, 0.0, 1.0), (crack, 0.02, 0.5)], 1.8))
    # uzak savaş ortamı: gerçek iç savaş canlandırması (uzak) + rüzgâr
    battle = ab.load("3_civil_war_gun_fire.mp3")[: 60 * SR]
    wind = ab.load("../../raw/HW_kaynaklar/audio/sfx/wind_1.mp3")[: 60 * SR]
    lp = np.convolve(battle, np.ones(12) / 12, "same")       # uzaklık hissi (tizleri kıs)
    ab.wav("ambience_battle", ab.loop_mix([(wind / (np.abs(wind).max() + 1e-9), 0.75), (lp / (np.abs(lp).max() + 1e-9), 0.35)], 55), -6.0)
    print("OK guns")
