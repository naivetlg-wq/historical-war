#!/usr/bin/env python3
"""Barutlu silahların gerçekçi atış sesleri (sentez, telifsiz).
Kara barut silahının ses yapısı:
  1) Ateşleme mekanizması: fitil kolunun düşmesi (fitilli) ya da çakmak taşının
     çeliğe vurması (çakmaklı) – kısa metal tık.
  2) Falya (hazne) barutunun parlaması: kısa "fış" sesi; asıl atıştan önce ~40-120 ms.
  3) Namlu patlaması: çok keskin çatırtı (şok dalgası) + gövdeli patlama (alçak frekans)
     + kara barutun uzun, boğuk gürlemesi.
  4) Açık arazi yankısı: yerden ve ağaçlardan erken yansımalar + uzun yuvarlanan kuyruk.
Oyunda namlu alevi sesle aynı anda görünsün diye ateşleme gecikmesi kısa tutuldu (≤40 ms).
Kullanım: python3 tools/gun_synth.py assets/audio
"""
import os, sys, wave
import numpy as np
from scipy import signal

SR = 44100
rng = np.random.default_rng(1529)


def lp(x, f, o=2):
    b, a = signal.butter(o, min(f / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def hp(x, f, o=2):
    b, a = signal.butter(o, min(f / (SR / 2), 0.99), "high")
    return signal.lfilter(b, a, x)


def bp(x, lo, hi, o=2):
    b, a = signal.butter(o, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def n(sec):
    return int(SR * sec)


def ex(N, tau):
    return np.exp(-np.arange(N) / (SR * tau))


def place(buf, x, at):
    i = n(at)
    m = min(len(x), len(buf) - i)
    if m > 0:
        buf[i:i + m] += x[:m]


def click(f=3200, dur=0.012, amp=1.0):
    N = n(dur)
    t = np.arange(N) / SR
    return (np.sin(2 * np.pi * f * t) * 0.6 + hp(rng.standard_normal(N), 2000) * 0.8) * ex(N, dur / 4) * amp


def pan_flash(dur=0.07, amp=0.5):
    N = n(dur)
    x = bp(rng.standard_normal(N), 900, 7000) * (1 - np.exp(-np.arange(N) / (SR * 0.004))) * ex(N, dur / 3)
    return x * amp


def blast(size=1.0, sharp=1.0, body_f=75.0, roar=0.35):
    """size: barut miktarı (tabanca 0.5, tüfek 1, top 3). sharp: çatırtı keskinliği."""
    dur = 0.6 + roar * 1.5
    N = n(dur)
    t = np.arange(N) / SR
    w = rng.standard_normal(N)
    # Şok dalgası çatırtısı
    crack = hp(w, 1800 * sharp) * ex(N, 0.0025 * sharp ** -0.5) * 1.6 * sharp
    # Gövdeli patlama
    thump = np.sin(2 * np.pi * (body_f * t - body_f * 0.8 * t * t * 3)) * ex(N, 0.05 * size) * 1.4
    boom = lp(w, 700 / size ** 0.4) * ex(N, 0.09 * size) * 2.2 * size ** 0.5
    # Kara barut gürlemesi (uzun, boğuk)
    rumble = lp(w, 1400) * ex(N, roar * size ** 0.5) * 0.8
    x = crack + thump + boom + rumble
    x[: n(0.0008)] *= np.linspace(0, 1, n(0.0008))
    return np.tanh(x * 1.3)


def outdoor(x, tail=1.8, wet=0.35, trees=True):
    """Açık arazi: yer yansıması + ağaç/tepe yankıları + uzun yuvarlanan kuyruk."""
    N = len(x) + n(tail)
    out = np.zeros(N)
    out[: len(x)] += x
    out[n(0.004): n(0.004) + len(x)] += x * 0.45            # yer yansıması
    if trees:
        for d, g in ((0.09, 0.22), (0.16, 0.16), (0.27, 0.13), (0.41, 0.09), (0.63, 0.06)):
            y = lp(x, 2500) * g
            out[n(d): n(d) + len(y)] += y[: N - n(d)]
    ir = rng.standard_normal(n(tail)) * ex(n(tail), tail / 5)
    ir = lp(ir, 1800)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    rev = signal.fftconvolve(x, ir)[:N]
    out[: len(rev)] += rev * wet * 3
    return out


def save(path, x, peak=0.95):
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    fo = n(0.08)
    x[-fo:] *= np.linspace(1, 0, fo)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("  ", os.path.basename(path), "%.2f sn" % (len(x) / SR))


def gun(kind):
    buf = np.zeros(n(3.5))
    if kind == "matchlock":     # fitilli tüfek: yumuşak kol düşüşü, uzun ateşleme gecikmesi, iri barut
        place(buf, click(1800, 0.02, 0.35), 0.0)
        place(buf, pan_flash(0.12, 0.55), 0.008)
        place(buf, blast(1.15, 0.85, 68, 0.45), 0.04)
    elif kind == "flintlock":   # çakmaklı tüfek: sert çakmak tıkı + kıvılcım + hızlı ateşleme
        place(buf, click(3400, 0.012, 0.6), 0.0)
        place(buf, hp(rng.standard_normal(n(0.02)), 4000) * ex(n(0.02), 0.004) * 0.5, 0.004)
        place(buf, pan_flash(0.06, 0.5), 0.012)
        place(buf, blast(1.0, 1.0, 75, 0.38), 0.03)
    elif kind == "rifle":       # yivli tüfek: sıkı kurşun, daha keskin çatırtı, daha az gürleme
        place(buf, click(3600, 0.01, 0.55), 0.0)
        place(buf, pan_flash(0.05, 0.4), 0.01)
        place(buf, blast(0.95, 1.35, 85, 0.28), 0.025)
    elif kind == "pistol":      # çakmaklı tabanca: küçük barut, kısa ve tiz
        place(buf, click(3800, 0.01, 0.55), 0.0)
        place(buf, pan_flash(0.04, 0.4), 0.008)
        place(buf, blast(0.55, 1.15, 105, 0.22), 0.022)
    elif kind == "pistol2":     # uzun namlulu süvari tabancası
        place(buf, click(3500, 0.01, 0.5), 0.0)
        place(buf, pan_flash(0.045, 0.42), 0.009)
        place(buf, blast(0.7, 1.1, 95, 0.26), 0.024)
    elif kind == "cannon":      # top: derin gümbürtü, uzun yuvarlanan yankı
        place(buf, pan_flash(0.15, 0.4), 0.0)
        place(buf, blast(3.2, 0.7, 42, 0.9), 0.03)
    tail = {"cannon": 3.2, "pistol": 1.3, "pistol2": 1.4, "rifle": 1.7}.get(kind, 1.9)
    wet = {"cannon": 0.45, "pistol": 0.28}.get(kind, 0.34)
    end = np.max(np.nonzero(np.abs(buf) > 1e-4)) + 1
    return outdoor(buf[:end], tail, wet)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
    for name, kind in (("matchlock_shot", "matchlock"), ("flintlock_shot", "flintlock"), ("rifle_shot", "rifle"),
                       ("pistol_shot", "pistol"), ("pistol_shot2", "pistol2"), ("cannon_fire", "cannon")):
        save(os.path.join(out, name + ".wav"), gun(kind))
    # Eski adla uyum: musket_shot = çakmaklı tüfek
    save(os.path.join(out, "musket_shot.wav"), gun("flintlock"))
