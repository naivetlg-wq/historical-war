"""Prosedürel PBR dokular (albedo, normal, ORM) - numpy + OpenCV."""
import numpy as np, cv2, os

OUT = "/home/claude/hwart/tex"
os.makedirs(OUT, exist_ok=True)
N = 1024
rng = np.random.default_rng(7)


def fbm(n=N, octaves=6, seed=0, base=4):
    r = np.random.default_rng(seed)
    acc = np.zeros((n, n), np.float32); amp = 1.0; tot = 0
    for o in range(octaves):
        s = base * 2 ** o
        g = r.random((s, s)).astype(np.float32)
        g = np.tile(g, (2, 2))
        up = cv2.resize(g, (n * 2, n * 2), interpolation=cv2.INTER_CUBIC)[:n, :n]
        acc += up * amp; tot += amp; amp *= 0.5
    return acc / tot


def normal_from_height(h, strength=4.0):
    h = h.astype(np.float32)
    gx = cv2.Sobel(h, cv2.CV_32F, 1, 0, ksize=3, borderType=cv2.BORDER_REFLECT)
    gy = cv2.Sobel(h, cv2.CV_32F, 0, 1, ksize=3, borderType=cv2.BORDER_REFLECT)
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.stack([(nx / l + 1) / 2, (ny / l + 1) / 2, (nz / l + 1) / 2], -1)


def save(name, rgb, normal, rough, metal, ao=None):
    if ao is None:
        ao = np.ones_like(rough)
    def w(fn, img):
        img = np.clip(img * 255, 0, 255).astype(np.uint8)
        cv2.imwrite(os.path.join(OUT, fn), img[..., ::-1] if img.ndim == 3 else img)
    w(name + "_albedo.png", rgb)
    w(name + "_normal.png", normal)
    # glTF ORM: R=AO, G=roughness, B=metallic
    w(name + "_orm.png", np.stack([ao, rough, metal], -1))


def lerp(a, b, t):
    return a + (b - a) * t[..., None]


def fabric(name, c1, c2, trim=None):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    weave = (np.sin(x * np.pi / 2.0) * np.sin(y * np.pi / 2.0)) * 0.5 + 0.5
    n = fbm(seed=1); n2 = fbm(seed=2, base=16)
    t = np.clip(n * 0.8 + weave * 0.15 + n2 * 0.25 - 0.3, 0, 1)
    rgb = lerp(np.array(c1, np.float32), np.array(c2, np.float32), t)
    dirt = np.clip(fbm(seed=3, base=3) * 1.6 - 0.9, 0, 1)
    rgb = rgb * (1 - dirt[..., None] * 0.35)
    h = weave * 0.5 + n2 * 0.5
    rough = 0.85 + 0.1 * n
    metal = np.zeros_like(rough)
    if trim is not None:                                  # altın şerit (UV'nin alt kısmı)
        band = ((y > N * 0.90) & (y < N * 0.97)).astype(np.float32)
        motif = (np.sin(x * 0.16) * np.sin((y - N * 0.935) * 0.4) > 0.15).astype(np.float32) * band
        gold = np.array(trim, np.float32) * (0.75 + 0.25 * fbm(seed=9, base=32))[..., None]
        rgb = lerp(rgb, gold, band * 0.6 + motif * 0.4)
        rough = rough * (1 - band * 0.45)
        metal = band * 0.6
        h = h + motif * 0.6
    save(name, rgb, normal_from_height(cv2.GaussianBlur(h, (3, 3), 0), 2.5), rough, metal)


def mail(name):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    cell = 16.0
    h = np.zeros((N, N), np.float32)
    for oy, ox in ((0, 0), (cell / 2, cell / 2)):
        cy = (y + oy) % cell - cell / 2; cx = (x + ox) % (cell) - cell / 2
        r = np.sqrt(cx * cx * 0.9 + cy * cy * 1.3)
        ring = np.clip(1 - np.abs(r - 5.2) / 1.8, 0, 1)
        h = np.maximum(h, ring)
    gaps = (h < 0.05).astype(np.float32)
    n = fbm(seed=4)
    rust = np.clip(fbm(seed=5, base=6) * 1.8 - 1.05, 0, 1)
    steel = np.array([0.72, 0.72, 0.74], np.float32)
    rgb = steel[None, None] * (0.55 + 0.6 * h)[..., None] * (0.8 + 0.3 * n)[..., None]
    rgb = lerp(rgb, np.array([0.35, 0.2, 0.1], np.float32), rust * 0.7)
    rgb = rgb * (1 - gaps[..., None] * 0.85)
    rough = 0.35 + 0.3 * (1 - h) + rust * 0.4
    metal = np.clip(h * 1.2, 0, 1) * (1 - rust * 0.6)
    save(name, rgb, normal_from_height(h, 6.0), rough, metal, ao=0.4 + 0.6 * h)


def steel(name, lames=0):
    y, x = np.mgrid[0:N, 0:N].astype(np.float32)
    brushed = cv2.GaussianBlur(rng.random((N, N)).astype(np.float32), (41, 1), 0)
    n = fbm(seed=6)
    scratches = np.zeros((N, N), np.float32)
    for _ in range(260):
        p = rng.integers(0, N, 2); a = rng.random() * np.pi; L = rng.integers(10, 80)
        q = (p + L * np.array([np.cos(a), np.sin(a)])).astype(int)
        cv2.line(scratches, tuple(int(v) for v in p), tuple(int(v) for v in q), 1.0, 1)
    h = brushed * 0.3 + scratches * 0.2
    base = np.array([0.42, 0.43, 0.45], np.float32)
    rgb = base[None, None] * (0.75 + 0.3 * n + 0.15 * brushed - 0.1 * scratches)[..., None]
    if lames:
        ph = (y / N * lames) % 1.0
        edge = np.clip(1 - np.abs(ph - 0.97) / 0.03, 0, 1)
        h = h + np.clip(ph * 1.2, 0, 1) * 0.6
        rgb = rgb * (1 - edge[..., None] * 0.6)
        rivet = ((((x % 64) - 32) ** 2 + ((ph * N / lames) - 10) ** 2) < 16).astype(np.float32)
        h = h + rivet * 0.8
        brass = np.array([0.75, 0.55, 0.25], np.float32)
        rgb = lerp(rgb, brass, rivet)
    grime = np.clip(fbm(seed=14, base=5) * 1.7 - 0.8, 0, 1)
    rgb = rgb * (1 - grime[..., None] * 0.35)
    rough = 0.38 + 0.25 * n + scratches * 0.12 + grime * 0.25
    save(name, rgb, normal_from_height(h, 3.0), rough, np.full_like(rough, 0.95))


def leather(name, c):
    n = fbm(seed=7, base=24); n2 = fbm(seed=8, base=6)
    crack = cv2.Laplacian(fbm(seed=10, base=48), cv2.CV_32F)
    h = n * 0.6 + np.clip(crack * 8, -0.2, 0.2)
    rgb = np.array(c, np.float32)[None, None] * (0.7 + 0.35 * n2 + 0.15 * n)[..., None]
    rough = 0.55 + 0.25 * n2
    save(name, rgb, normal_from_height(h, 3.0), rough, np.zeros_like(rough))


def skin(name, tone=(0.68, 0.48, 0.38)):
    n = fbm(seed=11, base=8); pores = fbm(seed=12, base=128)
    red = np.clip(fbm(seed=13, base=5) * 1.5 - 0.6, 0, 1)
    rgb = np.array(tone, np.float32)[None, None] * (0.9 + 0.15 * n)[..., None]
    rgb = lerp(rgb, np.array([0.62, 0.32, 0.27], np.float32), red * 0.35)
    rough = 0.5 + 0.15 * pores
    save(name, rgb, normal_from_height(pores, 1.5), rough, np.zeros_like(rough))


if __name__ == "__main__":
    fabric("kaftan", (0.42, 0.04, 0.05), (0.62, 0.09, 0.08), trim=(0.85, 0.65, 0.25))
    fabric("kaftan_blue", (0.06, 0.10, 0.28), (0.10, 0.16, 0.38), trim=(0.85, 0.65, 0.25))
    fabric("kaftan_green", (0.08, 0.22, 0.12), (0.12, 0.32, 0.17), trim=(0.85, 0.65, 0.25))
    fabric("felt_white", (0.82, 0.80, 0.74), (0.92, 0.90, 0.85))
    fabric("kaftan_body", (0.42, 0.04, 0.05), (0.62, 0.09, 0.08))
    fabric("kaftan_blue_body", (0.06, 0.10, 0.28), (0.10, 0.16, 0.38))
    fabric("kaftan_green_body", (0.08, 0.22, 0.12), (0.12, 0.32, 0.17))
    fabric("kaftan_brown", (0.30, 0.18, 0.10), (0.42, 0.27, 0.15), trim=(0.75, 0.55, 0.22))
    fabric("kaftan_brown_body", (0.30, 0.18, 0.10), (0.42, 0.27, 0.15))
    fabric("kaftan_teal", (0.06, 0.22, 0.22), (0.10, 0.32, 0.30), trim=(0.85, 0.65, 0.25))
    fabric("kaftan_teal_body", (0.06, 0.22, 0.22), (0.10, 0.32, 0.30))
    fabric("turban", (0.86, 0.84, 0.78), (0.95, 0.93, 0.88))
    fabric("salvar", (0.25, 0.05, 0.06), (0.38, 0.08, 0.08))
    fabric("sash", (0.55, 0.38, 0.12), (0.75, 0.55, 0.2))
    mail("mail")
    steel("steel")
    steel("plates", lames=10)
    steel("lamellar", lames=28)
    leather("leather", (0.62, 0.42, 0.12))
    leather("leather_brown", (0.34, 0.2, 0.1))
    leather("leather_dark", (0.18, 0.11, 0.07))
    skin("skin")
    print(sorted(os.listdir(OUT)))
