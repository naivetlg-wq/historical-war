"""MakeHuman UV'sine konuma bağlı ten dokusu çizer (sakal gölgesi, kaş, dudak, yanak)."""
import numpy as np, cv2
from textures import fbm, normal_from_height

S = 2048


def color_at(p, tone):
    x, y, z = p
    c = np.array(tone, np.float32)
    ax = abs(x)
    face = z < -0.09 and y > 1.56
    # yanak kızarıklığı
    if face and 0.03 < ax < 0.07 and 1.62 < y < 1.66:
        c = c * 0.93 + np.array([0.70, 0.36, 0.30]) * 0.07
    # sakal tıraşı gölgesi (çene, dudak üstü, yanak altı)
    if face and 1.565 < y < 1.632 and ax < 0.075 and not (ax < 0.024 and abs(y - 1.607) < 0.008):
        k = 0.5 if y > 1.618 else 0.8
        c = c * (1 - 0.32 * k) + np.array([0.16, 0.13, 0.12]) * 0.32 * k
    # dudaklar
    if face and ax < 0.024 and abs(y - 1.607) < 0.0075 and z < -0.145:
        c = np.array([0.55, 0.30, 0.27])
    # kaşlar
    if face and abs(y - (1.694 + 0.004 * (ax - 0.012) / 0.04)) < 0.0055 and 0.008 < ax < 0.052 and z < -0.13:
        c = np.array([0.09, 0.06, 0.045])
    # göz çevresi hafif koyu
    if face and abs(y - 1.676) < 0.012 and 0.015 < ax < 0.05:
        c = c * 0.9
    # boyun / ense biraz daha açık değil, kulak kırmızımsı
    if ax > 0.075 and 1.62 < y < 1.70 and z > -0.08:
        c = c * 0.95 + np.array([0.7, 0.38, 0.32]) * 0.05
    return c


def bake(V, VT, faces, out_albedo, out_normal, tone=(0.70, 0.50, 0.40)):
    img = np.zeros((S, S, 3), np.float32)
    mask = np.zeros((S, S), np.uint8)
    for f in faces:
        uv = VT[f[1]]
        pts = np.stack([uv[:, 0] * S, (1 - uv[:, 1]) * S], -1).astype(np.int32)
        c = np.mean([color_at(V[i], tone) for i in f[0]], axis=0)
        cv2.fillConvexPoly(img, pts, c.tolist(), lineType=cv2.LINE_AA)
        cv2.fillConvexPoly(mask, pts, 255)
    # ada kenarlarını taşır (dikiş izi kalmasın)
    blur = cv2.GaussianBlur(img, (0, 0), 6)
    bm = cv2.GaussianBlur(mask.astype(np.float32) / 255, (0, 0), 6)[..., None]
    fill = blur / np.maximum(bm, 1e-3)
    m = (mask > 0)[..., None]
    img = np.where(m, cv2.GaussianBlur(img, (0, 0), 1.2), fill)
    n = cv2.resize(fbm(1024, seed=21, base=12), (S, S))
    pores = cv2.resize(fbm(1024, seed=22, base=160), (S, S))
    img = img * (0.94 + 0.1 * n)[..., None] * (0.97 + 0.05 * pores)[..., None]
    cv2.imwrite(out_albedo, np.clip(img[..., ::-1] * 255, 0, 255).astype(np.uint8))
    nrm = normal_from_height(pores, 1.2)
    cv2.imwrite(out_normal, np.clip(nrm[..., ::-1] * 255, 0, 255).astype(np.uint8))
