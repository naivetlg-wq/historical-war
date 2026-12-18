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
    "turk_ancient": ((88.0, 40.5), 68.0, [("ORTA ASYA", 72, 45.5, 44), ("ÇİN", 108, 33.5, 52), ("İRAN", 59, 31.0, 36),
                                           ("MOĞOLİSTAN", 102, 47.5, 34), ("TÜRKİSTAN", 66, 41.0, 26), ("TİBET", 88, 32.0, 30),
                                           ("ÖTÜKEN", 100, 49.6, 20)]),
    "turk_medieval": ((45.5, 38.5), 44.0, [("ANADOLU", 33.5, 39.4, 40), ("BİZANS", 27.5, 41.8, 24), ("HORASAN", 59.5, 36.0, 32),
                                            ("İRAN", 52, 33.0, 40), ("KAFKASYA", 44.5, 42.4, 24), ("SURİYE", 38, 34.8, 24),
                                            ("HAZAR DENİZİ", 51, 41.5, 20)]),
    "ottoman": ((31.0, 42.0), 40.0, [("MACARİSTAN", 19.5, 47.2, 30), ("BALKANLAR", 23.0, 42.6, 28), ("ANADOLU", 33.5, 39.2, 40),
                                      ("İRAN", 47.5, 35.0, 32), ("KARADENİZ", 34.5, 43.4, 26), ("AKDENİZ", 26.5, 34.6, 26),
                                      ("İSTANBUL", 29.0, 41.25, 18)]),
    "fr_ancient": ((3.0, 46.6), 19.0, [("GALYA", 2.0, 47.0, 54), ("ROMA (İTALYA)", 10.5, 44.3, 24), ("GERMANYA", 9.5, 50.5, 28),
                                        ("HİSPANYA", -3.5, 42.0, 24), ("BRİTANYA", -2.0, 51.6, 22)]),
    "fr_medieval": ((3.0, 47.0), 19.0, [("FRANSA KRALLIĞI", 2.4, 46.4, 40), ("KUTSAL ROMA", 9.5, 50.0, 26), ("İNGİLTERE", -1.5, 52.0, 24),
                                         ("ENDÜLÜS", -4.5, 40.9, 22), ("PARİS", 2.35, 48.65, 18)]),
    "fr_modern": ((7.0, 48.5), 27.0, [("FRANSA", 2.4, 46.6, 44), ("AVUSTURYA", 14.8, 47.6, 28), ("İSPANYOL HOLLANDASI", 4.3, 51.3, 18),
                                       ("PRUSYA", 13.5, 52.6, 24), ("İSVİÇRE", 8.2, 46.85, 16), ("PARİS", 2.35, 48.65, 18)]),
}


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
        c.set_source_rgba(0.95, 0.88, 0.7, 0.45); c.set_line_width(4.0); c.stroke_preserve()
        c.set_source_rgba(0.22, 0.13, 0.06, 0.88); c.fill()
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
    return {"lon0": ex[0], "lon1": ex[1], "lat0": ex[2], "lat1": ex[3]}


meta = {}
for era, (center, span, labels) in MAPS.items():
    meta[era] = render(era, center, span, labels)
    print(era, meta[era])
json.dump(meta, open(f"{OUT}/maps.json", "w"), indent=1)
