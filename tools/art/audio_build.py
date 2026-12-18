"""İndirilen ücretsiz sesleri (Pixabay) oyunun ses adlarına göre işler: kırp, normalize et, mono wav / ogg müzik."""
import subprocess, os, numpy as np, soundfile as sf

SRC = "/home/claude/raw/HW_kaynaklar/audio"
DST = "/home/claude/historical-war/assets/audio"
SR = 44100


def load(rel):
    out = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(SRC, rel), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).copy()


def trim(x, max_len=None, thr_db=-45, pre=0.005, fade=0.04):
    a = np.abs(x)
    thr = a.max() * 10 ** (thr_db / 20)
    idx = np.nonzero(a > thr)[0]
    if len(idx) == 0:
        return x
    s = max(0, idx[0] - int(pre * SR)); e = idx[-1] + 1
    y = x[s:e]
    if max_len and len(y) > max_len * SR:
        y = y[:int(max_len * SR)]
    f = min(int(fade * SR), len(y) // 3)
    if f > 0:
        y[-f:] *= np.linspace(1, 0, f) ** 2
    return y


def norm(x, peak_db=-1.0):
    p = np.abs(x).max()
    return x if p == 0 else x * (10 ** (peak_db / 20) / p)


def wav(name, x, peak_db=-1.0):
    sf.write(os.path.join(DST, name + ".wav"), norm(x, peak_db).astype(np.float32), SR, subtype="PCM_16")


def onsets(x, n, win=0.35, gap=0.28):
    env = np.convolve(np.abs(x), np.ones(int(0.01 * SR)) / (0.01 * SR), "same")
    peaks = []
    order = np.argsort(env)[::-1]
    for i in order:
        if env[i] < env.max() * 0.25 or len(peaks) >= n * 4:
            break
        if all(abs(i - p) > gap * SR for p in peaks):
            peaks.append(i)
    peaks = sorted(peaks[: n * 2])[:n]
    out = []
    for p in peaks:
        s = max(0, p - int(0.03 * SR))
        seg = x[s:s + int(win * SR)].copy()
        f = int(0.08 * SR); seg[-f:] *= np.linspace(1, 0, f) ** 2
        out.append(seg)
    return out


def loop_mix(parts, length):
    """parts: [(dizi, kazanç)] -> length saniyelik, uçları yumuşak geçişli döngü."""
    L = int(length * SR)
    y = np.zeros(L, np.float32)
    for x, g in parts:
        reps = int(np.ceil(L / len(x)))
        y += np.tile(x, reps)[:L] * g
    xf = int(1.5 * SR)
    y[:xf] = y[:xf] * np.linspace(0, 1, xf) + y[-xf:] * np.linspace(1, 0, xf)
    return y[:-xf]


def music(name, rel, max_len=None):
    args = ["ffmpeg", "-v", "error", "-y", "-i", os.path.join(SRC, rel)]
    if max_len:
        args += ["-t", str(max_len)]
    args += ["-af", "loudnorm=I=-16:TP=-1.5:LRA=11,afade=t=in:d=1.5" + (",afade=t=out:st=%d:d=3" % (max_len - 3) if max_len else ""),
             "-ac", "2", "-ar", str(SR), "-c:a", "libvorbis", "-q:a", "4", os.path.join(DST, name + ".ogg")]
    subprocess.run(args, check=True)


SIMPLE = {   # oyun adı: (kaynak, en uzun süre sn)
    "sword_swing": ("sfx/sword_swing_0.mp3", 0.8), "sword_hit": ("sfx/sword_hit_0.mp3", 1.0),
    "sword_draw": ("sfx/sword_draw_0.mp3", 1.5), "hit_armor": ("sfx/hit_armor_1.mp3", 1.0),
    "hit_flesh": ("sfx/hit_flesh_0.mp3", 0.8), "shield_hit": ("sfx/shield_hit_0.mp3", 1.2),
    "bow_shot": ("sfx/bow_shot_0.mp3", 1.2), "bow_draw": ("sfx/bow_draw_1.mp3", 0.8),
    "arrow_impact": ("sfx/arrow_impact_1.mp3", 0.6), "arrow_volley": ("sfx/arrow_volley_0.mp3", 5.0),
    "cannon_fire": ("sfx/cannon_fire_0.mp3", 4.0), "explosion": ("sfx/explosion_1.mp3", 3.5),
    "musket_shot": ("sfx/musket_shot_0.mp3", 1.6), "matchlock_shot": ("sfx/musket_shot_3.mp3", 2.2),
    "flintlock_shot": ("sfx/musket_shot_2.mp3", 1.8), "cavalry_charge": ("sfx/cavalry_charge_0.mp3", 8.0),
    "war_horn": ("sfx/war_horn_0.mp3", 6.0), "enemy_fall": ("sfx/enemy_fall_1.mp3", 1.5),
    "player_hurt": ("sfx/player_hurt_1.mp3", 0.9), "stone_impact": ("sfx/stone_impact_0.mp3", 1.6),
    "crossbow_shot": ("sfx/crossbow_shot_0.mp3", 1.2), "shell_whistle": ("sfx/shell_whistle_0.mp3", 2.0),
    "ui_click": ("sfx/ui_click_1.mp3", 0.4), "weapon_switch": ("sfx/weapon_switch_1.mp3", 0.8),
}

if __name__ == "__main__":
    done = []
    for name, (rel, ml) in SIMPLE.items():
        pk = -3.0 if name in ("ui_click", "weapon_switch", "bow_draw") else -1.0
        wav(name, trim(load(rel), ml), pk); done.append(name)
    # tüfek yaylım ateşi: 5 atışı küçük gecikmelerle üst üste
    rng = np.random.default_rng(4)
    shots = [trim(load(r), 1.8) for r in ("sfx/musket_shot_0.mp3", "sfx/musket_shot_2.mp3", "sfx/musket_shot_3.mp3")]
    vol = np.zeros(int(3.0 * SR), np.float32)
    for k in range(7):
        s = shots[k % 3]; d = int(rng.uniform(0, 0.9) * SR)
        vol[d:d + len(s)] += s[:len(vol) - d] * rng.uniform(0.5, 1.0)
    wav("musket_volley", trim(vol, 3.0)); done.append("musket_volley")
    # ayak sesleri: toprak/çakıl kaydından tek tek adımlar
    steps = onsets(load("sfx/footstep_0.mp3"), 3, win=0.26)
    for i, s in enumerate(steps):
        wav("footstep_%d" % (i + 1), s, -3.0); done.append("footstep_%d" % (i + 1))
    # nal sesleri: dörtnal kaydından tek vuruşlar
    hooves = onsets(load("sfx/hoof_0.mp3"), 3, win=0.2, gap=0.2)
    for i, s in enumerate(hooves):
        wav("hoof_%d" % (i + 1), s, -3.0); done.append("hoof_%d" % (i + 1))
    # savaş davulu (döngü) ve ortam (rüzgâr + uzak savaş)
    wav("war_drums", trim(load("sfx/war_drums_2.mp3"), None, thr_db=-60, fade=0.01), -2.0); done.append("war_drums")
    wind = load("sfx/wind_1.mp3")[: 70 * SR]
    battle = load("sfx/ambience_battle_0.mp3")
    wav("ambience_battle", loop_mix([(wind / (np.abs(wind).max() + 1e-9), 0.8), (battle / (np.abs(battle).max() + 1e-9), 0.18)], 60), -6.0)
    done.append("ambience_battle")
    # müzikler
    music("music_turk_ancient", "music/turk_ancient_1.mp3")
    music("music_turk_medieval", "music/turk_medieval_0.mp3")
    music("music_turk_modern", "music/turk_modern_0.mp3")
    music("music_menu", "music/menu_0.mp3")
    print("OK", len(done), done)
