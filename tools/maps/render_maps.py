"""Kampanya haritaları: Natural Earth (kamu malı) verisinden eski parşömen tarzı bölge haritaları.
Her çağ için bir PNG + Godot'un nokta yerleştirmesi için sınırlar (JSON)."""
import json, math, os
import numpy as np
import cv2
import cairocffi as cairo

RAW = "/home/claude/maps/raw"
OUT = "/home/claude/historical-war/assets/ui/maps"
os.makedirs(OUT, exist_ok=True)
W, H = 1920, 1080

land = json.load(open(f"{RAW}/ne_10m_land.geojson"))
rivers = json.load(open(f"{RAW}/ne_50m_rivers_lake_centerlines.geojson"))
lakes = json.load(open(f"{RAW}/ne_50m_lakes.geojson"))

# çağ: merkez boylam/enlem, yatay genişlik (derece), bölge yazıları (ad, boylam, enlem, boyut)
MAPS = {
    "turk_ancient": ((88.0, 40.5), 68.0, []),
    "turk_medieval": ((45.5, 38.5), 44.0, [("KARADENİZ", 34.5, 43.0, 22), ("AKDENİZ", 30.5, 34.2, 22), ("HAZAR DENİZİ", 50.8, 41.7, 16)]),
    "ottoman": ((31.0, 42.0), 40.0, [("KARADENİZ", 34.5, 43.4, 22), ("AKDENİZ", 26.5, 34.6, 22)]),
    "fr_ancient": ((3.0, 46.6), 19.0, [("AKDENİZ", 5.5, 43.2, 18), ("ATLAS OKYANUSU", -4.5, 46.0, 18)]),
    "fr_medieval": ((3.0, 47.0), 19.0, [("AKDENİZ", 5.5, 43.4, 18), ("ATLAS OKYANUSU", -4.5, 46.0, 18)]),
    "fr_modern": ((7.0, 48.5), 27.0, [("KUZEY DENİZİ", 3.8, 53.0, 18), ("ATLAS OKYANUSU", -4.5, 46.0, 18)]),
}
ERA_OF = {"baideng": "turk_ancient", "herat": "turk_ancient", "talas": "turk_ancient",
          "dandanakan": "turk_medieval", "malazgirt": "turk_medieval", "miryokefalon": "turk_medieval",
          "mohac": "ottoman", "nigbolu": "ottoman", "caldiran": "ottoman",
          "gergovia": "fr_ancient", "alesia_g": "fr_ancient", "poitiers": "fr_medieval", "bouvines": "fr_medieval", "orleans": "fr_medieval",
          "rocroi": "fr_modern", "fontenoy": "fr_modern", "austerlitz": "fr_modern"}


def extents(center, span_lon):
    lon0 = center[0] - span_lon / 2
    lon1 = center[0] + span_lon / 2
    # kare piksel: enlem aralığı = boylam aralığı * (H/W) / cos(orta enlem)
    span_lat = span_lon * (H / W) * math.cos(math.radians(center[1]))
    return lon0, lon1, center[1] - span_lat / 2, center[1] + span_lat / 2


def proj(lon, lat, ex):
    lon0, lon1, lat0, lat1 = ex
    return (lon - lon0) / (lon1 - lon0) * W, (lat1 - lat) / (lat1 - lat0) * H


def rings(geom):
    t = geom["type"]
    if t == "Polygon":
        return geom["coordinates"]
    if t == "MultiPolygon":
        return [r for poly in geom["coordinates"] for r in poly]
    return []


def lines(geom):
    t = geom["type"]
    if t == "LineString":
        return [geom["coordinates"]]
    if t == "MultiLineString":
        return geom["coordinates"]
    return []


def path(ctx, pts, ex, close):
    first = True
    for lon, lat in pts:
        x, y = proj(lon, lat, ex)
        if first:
            ctx.move_to(x, y); first = False
        else:
            ctx.line_to(x, y)
    if close:
        ctx.close_path()


def bbox_hit(pts, ex, pad=5):
    a = np.array(pts)
    return not (a[:, 0].max() < ex[0] - pad or a[:, 0].min() > ex[1] + pad or a[:, 1].max() < ex[2] - pad or a[:, 1].min() > ex[3] + pad)


def noise(seed, scale):
    rng = np.random.default_rng(seed)
    n = np.zeros((H, W), np.float32)
    for oct_, amp in ((scale, 1.0), (scale // 2, 0.5), (scale // 4, 0.25), (8, 0.12)):
        sm = rng.random((H // oct_ + 2, W // oct_ + 2)).astype(np.float32)
        n += amp * cv2.resize(sm, (W, H), interpolation=cv2.INTER_CUBIC)
    n -= n.min(); n /= n.max()
    return n


def render(era, center, span, labels):
    ex = extents(center, span)
    # 1) kara maskesi
    surf = cairo.ImageSurface(cairo.FORMAT_A8, W, H)
    c = cairo.Context(surf); c.set_antialias(cairo.ANTIALIAS_BEST)
    for f in land["features"]:
        for r in rings(f["geometry"]):
            if bbox_hit(r, ex):
                path(c, r, ex, True)
    c.set_fill_rule(cairo.FILL_RULE_WINDING); c.fill()
    for f in lakes["features"]:
        for r in rings(f["geometry"]):
            if bbox_hit(r, ex):
                path(c, r, ex, True)
    c.set_operator(cairo.OPERATOR_CLEAR); c.fill()
    mask = np.frombuffer(surf.get_data(), np.uint8).reshape(H, surf.get_stride())[:, :W].astype(np.float32) / 255.0

    # 2) parşömen kara, koyu deniz, kıyı gölgesi
    n1 = noise(hash(era) % 1000, 256)
    n2 = noise(7, 64)
    parch = np.stack([0.60 + 0.06 * n1 + 0.04 * n2, 0.49 + 0.05 * n1 + 0.035 * n2, 0.32 + 0.04 * n1 + 0.025 * n2], -1)   # BGR sonra
    sea = np.stack([0.19 + 0.05 * n1, 0.19 + 0.05 * n1, 0.15 + 0.04 * n1], -1)
    dist_in = cv2.distanceTransform((mask > 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    dist_out = cv2.distanceTransform((mask <= 0.5).astype(np.uint8), cv2.DIST_L2, 5)
    shore_glow = np.exp(-dist_out / 22.0)[..., None]                 # denizde kıyıya yakın açık şerit
    inner_shade = (1.0 - 0.22 * np.exp(-dist_in / 14.0))[..., None]  # karada kıyı koyulaşması
    # tepe/yükselti hissi: düşük frekans gürültüden hafif gölge
    relief = cv2.GaussianBlur(n1, (0, 0), 24)
    gx = cv2.Sobel(relief, cv2.CV_32F, 1, 0, ksize=5); gy = cv2.Sobel(relief, cv2.CV_32F, 0, 1, ksize=5)
    shade = np.clip(1.0 + (gx - gy) * 0.25, 0.94, 1.06)[..., None]
    img_land = parch * inner_shade * shade
    img_sea = sea + shore_glow * np.array([0.10, 0.12, 0.10])
    m = cv2.GaussianBlur(mask, (0, 0), 0.8)[..., None]
    img = img_land * m + img_sea * (1 - m)
    img = np.clip(img, 0, 1)
    # RGB -> cairo BGRA
    rgb = (img * 255).astype(np.uint8)
    argb = np.dstack([rgb[..., 2], rgb[..., 1], rgb[..., 0], np.full((H, W), 255, np.uint8)]).copy()
    buf = bytearray(argb.tobytes())
    surf2 = cairo.ImageSurface.create_for_data(buf, cairo.FORMAT_ARGB32, W, H, W * 4)
    c = cairo.Context(surf2); c.set_antialias(cairo.ANTIALIAS_BEST)

    # 3) kıyı çizgisi (mürekkep) + dalga çizgileri
    for f in land["features"]:
        for r in rings(f["geometry"]):
            if bbox_hit(r, ex):
                path(c, r, ex, True)
    c.set_source_rgba(0.16, 0.11, 0.06, 0.9); c.set_line_width(2.2); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke()
    # 4) nehirler ve göller
    for f in rivers["features"]:
        for ln in lines(f["geometry"]):
            if bbox_hit(ln, ex):
                path(c, ln, ex, False)
                sr = f["properties"].get("scalerank", 5) or 5
                c.set_source_rgba(0.22, 0.30, 0.33, 0.85); c.set_line_width(max(1.0, 3.2 - 0.35 * sr)); c.stroke()
    for f in lakes["features"]:
        for r in rings(f["geometry"]):
            if bbox_hit(r, ex):
                path(c, r, ex, True)
    c.set_source_rgba(0.16, 0.11, 0.06, 0.8); c.set_line_width(1.4); c.stroke()
    # 5) enlem/boylam ağı (soluk)
    c.set_source_rgba(0.2, 0.14, 0.08, 0.16); c.set_line_width(1.0)
    lon0, lon1, lat0, lat1 = ex
    step = 5 if span > 25 else 2
    for lo in range(int(math.floor(lon0 / step) * step), int(lon1) + step, step):
        x, _ = proj(lo, 0, ex); c.move_to(x, 0); c.line_to(x, H)
    for la in range(int(math.floor(lat0 / step) * step), int(lat1) + step, step):
        _, y = proj(0, la, ex); c.move_to(0, y); c.line_to(W, y)
    c.stroke()
    # 6) bölge yazıları
    c.select_font_face("Cinzel", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    for name, lo, la, size in labels:
        x, y = proj(lo, la, ex)
        size = int(size * 1.35)
        c.set_font_size(size)
        # harf aralıklı yazı
        spacing = size * 0.18
        widths = [c.text_extents(ch)[4] for ch in name]
        total = sum(widths) + spacing * (len(name) - 1)
        cx = x - total / 2
        for ch, w_ in zip(name, widths):
            c.move_to(cx, y + size * 0.35)
            c.text_path(ch)
            cx += w_ + spacing
        c.set_source_rgba(0.75, 0.82, 0.8, 0.55); c.fill()
    # 7) pusula gülü (sağ alt)
    cx, cy, R = W - 150, H - 160, 80
    c.save(); c.translate(cx, cy)
    for k in range(8):
        a = k * math.pi / 4
        L = R if k % 2 == 0 else R * 0.55
        c.move_to(0, 0)
        c.line_to(math.cos(a - 0.12) * L * 0.25, math.sin(a - 0.12) * L * 0.25)
        c.line_to(math.cos(a) * L, math.sin(a) * L)
        c.line_to(math.cos(a + 0.12) * L * 0.25, math.sin(a + 0.12) * L * 0.25)
        c.close_path()
        c.set_source_rgba(0.28, 0.18, 0.09, 0.85 if k % 2 == 0 else 0.6); c.fill()
    c.arc(0, 0, R * 0.32, 0, 2 * math.pi); c.set_source_rgba(0.28, 0.18, 0.09, 0.8); c.set_line_width(2); c.stroke()
    c.set_font_size(30); c.move_to(-11, -R - 12); c.show_text("K")
    c.restore()
    surf2.flush()
    out = np.frombuffer(surf2.get_data(), np.uint8).reshape(H, W, 4)[..., :3].copy()
    # 8) kenar kararması (vinyet) + kâğıt lekeleri
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    v = ((xx - W / 2) / (W / 2)) ** 2 + ((yy - H / 2) / (H / 2)) ** 2
    vig = np.clip(1.0 - 0.38 * v ** 1.4, 0.45, 1.0)
    stains = 1.0 - 0.10 * np.clip(noise(31, 128) - 0.55, 0, 1) * 2
    out = np.clip(out.astype(np.float32) * (vig * stains)[..., None], 0, 255).astype(np.uint8)
    cv2.imwrite(f"{OUT}/{era}.jpg", out, [cv2.IMWRITE_JPEG_QUALITY, 88])
    BASES[era] = (out, ex)
    return {"lon0": ex[0], "lon1": ex[1], "lat0": ex[2], "lat1": ex[3]}


BASES = {}
from states import CH, C


def land_path(c, ex):
    for f in land["features"]:
        for r in rings(f["geometry"]):
            if bbox_hit(r, ex):
                path(c, r, ex, True)


def chapter_map(ch_id):
    era = ERA_OF[ch_id]
    base, ex = BASES[era]
    argb = np.dstack([base[..., 0], base[..., 1], base[..., 2], np.full(base.shape[:2], 255, np.uint8)]).copy()
    buf = bytearray(argb.tobytes())
    surf = cairo.ImageSurface.create_for_data(buf, cairo.FORMAT_ARGB32, W, H, W * 4)
    c = cairo.Context(surf); c.set_antialias(cairo.ANTIALIAS_BEST)
    c.save()
    land_path(c, ex); c.set_fill_rule(cairo.FILL_RULE_WINDING); c.clip()
    for name, key, poly, lab in CH[ch_id]:
        col = C[key]
        path(c, poly, ex, True)
        c.set_source_rgba(*col, 0.36); c.fill_preserve()
        c.set_source_rgba(col[0] * 0.55, col[1] * 0.55, col[2] * 0.55, 0.9); c.set_line_width(3.0)
        c.set_dash([10.0, 6.0]); c.stroke()
    c.restore()
    c.set_dash([])
    c.select_font_face("Cinzel", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
    for name, key, poly, lab in CH[ch_id]:
        if lab is None:
            continue
        x, y = proj(lab[0], lab[1], ex)
        size = 38 if len(name) < 14 else 31
        c.set_font_size(size)
        spacing = size * 0.12
        widths = [c.text_extents(ch)[4] for ch in name]
        total = sum(widths) + spacing * (len(name) - 1)
        cx = x - total / 2
        for chh, w_ in zip(name, widths):
            c.move_to(cx, y + size * 0.35); c.text_path(chh); cx += w_ + spacing
        col = C[key]
        c.set_source_rgba(0.96, 0.9, 0.74, 0.7); c.set_line_width(4.0); c.stroke_preserve()
        c.set_source_rgba(col[0] * 0.45, col[1] * 0.45, col[2] * 0.45, 0.95); c.fill()
    surf.flush()
    out = np.frombuffer(surf.get_data(), np.uint8).reshape(H, W, 4)[..., :3].copy()
    cv2.imwrite(f"{OUT}/ch_{ch_id}.jpg", out, [cv2.IMWRITE_JPEG_QUALITY, 86])


meta = {}
for era, (center, span, labels) in MAPS.items():
    meta[era] = render(era, center, span, labels)
    print(era, meta[era])
json.dump(meta, open(f"{OUT}/maps.json", "w"), indent=1)
for ch_id in ERA_OF:
    chapter_map(ch_id)
    print("ch", ch_id)
