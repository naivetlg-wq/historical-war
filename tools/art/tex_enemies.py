"""Rakip ordular için kumaş, arma ve zırh dokuları."""
import numpy as np, cv2, os, shutil
from textures import fabric, steel, leather, fbm, normal_from_height, save, lerp, N, OUT

def heraldry(name, field, charge_col, shape, trim=None, count=4):
    """Tekrarlayan arma deseni (haç, kartal) – cyl_uv döşemesine uygun."""
    fabric(name + "_tmp", field, tuple(min(1, c * 1.25) for c in field), trim)
    rgb = cv2.imread(os.path.join(OUT, name + "_tmp_albedo.png"))[..., ::-1].astype(np.float32) / 255
    nrm = cv2.imread(os.path.join(OUT, name + "_tmp_normal.png"))[..., ::-1].astype(np.float32) / 255
    orm = cv2.imread(os.path.join(OUT, name + "_tmp_orm.png"))[..., ::-1].astype(np.float32) / 255
    m = np.zeros((N, N), np.uint8); c = N // count
    for gy in range(count):
        for gx in range(count):
            cx = gx * c + c // 2 + (c // 2 if gy % 2 else 0); cy = gy * c + c // 2
            cx %= N
            if shape == "cross":
                t = c // 9; L = c // 3
                cv2.rectangle(m, (cx - t, cy - L), (cx + t, cy + L), 255, -1)
                cv2.rectangle(m, (cx - L, cy - t), (cx + L, cy + t), 255, -1)
            elif shape == "pattee":
                L = c // 3
                for a in range(4):
                    ang = a * np.pi / 2
                    def rot(px, py):
                        return (int(cx + px * np.cos(ang) - py * np.sin(ang)), int(cy + px * np.sin(ang) + py * np.cos(ang)))
                    pts = np.array([rot(0, -c // 22), rot(L, -L // 2.2), rot(L, L // 2.2), rot(0, c // 22)], np.int32)
                    cv2.fillConvexPoly(m, pts, 255, cv2.LINE_AA)
            elif shape == "eagle":
                s = c / 200.0
                body = [(0, -70), (14, -50), (10, -20), (60, -50), (95, -25), (70, -5), (95, 10), (55, 5), (25, 15), (30, 60), (12, 45), (0, 75)]
                poly = [(cx + int(x * s), cy + int(y * s)) for x, y in body] + [(cx - int(x * s), cy + int(y * s)) for x, y in reversed(body)]
                cv2.fillPoly(m, [np.array(poly, np.int32)], 255, cv2.LINE_AA)
                cv2.circle(m, (cx, cy - int(68 * s)), int(14 * s), 255, -1, cv2.LINE_AA)
    mf = cv2.GaussianBlur(m.astype(np.float32) / 255, (3, 3), 0)
    wear = 0.85 + 0.15 * fbm(seed=21, base=8)
    rgb = lerp(rgb, np.array(charge_col, np.float32) * wear[..., None], mf)
    h = cv2.GaussianBlur(mf, (5, 5), 0)
    nrm2 = normal_from_height(h, 1.2)
    nrm = np.clip((nrm + nrm2) / 2 + np.array([0, 0, 0.0]), 0, 1)
    save(name, rgb, nrm, orm[..., 1], orm[..., 2], orm[..., 0])
    for s in ("albedo", "normal", "orm"):
        os.remove(os.path.join(OUT, f"{name}_tmp_{s}.png"))

def lacquer_lamellar(name, color):
    """Cilalı (lake) lamel: koyu renk, parlak, pirinç perçin yok, ipek bağcık."""
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    rows = 22; cols = 34
    ry = (y / N * rows) % 1.0; cx_ = (x / N * cols + (np.floor(y / N * rows) % 2) * 0.5) % 1.0
    plate = np.clip(np.minimum(ry, 1 - ry) * 9, 0, 1) * np.clip(np.minimum(cx_, 1 - cx_) * 7, 0, 1)
    lace = ((np.abs(cx_ - 0.5) < 0.05) & (ry > 0.15) & (ry < 0.35)).astype(np.float32)
    n = fbm(seed=31, base=10)
    rgb = np.array(color, np.float32)[None, None] * (0.6 + 0.5 * plate + 0.15 * n)[..., None]
    rgb = lerp(rgb, np.array([0.55, 0.12, 0.08], np.float32), lace * 0.9)
    h = plate * 0.8 + ry * 0.4
    rough = 0.28 + 0.2 * n + (1 - plate) * 0.3
    save(name, rgb, normal_from_height(h, 4.0), rough, np.full_like(rough, 0.15), ao=0.5 + 0.5 * plate)

def beard(name, c):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    streak = cv2.GaussianBlur(np.random.default_rng(5).random((N, N)).astype(np.float32), (1, 61), 0)
    streak = (streak - streak.min()) / (streak.max() - streak.min())
    n = fbm(seed=41, base=6)
    rgb = np.array(c, np.float32)[None, None] * (0.55 + 0.8 * streak + 0.2 * n)[..., None]
    save(name, rgb, normal_from_height(streak, 5.0), 0.7 + 0.2 * n, np.zeros_like(n))

if __name__ == "__main__":
    for nm, a, b, tr in [("robe_red", (0.38, 0.05, 0.04), (0.55, 0.10, 0.06), (0.15, 0.1, 0.08)),
                         ("kaftan_purple", (0.22, 0.05, 0.20), (0.34, 0.09, 0.30), (0.85, 0.65, 0.25)),
                         ("kaftan_ochre", (0.55, 0.38, 0.12), (0.70, 0.50, 0.18), (0.25, 0.08, 0.20)),
                         ("robe_white", (0.80, 0.78, 0.72), (0.92, 0.90, 0.85), (0.15, 0.35, 0.18)),
                         ("kaftan_saffron", (0.62, 0.30, 0.06), (0.78, 0.42, 0.10), (0.85, 0.65, 0.25)),
                         ("buff", (0.55, 0.42, 0.24), (0.66, 0.52, 0.32), None)]:
        fabric(nm, a, b, trim=tr)
        fabric(nm + "_body", a, b)
    fabric("sash_red", (0.55, 0.06, 0.05), (0.72, 0.1, 0.08))
    fabric("trouser_dark", (0.12, 0.10, 0.09), (0.18, 0.15, 0.13))
    fabric("salvar_purple", (0.20, 0.06, 0.18), (0.30, 0.10, 0.26))
    fabric("salvar_blue", (0.10, 0.12, 0.28), (0.16, 0.2, 0.38))
    heraldry("surcoat_en", (0.86, 0.84, 0.78), (0.66, 0.06, 0.05), "cross")
    heraldry("surcoat_cru", (0.60, 0.06, 0.05), (0.92, 0.90, 0.84), "pattee")
    heraldry("surcoat_hre", (0.80, 0.62, 0.12), (0.05, 0.04, 0.04), "eagle", count=3)
    lacquer_lamellar("lamellar_black", (0.12, 0.11, 0.10))
    lacquer_lamellar("lamellar_red", (0.42, 0.08, 0.06))
    steel("iron_black")
    a = cv2.imread(os.path.join(OUT, "iron_black_albedo.png")).astype(np.float32) * 0.45
    cv2.imwrite(os.path.join(OUT, "iron_black_albedo.png"), a.astype(np.uint8))
    beard("beard", (0.09, 0.06, 0.04))
    print("ok")
