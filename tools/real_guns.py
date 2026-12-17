"""Gerçek kayıtlardan silah sesleri.
Kaynaklar (tools/raw_sounds):
  - nri-cannon.mp3, nri-MusketFireMIMA.mp3 : ABD Milli Park Servisi (NPS) kayıtları, kamu malı
  - oga_Black_Powder.wav, oga_Unkown.wav, oga_22_Magnum.wav : OpenGameArt "Gunshots" (kurt), CC0
Her silah için gerçek patlama kaydı kullanılır; çakmak/fitil ateşleme tıkırtısı ve açık arazi yankısı eklenir.
Kullanım: python3 tools/real_guns.py assets/audio
"""
import os, sys, subprocess
import numpy as np
from scipy import signal
sys.path.insert(0, os.path.dirname(__file__))
import gun_synth as g

SR = g.SR
RAW = os.path.join(os.path.dirname(__file__), "raw_sounds")


def load(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(RAW, name), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(np.float64)


def shots(x, thr_db=-14.0, min_gap=0.35, length=0.9):
    """Kayıttaki tek tek atışları bulur (ani yükselme)."""
    env = np.sqrt(np.convolve(x ** 2, np.ones(64) / 64, "same"))
    db = 20 * np.log10(env / (env.max() + 1e-9) + 1e-9)
    out, last = [], -1e9
    for i in np.nonzero(db > thr_db)[0]:
        if i - last > min_gap * SR:
            start = max(0, i - int(0.003 * SR))
            seg = x[start:start + int(length * SR)].copy()
            fo = int(0.08 * SR)
            seg[-fo:] *= np.linspace(1, 0, fo)
            out.append(seg / (np.abs(seg).max() + 1e-9))
        last = i if i - last > min_gap * SR else last
    return out


def pitch(x, k):
    """k>1 tizleştirir ve kısaltır (küçük namlu), k<1 kalınlaştırır (büyük namlu)."""
    m = int(len(x) / k)
    return signal.resample(x, m)


def mix(parts, total=4.0):
    buf = np.zeros(int(total * SR))
    for x, at, gain in parts:
        i = int(at * SR)
        m = min(len(x), len(buf) - i)
        buf[i:i + m] += x[:m] * gain
    end = np.max(np.nonzero(np.abs(buf) > 1e-4)) + 1
    return buf[:end]


def soft_clip(x, drive=1.4):
    return np.tanh(x * drive) / np.tanh(drive)


def main(out):
    bp = shots(load("oga_Black_Powder.wav"), length=0.6)
    big = shots(load("oga_Unkown.wav"), length=1.3)
    mag = shots(load("oga_22_Magnum.wav"), length=0.6)
    print("bulunan atış: kara barut %d, büyük %d, magnum %d" % (len(bp), len(big), len(mag)))
    nps_musket = load("nri-MusketFireMIMA.mp3")
    nps_cannon = load("nri-cannon.mp3")

    res = {}
    # Fitilli tüfek: yumuşak kol düşüşü, fitil cızırtısı, kısa gecikme, iri ve boğuk patlama
    fuse = g.pan_flash(0.14, 0.35)
    res["matchlock_shot"] = g.outdoor(mix([
        (g.click(1700, 0.02, 0.25), 0.0, 1.0), (fuse, 0.01, 1.0),
        (g.lp(pitch(bp[0], 0.9), 6000), 0.07, 1.0), (g.lp(pitch(bp[3], 0.82), 1500), 0.072, 0.35)]), 1.6, 0.16)
    # Çakmaklı tüfek: sert çakmak tıkı, kıvılcım, hızlı ateşleme
    res["flintlock_shot"] = g.outdoor(mix([
        (g.click(3400, 0.012, 0.45), 0.0, 1.0), (g.pan_flash(0.05, 0.4), 0.012, 1.0),
        (bp[1], 0.032, 1.0), (g.lp(pitch(bp[4], 0.85), 1500), 0.034, 0.3)]), 1.5, 0.15)
    # Yivli tüfek (Şeşhane, Baker, Jäger): daha keskin ve uzun yankılı
    res["rifle_shot"] = g.outdoor(mix([
        (g.click(3600, 0.01, 0.4), 0.0, 1.0), (g.pan_flash(0.04, 0.3), 0.01, 1.0),
        (big[0] if big else bp[2], 0.026, 1.0), (bp[2], 0.026, 0.35)]), 1.3, 0.1)
    # Tabancalar: küçük barut, kısa ve tiz
    res["pistol_shot"] = g.outdoor(mix([
        (g.click(3800, 0.01, 0.45), 0.0, 1.0), (g.pan_flash(0.035, 0.35), 0.008, 1.0),
        (pitch(bp[5], 1.22)[: int(0.5 * SR)], 0.022, 1.0), (mag[0] if mag else bp[5], 0.022, 0.3)]), 1.1, 0.12)
    res["pistol_shot2"] = g.outdoor(mix([
        (g.click(3500, 0.01, 0.45), 0.0, 1.0), (g.pan_flash(0.04, 0.35), 0.009, 1.0),
        (pitch(bp[2], 1.12)[: int(0.55 * SR)], 0.024, 1.0), (mag[1] if len(mag) > 1 else bp[2], 0.024, 0.25)]), 1.2, 0.12)
    res["musket_shot"] = res["flintlock_shot"]
    # Top: NPS gerçek top atışı + yakın çatırtı ve derin gövde
    env = np.sqrt(np.convolve(nps_cannon ** 2, np.ones(64) / 64, "same"))
    c0 = max(0, int(np.argmax(env > env.max() * 0.2)) - int(0.01 * SR))
    can = nps_cannon[c0:]
    can = can / np.abs(can).max()
    low = g.lp(can, 180) * 1.2
    crack = g.hp(pitch(bp[0], 0.55), 900)[: int(0.4 * SR)]
    res["cannon_fire"] = g.outdoor(soft_clip(mix([(can, 0.0, 1.0), (low, 0.0, 1.0), (crack, 0.0, 0.45)]), 1.6), 2.2, 0.12)
    # Salvo: NPS gerçek tüfek salvosu + yakındaki birkaç atış
    m0 = int(3.2 * SR)
    vol = nps_musket[m0:]
    vol = vol / np.abs(vol).max()
    near = [(g.lp(bp[i % len(bp)], 4000), 0.02 + i * 0.045, 0.45) for i in range(5)]
    res["musket_volley"] = g.outdoor(soft_clip(mix([(vol, 0.0, 1.0)] + near), 1.3), 1.0, 0.1)

    for k, x in res.items():
        g.save(os.path.join(out, k + ".wav"), x, 0.95)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
