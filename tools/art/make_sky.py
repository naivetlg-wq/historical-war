import numpy as np, cv2, sys
W, H = 2048, 1024
def fbm_tile(n, seed, base=4, oct=7):
    r = np.random.default_rng(seed); acc = np.zeros((n, n), np.float32); amp = 1; tot = 0
    for o in range(oct):
        s = base * 2 ** o
        g = r.random((s, s)).astype(np.float32)
        g = np.tile(g, (3, 3))
        up = cv2.resize(g, (n * 3, n * 3), interpolation=cv2.INTER_CUBIC)[n:2 * n, n:2 * n]
        acc += up * amp; tot += amp; amp *= 0.55
    return acc / tot
def make(name, sun_az_deg, sun_el_deg, horizon, mid, top, cloud_dark, cloud_lit, cover, seed):
    N = 1024
    f1 = fbm_tile(N, seed, 3); f2 = fbm_tile(N, seed + 1, 8)
    v, u = np.mgrid[0:H, 0:W].astype(np.float32)
    az = (u / W) * 2 * np.pi            # 0..2pi
    el = (0.5 - v / H) * np.pi          # +pi/2 üst
    sa, se = np.radians(sun_az_deg), np.radians(sun_el_deg)
    # yönler
    dx, dy, dz = np.cos(el) * np.sin(az), np.sin(el), np.cos(el) * np.cos(az)
    sx, sy, sz = np.cos(se) * np.sin(sa), np.sin(se), np.cos(se) * np.cos(sa)
    cs = np.clip(dx * sx + dy * sy + dz * sz, -1, 1)
    elp = np.clip(el, 0.0, None)
    t = np.clip(elp / (np.pi / 2), 0, 1)
    # gökyüzü gradyanı
    sky = np.where((t < 0.12)[..., None], np.array(horizon) * (1 - t[..., None] / 0.12) + np.array(mid) * (t[..., None] / 0.12),
                   np.array(mid) * (1 - np.clip((t[..., None] - 0.12) / 0.6, 0, 1)) + np.array(top) * np.clip((t[..., None] - 0.12) / 0.6, 0, 1))
    glow = np.exp((cs - 1) * 6.0)[..., None] * 0.9 + np.exp((cs - 1) * 60.0)[..., None] * 1.2
    sky = sky + glow * np.array([1.0, 0.72, 0.42])
    # bulutlar: düzlem izdüşümü (ufka doğru sıkışır)
    d = 1.0 / np.tan(np.clip(el, 0.02, None) + 0.03)
    px = (d * np.sin(az) * 0.09) % 1.0; pz = (d * np.cos(az) * 0.09) % 1.0
    mx = (px * N).astype(np.float32); my = (pz * N).astype(np.float32)
    c1 = cv2.remap(f1, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    c2 = cv2.remap(f2, mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    dens = np.clip((c1 * 0.75 + c2 * 0.35 - (1.0 - cover)) * 3.2, 0, 1)
    dens *= np.clip(el / 0.04, 0, 1)
    light = np.clip(np.exp((cs - 1) * 2.5) * 1.1 + (1 - t) * 0.35, 0, 1.4)[..., None]
    edge = np.clip(1 - np.abs(dens - 0.5) * 2, 0, 1)[..., None]       # bulut kenarları güneşe karşı parlar
    ccol = np.array(cloud_dark) * (1 - light * 0.6) + np.array(cloud_lit) * light * 0.8 + edge * np.exp((cs - 1) * 4)[..., None] * np.array([1.0, 0.7, 0.4]) * 0.9
    img = sky * (1 - dens[..., None]) + ccol * dens[..., None]
    # ufkun altı: koyu toprak
    below = (el < 0)[..., None]
    img = np.where(below, np.array(horizon) * 0.45 * np.exp(el * 6)[..., None] + np.array([0.06, 0.05, 0.04]), img)
    img = np.clip(img, 0, 1) ** (1 / 1.0)
    cv2.imwrite(name, (img[..., ::-1] * 255).astype(np.uint8), [cv2.IMWRITE_JPEG_QUALITY, 92])
out = sys.argv[1]
make(out + "/dusk_amber.jpg", 180, 7, (0.98, 0.72, 0.42), (0.62, 0.46, 0.34), (0.22, 0.2, 0.2), (0.16, 0.13, 0.12), (0.9, 0.62, 0.38), 0.62, 3)
make(out + "/dusk_storm.jpg", 180, 5, (0.92, 0.62, 0.36), (0.45, 0.36, 0.30), (0.14, 0.13, 0.13), (0.11, 0.1, 0.1), (0.75, 0.5, 0.32), 0.78, 11)
make(out + "/dusk_red.jpg", 180, 4, (0.95, 0.5, 0.28), (0.55, 0.3, 0.22), (0.2, 0.15, 0.17), (0.14, 0.09, 0.09), (0.85, 0.45, 0.28), 0.6, 21)
print("ok")
