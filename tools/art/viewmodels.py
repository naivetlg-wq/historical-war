"""Birinci şahıs silah + kol modelleri (Into the Dead tarzı yakın, detaylı görünüm).
Koordinatlar Godot düzeninde üretilir. Kılıç: kabza merkezi (0,0,0), namlu +Y.
Tüfek/tabanca: namlu -Z yönünde, sağ el kabzada. Çıktı: assets/models/viewmodels/<ad>.gltf"""
import sys, os, math
sys.path.insert(0, "/home/claude/hwart")
import numpy as np, bpy
import mh_body

TEX = "/home/claude/hwart/tex"
DST = "/home/claude/historical-war/assets/models/viewmodels"
os.makedirs(DST, exist_ok=True)

B = mh_body.straighten(mh_body.build(muscle=0.75, weight=0.5))
V, VT, FACES, PIV, W = B["v"], B["vt"], B["faces"], B["piv"], B["W"]
BODY = [f for f in FACES if f[2] == "body"]
BI = {n: i for i, n in enumerate(mh_body.OUR_BONES)}


def g2b(p):
    return (p[0], -p[2], p[1])


def vnormals(v, faces):
    n = np.zeros_like(v)
    for f in faces:
        p = v[f]
        n[f] += np.cross(p[1] - p[0], p[-1] - p[0])
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)


NRM = vnormals(V, [f[0] for f in BODY])
_mats = {}


def mat(name, double=False):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    def img(fn, nc=False):
        n = nt.nodes.new("ShaderNodeTexImage"); n.image = bpy.data.images.load(os.path.join(TEX, fn))
        if nc:
            n.image.colorspace_settings.name = "Non-Color"
        return n
    nt.links.new(img(name + "_albedo.png").outputs["Color"], bsdf.inputs["Base Color"])
    o = img(name + "_orm.png", True); sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(o.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"]); nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(img(name + "_normal.png", True).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    m.use_backface_culling = not double
    _mats[name] = m
    return m


class Mesh:
    def __init__(self):
        self.v, self.f, self.uv, self.m = [], [], [], []
        self.mats = []

    def mi(self, material):
        if material not in self.mats:
            self.mats.append(material)
        return self.mats.index(material)

    def add(self, verts, faces, uvs, material):
        base = len(self.v)
        self.v += [tuple(p) for p in verts]
        k = self.mi(material)
        for fi, f in enumerate(faces):
            self.f.append([base + i for i in f]); self.uv.append(uvs[fi]); self.m.append(k)

    def loft(self, rings, material, cap0=False, cap1=False, uscale=1.0, vscale=1.0, closed=True):
        """rings: [(N,3) noktalar] boyunca yüzey."""
        R = len(rings); S = len(rings[0])
        verts = [p for r in rings for p in r]
        faces, uvs = [], []
        segs = S if closed else S - 1
        for i in range(R - 1):
            for j in range(segs):
                a = i * S + j; b = i * S + (j + 1) % S
                faces.append([a, b, b + S, a + S])
                uvs.append([(j / S * uscale, i / (R - 1) * vscale), ((j + 1) / S * uscale, i / (R - 1) * vscale),
                            ((j + 1) / S * uscale, (i + 1) / (R - 1) * vscale), (j / S * uscale, (i + 1) / (R - 1) * vscale)])
        if cap0:
            faces.append(list(range(S))[::-1]); uvs.append([(0.5 + 0.4 * math.cos(t / S * 6.283), 0.5 + 0.4 * math.sin(t / S * 6.283)) for t in range(S)][::-1])
        if cap1:
            faces.append([(R - 1) * S + j for j in range(S)]); uvs.append([(0.5 + 0.4 * math.cos(t / S * 6.283), 0.5 + 0.4 * math.sin(t / S * 6.283)) for t in range(S)])
        self.add(verts, faces, uvs, material)

    def tube(self, path, radii, material, sides=12, scale=(1, 1), cap=True, uscale=1, vscale=1, up=np.array([0, 0, 1.0])):
        path = [np.array(p, float) for p in path]
        rings = []
        for i, p in enumerate(path):
            t = path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]; t /= np.linalg.norm(t)
            a = np.cross(t, up)
            if np.linalg.norm(a) < 1e-4:
                a = np.cross(t, [1, 0, 0])
            a /= np.linalg.norm(a); b = np.cross(t, a)
            r = radii[i] if hasattr(radii, "__len__") else radii
            rings.append([p + (a * math.cos(k / sides * 6.283) * scale[0] + b * math.sin(k / sides * 6.283) * scale[1]) * r for k in range(sides)])
        self.loft(rings, material, cap, cap, uscale, vscale)

    def box(self, c, size, material, rot=np.eye(3)):
        c = np.array(c); s = np.array(size) / 2
        corners = [c + rot @ (s * np.array([x, y, z])) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        F = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
        self.add(corners, F, [[(0, 0), (1, 0), (1, 1), (0, 1)]] * 6, material)

    def sphere(self, c, r, material, sc=(1, 1, 1), n=10):
        rings = []
        for i in range(1, n):
            ph = i / n * math.pi
            rings.append([np.array(c) + np.array([math.sin(ph) * math.cos(t / n / 2 * 6.283) * sc[0], math.cos(ph) * sc[1], math.sin(ph) * math.sin(t / n / 2 * 6.283) * sc[2]]) * r for t in range(n * 2)])
        self.loft(rings, material, True, True)

    def build(self, name, transform=None):
        verts = [tuple(transform(np.array(p))) if transform else p for p in self.v]
        me = bpy.data.meshes.new(name)
        me.from_pydata([g2b(p) for p in verts], [], self.f)
        uvl = me.uv_layers.new(name="UV")
        k = 0
        for poly in me.polygons:
            for j, li in enumerate(poly.loop_indices):
                uvl.data[li].uv = self.uv[poly.index][j]
            poly.use_smooth = True
            poly.material_index = self.m[poly.index]
        for m in self.mats:
            me.materials.append(m)
        me.update()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        mod = ob.modifiers.new("ws", "WEIGHTED_NORMAL") if hasattr(bpy.types, "WeightedNormalModifier") else None
        return ob


def rot_from(a1, a2, b1, b2):
    """a1->b1, a2(⊥ yapılır)->b2 eşleyen dönüş."""
    def basis(x, y):
        x = x / np.linalg.norm(x); y = y - x * np.dot(x, y); y /= np.linalg.norm(y)
        return np.stack([x, y, np.cross(x, y)], 1)
    return basis(b1, b2) @ basis(a1, a2).T


# ------------------------------------------------------------------ KOL (yumruk + kaftan yeni)
def arm(side, grip, index_dir, forearm_dir, sleeve="kaftan_body", cuff="kaftan"):
    """side 'r'/'l'. grip: yumruk deliğinin dünyadaki yeri; index_dir: işaret parmağı yönü; forearm_dir: bilekten dirseğe."""
    fb = BI["forearm_" + side]; ab = BI["arm_" + side]
    wrist = PIV["wrist_" + side]; elbow = PIV["forearm_" + side]
    sel = [f for f in BODY if (W[f[0], fb].mean() > 0.4 or (W[f[0], ab].mean() > 0.4 and V[f[0], 1].mean() < elbow[1] + 0.12))
           and abs(V[f[0], 0].mean()) > 0.11]
    idx = sorted({i for f in sel for i in f[0]})
    hand = [i for i in idx if V[i, 1] < wrist[1] and W[i, fb] > 0.5]
    c = V[hand].mean(0)
    sx = 1 if side == "r" else -1
    c = c + np.array([0.006 * sx, 0, 0.01])
    R = rot_from(np.array([0, 0, -1.0]), np.array([0, 1.0, 0]), np.array(index_dir, float), np.array(forearm_dir, float))
    T = lambda p: R @ (p - c) + np.array(grip)
    m = Mesh()
    remap = {o: n for n, o in enumerate(idx)}
    faces = [[remap[i] for i in f[0]] for f in sel]
    uvs = [[tuple(VT[t]) for t in f[1]] for f in sel]
    m.add([V[i] for i in idx], faces, uvs, mat("skin"))
    # yen (kaftan kolu): bilekten yukarı kabuk
    sf = [f for f in sel if V[f[0], 1].min() > wrist[1] + 0.012]
    sidx = sorted({i for f in sf for i in f[0]})
    sre = {o: n for n, o in enumerate(sidx)}
    sv = [V[i] + NRM[i] * (0.014 + 0.012 * np.clip((V[i, 1] - wrist[1]) / 0.2, 0, 1)) for i in sidx]
    suv = [[((math.atan2(V[i, 0] - elbow[0], V[i, 2] - elbow[2]) / 6.283 + 0.5) * 2, V[i, 1] * 3) for i in f[0]] for f in sf]
    m.add(sv, [[sre[i] for i in f[0]] for f in sf], suv, mat(sleeve))
    # altın işlemeli kol ağzı
    ring = [i for i in sidx if V[i, 1] < wrist[1] + 0.045]
    cf = [f for f in sf if all(V[i, 1] < wrist[1] + 0.05 for i in f[0])]
    cidx = sorted({i for f in cf for i in f[0]}); cre = {o: n for n, o in enumerate(cidx)}
    cv = [V[i] + NRM[i] * 0.03 for i in cidx]
    cuv = [[((math.atan2(V[i, 0] - elbow[0], V[i, 2] - elbow[2]) / 6.283 + 0.5) * 3, 0.9 + (V[i, 1] - wrist[1]) * 1.4) for i in f[0]] for f in cf]
    m.add(cv, [[cre[i] for i in f[0]] for f in cf], cuv, mat(cuff))
    return m, T


# ------------------------------------------------------------------ KILIÇ / YATAĞAN
def sword(pala=False):
    m = Mesh()
    L = 0.80 if not pala else 0.72
    curve = 0.32 if not pala else 0.42
    n = 44
    rings = []
    pts = []
    for i in range(n + 1):
        t = i / n
        ang = curve * t ** 1.6
        y = 0.075 + L * t
        x = math.sin(ang) * L * 0.18 * t
        pts.append(np.array([x, y, 0.0]))
    for i, p in enumerate(pts):
        t = i / n
        w = 0.034 - 0.012 * t
        if not pala and t > 0.7:                       # kılıç: uçta yelman (genişleyen sırt)
            w += 0.012 * math.sin((t - 0.7) / 0.3 * math.pi) ** 0.8
        if pala:
            w = 0.04 + 0.02 * math.sin(t * math.pi) ** 2
        if t > 0.9:
            w *= max(0.02, (1 - t) / 0.1)
        th = 0.0065 * (1 - 0.6 * t)
        tang = pts[min(i + 1, n)] - pts[max(i - 1, 0)]; tang /= np.linalg.norm(tang)
        side = np.array([tang[1], -tang[0], 0.0])                     # ağıza doğru
        spine = p - side * w * 0.15
        edge = p + side * w * 0.85
        ring = [spine + np.array([0, 0, th]), p + side * w * 0.35 + np.array([0, 0, th * 0.55]), edge,
                p + side * w * 0.35 - np.array([0, 0, th * 0.55]), spine - np.array([0, 0, th])]
        rings.append(ring)
    m.loft(rings, mat("blade"), uscale=1.0, vscale=3.0)
    # balçak (kabza siperi), bilezik
    m.box([0.0, 0.068, 0], [0.11, 0.014, 0.022], mat("brass"))
    for sx in (-1, 1):
        m.sphere([0.055 * sx, 0.068, 0], 0.012, mat("brass"))
    m.tube([[0, 0.058, 0], [0, 0.08, 0]], 0.019, mat("brass"), sides=10, scale=(1.0, 0.7))
    # kabza: kemik, aşağıda tabanca kabzası gibi kıvrık
    path = [[0, 0.055, 0], [0, 0.02, 0], [0, -0.02, 0], [0.004, -0.06, 0], [0.018, -0.085, 0]]
    m.tube(path, [0.016, 0.017, 0.0175, 0.017, 0.02], mat("bone"), sides=12, scale=(1.0, 0.72), vscale=2)
    for y in (0.035, -0.005, -0.045):
        for sz in (-1, 1):
            m.sphere([0, y, 0.0125 * sz], 0.0035, mat("brass"), n=6)
    m.sphere([0.02, -0.09, 0], 0.022, mat("brass"), sc=(1.1, 0.7, 0.8))
    tip = pts[-1]
    return m, tip


# ------------------------------------------------------------------ DÜZ KILIÇLAR (Galya, şövalye)
def straight_sword(kind="knight"):
    m = Mesh()
    L = 0.80 if kind == "knight" else 0.72
    n = 30
    rings = []
    for i in range(n + 1):
        t = i / n
        y = 0.075 + L * t
        if kind == "gaul":      # yaprak biçimli Kelt kılıcı: ortada hafif genişler, sivri uç
            w = 0.026 + 0.008 * math.sin(t * math.pi * 0.9)
        else:                   # şövalye kılıcı: düzgün incelen
            w = 0.03 - 0.014 * t
        if t > 0.86:
            w *= max(0.03, (1 - t) / 0.14)
        th = 0.0055 * (1 - 0.5 * t)
        fuller = 0.0025 if (kind == "knight" and t < 0.7) else 0.0
        ring = [np.array([-w, y, 0.0]), np.array([-w * 0.3, y, th]), np.array([0, y, th - fuller]), np.array([w * 0.3, y, th]),
                np.array([w, y, 0.0]), np.array([w * 0.3, y, -th]), np.array([0, y, -th + fuller]), np.array([-w * 0.3, y, -th])]
        rings.append(ring[::-1])
    m.loft(rings, mat("blade"), True, False, uscale=1.0, vscale=3.0)
    if kind == "knight":
        # uzun haç balçak, deri sarılı kabza, disk topuz
        m.tube([[-0.11, 0.07, 0], [-0.04, 0.066, 0], [0.04, 0.066, 0], [0.11, 0.07, 0]], 0.0085, mat("steel"), sides=8)
        for sx in (-1, 1):
            m.sphere([0.112 * sx, 0.071, 0], 0.012, mat("steel"))
        m.tube([[0, 0.058, 0], [0, -0.075, 0]], [0.0145, 0.016, 0.0145], mat("leather_dark"), sides=10, vscale=2)
        m.tube([[0, -0.08, -0.012], [0, -0.08, 0.012]], 0.028, mat("steel"), sides=16)
    else:
        # tunç kısa balçak, kemik/ağaç kabza, yuvarlak tunç topuz (Kelt antropoid kabza esinli)
        m.box([0.0, 0.066, 0], [0.042, 0.014, 0.022], mat("brass"))
        m.tube([[0, 0.058, 0], [0, -0.07, 0]], [0.015, 0.0165, 0.015], mat("walnut"), sides=10, vscale=2)
        for sx in (-1, 1):
            m.sphere([0.026 * sx, -0.084, 0], 0.014, mat("brass"))
        m.sphere([0, -0.08, 0], 0.016, mat("brass"))
    return m, np.array([0, 0.075 + L, 0])


def bayonet(m, z1):
    """Charleville süngüsü: namluya geçen yuva, dirsek, üç köşe uzun ağız."""
    m.tube([[0, 0.035, z1 + 0.07], [0, 0.035, z1 - 0.005]], 0.0185, mat("steel"), sides=12)
    m.tube([[0, 0.035, z1 + 0.0], [0, 0.012, z1 - 0.02]], 0.006, mat("steel"), sides=6)
    rings = []
    for k in range(10):
        t = k / 9
        z = z1 - 0.02 - 0.38 * t
        w = 0.012 * (1 - t) + 0.0008
        c = np.array([0, 0.012, z])
        rings.append([c + np.array([0, w * 1.1, 0]), c + np.array([-w, -w * 0.6, 0]), c + np.array([w, -w * 0.6, 0])])
    m.loft(rings, mat("steel"), True, False, vscale=3)


# ------------------------------------------------------------------ TÜFEK
def musket(variant=0):
    m = Mesh()
    blen = {0: 0.98, 1: 0.95, 2: 1.05}[variant]
    z0, z1 = -0.08, -0.08 - blen                            # namlu arkası, ağzı
    oct8 = 8
    rings = []
    for k in range(12):
        t = k / 11
        z = z0 + (z1 - z0) * t
        r = 0.0165 - 0.004 * t
        rings.append([np.array([math.cos(j / oct8 * 6.283 + 0.39) * r, 0.035 + math.sin(j / oct8 * 6.283 + 0.39) * r, z]) for j in range(oct8)])
    m.loft(rings, mat("barrel"), vscale=4)
    m.tube([[0, 0.035, z1 + 0.004], [0, 0.035, z1 - 0.012]], 0.016, mat("brass" if variant != 2 else "barrel"), sides=12)
    for zz in (-0.35, -0.6, -0.85):
        if zz > z1 + 0.05:
            m.tube([[0, 0.03, zz + 0.012], [0, 0.03, zz - 0.012]], 0.024, mat("brass"), sides=14, scale=(1.0, 1.25))
    m.box([0, 0.054, z1 + 0.03], [0.004, 0.008, 0.012], mat("brass"))          # arpacık
    m.box([0, 0.054, z0 - 0.05], [0.014, 0.008, 0.006], mat("barrel"))          # gez
    # dipçik ve kundak: kesitler boyunca loft (ceviz)
    secs = []
    prof = [  # z, y_merkez, yarıgenişlik, yarıyükseklik
        (z1 + 0.12, 0.012, 0.017, 0.014), (-0.5, 0.012, 0.019, 0.016), (-0.2, 0.01, 0.021, 0.02),
        (-0.06, 0.006, 0.022, 0.026), (0.02, -0.01, 0.018, 0.024), (0.08, -0.025, 0.017, 0.022),
        (0.16, -0.04, 0.02, 0.04), (0.28, -0.06, 0.022, 0.06), (0.36, -0.07, 0.023, 0.068)]
    for (z, yc, hw, hh) in prof:
        secs.append([np.array([math.cos(j / 14 * 6.283) * hw, yc + math.sin(j / 14 * 6.283) * hh, z]) for j in range(14)])
    m.loft(secs, mat("walnut"), True, True, uscale=1, vscale=3)
    m.box([0, -0.07, 0.365], [0.05, 0.14, 0.012], mat("brass"))                # dipçik plakası
    # kilit plakası, horoz / fitil kolu, tetik
    m.box([0.024, 0.02, -0.02], [0.004, 0.026, 0.11], mat("barrel"))
    if variant == 0:      # fitilli: S biçimli fitil maşası
        m.tube([[0.03, 0.01, 0.03], [0.034, 0.04, 0.01], [0.034, 0.06, -0.03], [0.03, 0.055, -0.055]], 0.0035, mat("brass"), sides=6)
    else:                 # çakmaklı: horoz + çakmak taşı
        m.box([0.03, 0.045, 0.0], [0.008, 0.03, 0.014], mat("barrel"))
        m.box([0.03, 0.05, -0.03], [0.006, 0.03, 0.012], mat("barrel"))
    m.tube([[0, -0.01, 0.0], [0, -0.035, 0.006], [0, -0.045, 0.02]], 0.003, mat("brass"), sides=6)   # tetik
    m.tube([[0, -0.012, -0.03], [0, -0.05, -0.0], [0, -0.04, 0.05], [0, -0.012, 0.06]], 0.0025, mat("brass"), sides=6)  # tetik korkuluğu
    # harbi (sumba)
    m.tube([[0, 0.004, z1 + 0.03], [0, 0.004, -0.12]], 0.0045, mat("barrel"), sides=6)
    # gümüş/pirinç kakmalar
    for zz in (0.12, 0.22):
        m.box([0.0235, -0.04, zz], [0.003, 0.02, 0.05], mat("brass"))
    tip = np.array([0, 0.035, z1 - 0.015])
    return m, tip


def pistol():
    m, tip = Mesh(), None
    z1 = -0.36
    rings = [[np.array([math.cos(j / 8 * 6.283 + 0.39) * r, 0.03 + math.sin(j / 8 * 6.283 + 0.39) * r, z]) for j in range(8)]
             for z, r in ((-0.05, 0.014), (z1, 0.011))]
    m.loft(rings, mat("barrel"), vscale=2)
    m.tube([[0, 0.03, z1], [0, 0.03, z1 - 0.012]], 0.014, mat("brass"), sides=12)
    secs = []
    for (z, yc, hw, hh) in ((z1 + 0.06, 0.012, 0.014, 0.013), (-0.1, 0.008, 0.017, 0.018), (-0.02, 0.0, 0.018, 0.022),
                            (0.03, -0.03, 0.017, 0.022), (0.07, -0.07, 0.019, 0.026), (0.09, -0.1, 0.022, 0.03)):
        secs.append([np.array([math.cos(j / 14 * 6.283) * hw, yc + math.sin(j / 14 * 6.283) * hh, z]) for j in range(14)])
    m.loft(secs, mat("walnut"), True, False, vscale=2)
    m.sphere([0, -0.11, 0.095], 0.03, mat("brass"), sc=(0.8, 0.9, 1.0))                  # topuz
    m.box([0.02, 0.02, -0.02], [0.004, 0.02, 0.07], mat("barrel"))
    m.box([0.026, 0.045, 0.0], [0.007, 0.026, 0.012], mat("barrel"))
    m.tube([[0, -0.008, -0.01], [0, -0.03, -0.004], [0, -0.04, 0.008]], 0.003, mat("brass"), sides=6)
    return m, np.array([0, 0.03, z1 - 0.012])


def plain(name, color, rough=0.6):
    if name in _mats:
        return _mats[name]
    m_ = bpy.data.materials.new(name); m_.use_nodes = True
    b = m_.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    _mats[name] = m_
    return m_


def crossbow():
    """Ortaçağ arbaleti: ceviz kundak, çelik yay (prod), üzengi, gergin kiriş, ok yuvasında cıvata, uzun tetik kolu."""
    m = Mesh()
    zf = -0.56                                   # yayın bağlandığı ön uç
    # kundak (tiller): kesitler boyunca loft
    secs = []
    for (z, yc, hw, hh) in ((zf - 0.03, 0.03, 0.022, 0.024), (-0.4, 0.028, 0.022, 0.026), (-0.2, 0.025, 0.023, 0.028),
                            (-0.05, 0.02, 0.024, 0.03), (0.06, 0.0, 0.022, 0.03), (0.16, -0.02, 0.021, 0.032),
                            (0.26, -0.035, 0.022, 0.036), (0.33, -0.04, 0.023, 0.038)):
        secs.append([np.array([math.cos(j / 16 * 6.283) * hw, yc + math.sin(j / 16 * 6.283) * hh, z]) for j in range(16)])
    m.loft(secs, mat("walnut"), True, True, uscale=1, vscale=4)
    # cıvata oluğu: kundağın üstünde kemik kaplama şerit
    m.box([0, 0.056, -0.3], [0.012, 0.004, 0.5], mat("bone"))
    # çelik yay: hafif öne kavisli, uçlara doğru incelen yassı kesit
    rings = []
    for k in range(25):
        t = k / 24 * 2 - 1                       # -1..1
        x = t * 0.34
        z = zf + 0.02 - 0.07 * (1 - t * t) + 0.015 * t ** 4
        w_ = 0.022 - 0.01 * abs(t); h_ = 0.012 - 0.004 * abs(t)
        rings.append([np.array([x, 0.035 + math.sin(j / 8 * 6.283) * h_, z + math.cos(j / 8 * 6.283) * w_ * 0.45]) for j in range(8)])
    rings_t = [[r[j] for j in range(8)] for r in rings]
    # loft ekseni x boyunca: halkaları sırayla bağla
    m.loft(rings_t, mat("steel"), True, True, uscale=1, vscale=6)
    tips = [np.array([-0.34, 0.035, zf + 0.035]), np.array([0.34, 0.035, zf + 0.035])]
    for tp in tips:
        m.sphere(tp, 0.009, mat("steel"), n=8)
    # yay bağı (ip sarmal) ve demir kenet
    for dz in (-0.012, 0.0, 0.012):
        m.tube([[-0.03, 0.035, zf + dz - 0.04], [0.03, 0.035, zf + dz - 0.04]], 0.026, mat("leather_dark"), sides=10, scale=(1, 0.8))
    # üzengi: önde demir halka
    sp = [[-0.045, 0.02, zf - 0.06], [-0.05, 0.0, zf - 0.13], [0.0, -0.01, zf - 0.17], [0.05, 0.0, zf - 0.13], [0.045, 0.02, zf - 0.06]]
    m.tube(sp, 0.006, mat("barrel"), sides=8)
    # gergin kiriş: yay uçlarından mandala (nut)
    nut = np.array([0, 0.058, -0.06])
    for tp in tips:
        m.tube([tp, nut + np.array([0.012 * np.sign(tp[0]), 0, 0])], 0.0022, plain("string", (0.72, 0.66, 0.52), 0.8), sides=5)
    m.tube([[0, 0.058, -0.075], [0, 0.058, -0.045]], 0.016, mat("bone"), sides=14, scale=(1, 1), up=np.array([1.0, 0, 0]))   # mandal
    # cıvata (kare uçlu ağır ok) ve tüyler
    m.tube([[0, 0.068, -0.07], [0, 0.068, -0.52]], 0.0055, mat("walnut"), sides=6)
    m.tube([[0, 0.068, -0.52], [0, 0.068, -0.575]], 0.009, mat("barrel"), sides=4)
    for a in (0.0, 2.1, 4.2):
        m.box([math.sin(a) * 0.008, 0.068 + math.cos(a) * 0.008, -0.1], [0.002 + abs(math.sin(a)) * 0.006, 0.002 + abs(math.cos(a)) * 0.006, 0.05],
              plain("fletch", (0.75, 0.7, 0.62), 0.9))
    # uzun tetik kolu (tickler) kundağın altında
    m.tube([[0, -0.005, -0.08], [0, -0.03, -0.02], [0, -0.045, 0.1], [0, -0.05, 0.22]], 0.005, mat("barrel"), sides=6)
    # demir perçinler ve yan plakalar
    for zz in (-0.42, -0.25, -0.1):
        for sx in (-1, 1):
            m.sphere([sx * 0.024, 0.03, zz], 0.004, mat("brass"), n=6)
    m.box([0.0235, 0.035, -0.06], [0.003, 0.03, 0.08], mat("barrel"))
    m.box([-0.0235, 0.035, -0.06], [0.003, 0.03, 0.08], mat("barrel"))
    tip = np.array([0, 0.068, -0.58])
    return m, tip


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()


def export(name, parts, tip):
    objs = []
    for (mesh, T) in parts:
        mesh_r = mesh() if callable(mesh) else mesh
        objs.append(mesh_r.build(name + "_" + str(len(objs)), T))
    e = bpy.data.objects.new("Muzzle", None); e.location = g2b(tip)
    bpy.context.scene.collection.objects.link(e)
    for img in bpy.data.images:
        tgt = 1024 if any(k in img.name for k in ("blade", "walnut", "skin_albedo")) else 512
        if img.size[0] > tgt:
            img.scale(tgt, tgt)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(DST, name + ".gltf"), export_format="GLTF_SEPARATE",
                              export_texture_dir="../soldiers/tex", use_selection=True, export_image_format="JPEG",
                              export_jpeg_quality=90, export_extras=True)
    tris = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print("VM", name, "tris", tris, "tip", np.round(tip, 3).tolist())


if __name__ == "__main__":
    which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["sword", "pala", "musket0", "musket1", "musket2", "pistol"]
    for w in which:
        reset()
        if w in ("sword", "pala"):
            s, tip = sword(w == "pala")
            # sağ kol: kabza yumrukta, kol aşağı-geri-sağa uzanır
            am, aT = arm("r", [0.0, -0.005, 0.0], [0, 1, 0], [0.33, -0.18, 0.92])
            export(w, [(s, None), (am, aT)], tip)
        elif w in ("gaul_sword", "knight_sword"):
            s, tip = straight_sword("gaul" if w == "gaul_sword" else "knight")
            am, aT = arm("r", [0.0, -0.005, 0.0], [0, 1, 0], [0.33, -0.18, 0.92])
            export(w, [(s, None), (am, aT)], tip)
        elif w == "musket_fr":
            s, tip = musket(1)
            bayonet(s, -0.08 - 0.95)
            rm, rT = arm("r", [0.0, -0.03, 0.06], [0, -0.25, -1], [0.45, -0.55, 0.72])
            lm, lT = arm("l", [0.0, -0.005, -0.42], [0, 0.1, -1], [-0.55, -0.75, 0.35])
            export(w, [(s, None), (rm, rT), (lm, lT)], tip)
        elif w.startswith("musket"):
            s, tip = musket(int(w[-1]))
            rm, rT = arm("r", [0.0, -0.03, 0.06], [0, -0.25, -1], [0.45, -0.55, 0.72])
            lm, lT = arm("l", [0.0, -0.005, -0.42], [0, 0.1, -1], [-0.55, -0.75, 0.35])
            export(w, [(s, None), (rm, rT), (lm, lT)], tip)
        elif w == "crossbow":
            s, tip = crossbow()
            rm, rT = arm("r", [0.0, -0.045, 0.12], [0, -0.3, -1], [0.45, -0.55, 0.72])
            lm, lT = arm("l", [0.0, 0.0, -0.36], [0, 0.1, -1], [-0.55, -0.75, 0.35])
            export(w, [(s, None), (rm, rT), (lm, lT)], tip)
        elif w == "pistol":
            s, tip = pistol()
            rm, rT = arm("r", [0.0, -0.06, 0.05], [0, 0.35, -1], [0.35, -0.6, 0.72])
            export(w, [(s, None), (rm, rT)], tip)
