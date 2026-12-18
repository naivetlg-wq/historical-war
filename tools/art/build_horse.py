"""Gerçekçi at: anatomik SDF (yuvarlak koni + elipsoid, yumuşak birleşim) -> marching cubes ->
Blender'da sadeleştir, iskelet + ağırlık, eyer/örtü/yular -> glTF (Godot).
Koordinatlar Godot düzeninde: x sağ, y yukarı, -z ileri (atın burnu -z)."""
import sys, os, math
sys.path.insert(0, "/home/claude/hwart")
import numpy as np
from skimage import measure
import bpy
from mathutils import Vector

OUTDIR = "/home/claude/historical-war/assets/models/horse"
os.makedirs(OUTDIR, exist_ok=True)

# ------------------------------------------------------------------ SDF ilkelleri
def sd_cone(P, a, b, r0, r1):
    a = np.array(a, np.float32); b = np.array(b, np.float32)
    ba = b - a
    pa = P - a
    t = np.clip((pa @ ba) / float(ba @ ba), 0.0, 1.0)
    d = np.linalg.norm(pa - t[:, None] * ba, axis=1)
    return d - (r0 + (r1 - r0) * t)


def sd_ell(P, c, r):
    q = (P - np.array(c, np.float32)) / np.array(r, np.float32)
    k0 = np.linalg.norm(q, axis=1)
    k1 = np.linalg.norm(q / np.array(r, np.float32), axis=1)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


# (tür, parametreler, grup, yumuşaklık)  grup: coat | hair | hoof
PRIMS = []
def E(c, r, g="coat", k=0.07): PRIMS.append(("e", (c, r), g, k))
def C(a, b, r0, r1, g="coat", k=0.06): PRIMS.append(("c", (a, b, r0, r1), g, k))

# Gövde
E((0, 1.22, 0.0), (0.29, 0.33, 0.6), k=0.1)               # karın/fıçı
E((0, 1.21, -0.46), (0.25, 0.35, 0.32), k=0.12)            # göğüs
E((0, 1.05, -0.62), (0.2, 0.22, 0.14), k=0.1)              # göğüs önü
E((0, 1.29, 0.52), (0.28, 0.32, 0.36), k=0.12)             # sağrı
for sx in (1, -1):
    E((0.12 * sx, 1.3, 0.64), (0.14, 0.23, 0.22), k=0.1)    # kalça kasları
    E((0.14 * sx, 1.28, -0.42), (0.13, 0.24, 0.2), k=0.1)   # kürek/omuz
E((0, 1.46, -0.42), (0.1, 0.11, 0.26), k=0.1)              # cidago (omuz başı)
E((0, 1.0, 0.0), (0.22, 0.14, 0.4), k=0.12)                # karın altı
# Boyun (alt hat + üst kret): öne doğru eğimli, kalın kökten ince enseye
for i in range(6):
    t = i / 5.0
    c = np.array([0, 1.36, -0.6]) * (1 - t) + np.array([0, 1.84, -0.96]) * t
    E((c[0], c[1], c[2]), (0.17 - 0.08 * t, 0.3 - 0.15 * t, 0.2 - 0.08 * t), k=0.12)
# Baş: ense-alın, geniş çene, uzun burun kemiği, iri burun ucu (45° aşağı bakar)
E((0, 1.88, -0.99), (0.1, 0.11, 0.12), k=0.08)              # alın / ense
E((0, 1.76, -1.05), (0.1, 0.17, 0.15), k=0.09)            # çene kemiği (ganaş)
C((0, 1.87, -1.05), (0, 1.52, -1.36), 0.095, 0.08, k=0.07)  # burun kemiği
E((0, 1.5, -1.37), (0.085, 0.085, 0.09), k=0.06)           # burun ucu / dudak
for sx in (1, -1):
    C((0.05 * sx, 1.97, -0.95), (0.07 * sx, 2.12, -0.93), 0.032, 0.007, k=0.02)   # kulak
    E((0.088 * sx, 1.86, -1.08), (0.03, 0.026, 0.032), k=0.02)                    # göz çıkıntısı
    E((0.045 * sx, 1.52, -1.4), (0.022, 0.022, 0.02), k=0.02)                     # burun deliği kenarı
# Bacaklar
for sx in (1, -1):
    x = 0.165 * sx
    # ön: omuz-kol, ön kol, diz, incik, bukağılık, bilek, toynak
    C((x * 0.9, 1.32, -0.5), (x, 0.98, -0.53), 0.13, 0.1, k=0.1)
    C((x, 0.98, -0.53), (x, 0.56, -0.57), 0.095, 0.055, k=0.06)
    E((x, 0.55, -0.57), (0.055, 0.06, 0.055), k=0.03)
    C((x, 0.54, -0.57), (x, 0.2, -0.58), 0.045, 0.04, k=0.03)
    E((x, 0.19, -0.58), (0.05, 0.05, 0.055), k=0.03)
    C((x, 0.18, -0.58), (x, 0.08, -0.62), 0.04, 0.045, k=0.03)
    C((x, 0.085, -0.625), (x, 0.0, -0.635), 0.05, 0.065, g="hoof", k=0.015)
    # arka: but, gambot (kas), topuk (sıçrama eklemi), incik, bukağılık, toynak
    C((x * 0.95, 1.25, 0.5), (x, 0.98, 0.55), 0.16, 0.14, k=0.1)
    C((x, 0.98, 0.55), (x, 0.56, 0.7), 0.13, 0.06, k=0.06)
    E((x, 0.55, 0.71), (0.05, 0.07, 0.07), k=0.03)
    C((x, 0.53, 0.69), (x, 0.2, 0.65), 0.045, 0.04, k=0.03)
    E((x, 0.19, 0.65), (0.05, 0.05, 0.055), k=0.03)
    C((x, 0.18, 0.65), (x, 0.08, 0.61), 0.04, 0.045, k=0.03)
    C((x, 0.085, 0.605), (x, 0.0, 0.595), 0.05, 0.065, g="hoof", k=0.015)
# Yele: kretten sağa doğru dökülen tutamlar + perçem
for i in range(9):
    t = i / 8.0
    p = np.array([0, 1.97, -0.93]) * (1 - t) + np.array([0, 1.55, -0.5]) * t
    E((0.045, p[1] + 0.02, p[2] + 0.02), (0.04, 0.11, 0.07), g="hair", k=0.03)
E((0, 1.95, -1.02), (0.04, 0.07, 0.05), g="hair", k=0.02)
# Kuyruk
C((0, 1.42, 0.86), (0, 1.2, 1.02), 0.065, 0.075, g="hair", k=0.04)
C((0, 1.2, 1.02), (0, 0.72, 1.06), 0.075, 0.05, g="hair", k=0.04)
C((0, 0.72, 1.06), (0, 0.55, 1.03), 0.05, 0.025, g="hair", k=0.03)


def eval_sdf(P, groups=False):
    d = None
    per = []
    for kind, par, g, k in PRIMS:
        di = sd_ell(P, *par) if kind == "e" else sd_cone(P, *par)
        if groups:
            per.append(di)
        d = di if d is None else smin(d, di, k)
    return (d, np.array(per)) if groups else d


def mc(bmin, bmax, step, fn):
    xs = np.arange(bmin[0], bmax[0], step); ys = np.arange(bmin[1], bmax[1], step); zs = np.arange(bmin[2], bmax[2], step)
    G = np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1).reshape(-1, 3).astype(np.float32)
    vals = np.empty(len(G), np.float32)
    CH = 400000
    for i in range(0, len(G), CH):
        vals[i:i + CH] = fn(G[i:i + CH])
    vol = vals.reshape(len(xs), len(ys), len(zs))
    v, f, _, _ = measure.marching_cubes(vol, 0.0, spacing=(step, step, step))
    return v + np.array(bmin, np.float32), f


print("SDF...")
V, F = mc((-0.42, -0.02, -1.48), (0.42, 2.25, 1.2), 0.011, eval_sdf)
print("mc", len(V), len(F))

# ------------------------------------------------------------------ Blender
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
def g2b(p): return Vector((p[0], -p[2], p[1]))
def b2g(v): return np.array([v[0], v[2], -v[1]], np.float32)


def mesh_obj(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(g2b(p)) for p in verts], [], [tuple(int(i) for i in f) for f in faces])
    me.update()
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    return ob


def simplify(ob, ratio, smooth_iter=6):
    m = ob.modifiers.new("dec", "DECIMATE"); m.ratio = ratio
    s = ob.modifiers.new("sm", "SMOOTH"); s.iterations = smooth_iter; s.factor = 0.4
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.clear()
    old = ob.data; ob.data = me; bpy.data.meshes.remove(old)
    for p in ob.data.polygons:
        p.use_smooth = True


horse = mesh_obj("Horse", V, F)
simplify(horse, 9000.0 / len(F))
me = horse.data
HV = np.array([b2g(v.co) for v in me.vertices])
print("horse tris", len(me.polygons))

# Grup (coat/hair/hoof): her köşede en baskın ilkel
_, per = eval_sdf(HV.astype(np.float32), groups=True)
gname = np.array([g for _, _, g, _ in PRIMS])
vg = gname[np.argmin(per, 0)]
MATS = {}
def mat(name, color, rough=0.7):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Roughness"].default_value = rough
    MATS[name] = m; return m
for n, c in (("coat", (0.45, 0.25, 0.12)), ("hair", (0.05, 0.035, 0.025)), ("hoof", (0.06, 0.055, 0.05))):
    me.materials.append(mat(n, c))
order = {"coat": 0, "hair": 1, "hoof": 2}
for p in me.polygons:
    gs = [vg[i] for i in p.vertices]
    g = max(set(gs), key=gs.count)
    p.material_index = order[g]

# Vertex rengi: tüy gölgelemesi (koyu bacak uçları, burun, hafif açık karın, sırtta koyulaşma)
col = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
for i, p in enumerate(HV):
    y, z = p[1], p[2]
    k = 1.0
    leg = np.clip((0.62 - y) / 0.3, 0, 1)            # bacak alt kısımları koyu (doru at "uçları")
    k *= 1.0 - 0.62 * leg
    muzzle = np.clip((-1.24 - z) / 0.12, 0, 1) * np.clip((1.66 - y) / 0.12, 0, 1)
    k *= 1.0 - 0.55 * muzzle
    belly = np.clip((1.02 - y) / 0.12, 0, 1) * (1 - leg) * (abs(z) < 0.45)
    k *= 1.0 + 0.12 * belly
    top = np.clip((y - 1.45) / 0.15, 0, 1) * (z > -0.7)
    k *= 1.0 - 0.15 * top
    eye = 0.0
    for sx in (1, -1):
        eye = max(eye, float(np.exp(-np.sum((p - np.array([0.09 * sx, 1.86, -1.09])) ** 2) / 0.0004)))
    k *= 1.0 - 0.9 * eye
    col.data[i].color = (k, k, k, 1.0)

# Kutu UV (Godot normal hesapları için)
uvl = me.uv_layers.new(name="UV")
for p in me.polygons:
    n = p.normal
    ax = int(np.argmax(np.abs([n.x, n.y, n.z])))
    for li in p.loop_indices:
        co = me.vertices[me.loops[li].vertex_index].co
        uv = (co.y, co.z) if ax == 0 else ((co.x, co.z) if ax == 1 else (co.x, co.y))
        uvl.data[li].uv = (uv[0] * 2.0, uv[1] * 2.0)

# ------------------------------------------------------------------ takım: örtü, eyer, yular
def shell_region(name, mask_fn, offset, matname, color):
    """At yüzeyinden bölge kopyası, dışa doğru itilmiş (örtü)."""
    nrm = np.array([b2g(v.normal) for v in me.vertices])
    keep = np.array([mask_fn(p) for p in HV])
    faces = [list(p.vertices) for p in me.polygons if all(keep[i] for i in p.vertices)]
    used = sorted({i for f in faces for i in f}); remap = {o: n for n, o in enumerate(used)}
    nv = HV[used] + nrm[used] * offset
    ob = mesh_obj(name, nv, [[remap[i] for i in f] for f in faces])
    ob.data.materials.append(mat(matname, color))
    for p in ob.data.polygons: p.use_smooth = True
    sol = ob.modifiers.new("s", "SOLIDIFY"); sol.thickness = 0.012
    dg = bpy.context.evaluated_depsgraph_get()
    m2 = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = m2
    return ob

blanket = shell_region("Blanket", lambda p: abs(p[2] - 0.0) < 0.36 and p[1] > 1.02 and abs(p[0]) < 0.4, 0.016, "blanket", (0.5, 0.1, 0.08))

def saddle_sdf(P):
    d = sd_ell(P, (0, 1.565, 0.03), (0.17, 0.065, 0.27))
    d = smin(d, sd_ell(P, (0, 1.63, -0.2), (0.13, 0.075, 0.06)), 0.05)    # ön kaş
    d = smin(d, sd_ell(P, (0, 1.64, 0.25), (0.14, 0.08, 0.05)), 0.05)     # arka kaş
    for sx in (1, -1):                                                     # yan kanatlar + üzengi kayışı
        d = smin(d, sd_ell(P, (0.21 * sx, 1.42, 0.04), (0.04, 0.16, 0.2)), 0.04)
        d = np.minimum(d, sd_cone(P, (0.25 * sx, 1.4, 0.0), (0.29 * sx, 0.98, 0.0), 0.012, 0.012))
        d = np.minimum(d, sd_ell(P, (0.29 * sx, 0.96, 0.0), (0.03, 0.015, 0.05)))   # üzengi
    return d
sv, sf = mc((-0.36, 0.9, -0.36), (0.36, 1.75, 0.36), 0.008, saddle_sdf)
saddle = mesh_obj("Saddle", sv, sf); saddle.data.materials.append(mat("leather", (0.2, 0.11, 0.05), 0.55))
simplify(saddle, 2200.0 / len(sf), 3)

def bridle_sdf(P):
    d = np.full(len(P), 9.0, np.float32)
    # burun kayışı: burun kemiğine dik halka
    c = np.array([0, 1.645, -1.245]); v = np.array([0, -0.67, 0.74]); r = 0.097
    pts = [tuple(c + r * math.cos(i / 18 * 2 * math.pi) * np.array([1.0, 0, 0]) + r * 1.05 * math.sin(i / 18 * 2 * math.pi) * v) for i in range(18)]
    for i in range(18):
        d = np.minimum(d, sd_cone(P, pts[i], pts[(i + 1) % 18], 0.011, 0.011))
    for sx in (1, -1):
        d = np.minimum(d, sd_cone(P, (0.093 * sx, 1.645, -1.245), (0.085 * sx, 1.96, -0.97), 0.01, 0.01))   # yanak kayışı
        d = np.minimum(d, sd_cone(P, (0.07 * sx, 1.555, -1.33), (0.22 * sx, 1.52, -0.62), 0.008, 0.008))   # dizgin
        d = np.minimum(d, sd_ell(P, (0.07 * sx, 1.555, -1.33), (0.012, 0.022, 0.022)))                     # gem halkası
    d = np.minimum(d, sd_cone(P, (0.085, 1.96, -0.97), (-0.085, 1.96, -0.97), 0.011, 0.011))              # ense kayışı
    return d
bv, bf = mc((-0.3, 1.42, -1.42), (0.3, 2.06, -0.55), 0.006, bridle_sdf)
bridle = mesh_obj("Bridle", bv, bf); bridle.data.materials.append(mat("leather", (0.2, 0.11, 0.05), 0.55))
simplify(bridle, 1500.0 / len(bf), 1)

# ------------------------------------------------------------------ iskelet (horse.gd ile aynı adlar)
BONES = {  # ad: (baş, kuyruk, ebeveyn)
    "body": ((0, 1.22, 0.0), (0, 1.22, -0.3), None),
    "neck": ((0, 1.36, -0.62), (0, 1.84, -0.94), "body"),
    "head": ((0, 1.92, -0.94), (0, 1.52, -1.34), "neck"),
    "tail": ((0, 1.4, 0.86), (0, 0.75, 1.05), "body"),
}
for sx, s in ((1, "l"), (-1, "r")):
    x = 0.165 * sx
    BONES["uf" + s] = ((x, 1.1, -0.53), (x, 0.56, -0.57), "body")
    BONES["lf" + s] = ((x, 0.56, -0.57), (x, 0.0, -0.62), "uf" + s)
    BONES["ub" + s] = ((x, 1.12, 0.53), (x, 0.56, 0.7), "body")
    BONES["lb" + s] = ((x, 0.56, 0.7), (x, 0.0, 0.6), "ub" + s)
arm = bpy.data.armatures.new("HorseRig")
rig = bpy.data.objects.new("HorseRig", arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
eb = {}
for n, (h, t, _) in BONES.items():
    b = arm.edit_bones.new(n); b.head = g2b(h); b.tail = g2b(t); b.roll = 0; eb[n] = b
for n, (_, _, p) in BONES.items():
    if p: eb[n].parent = eb[p]
bpy.ops.object.mode_set(mode="OBJECT")
BN = list(BONES.keys())


def seg_dist(P, a, b):
    a = np.array(a); b = np.array(b); ba = b - a
    t = np.clip(((P - a) @ ba) / (ba @ ba), 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ba), axis=1)


def weights(P):
    D = np.stack([seg_dist(P, BONES[n][0], BONES[n][1]) for n in BN], 1)
    # gövde içindeki noktalar bacağa değil gövdeye
    bi = BN.index("body")
    for n in BN:
        if n.startswith("u"):
            j = BN.index(n)
            D[:, j] += np.clip((P[:, 1] - 0.95) * 1.2, 0, None) + np.clip(0.2 - np.abs(P[:, 0]), 0, None) * 0.5 * (P[:, 1] > 0.9)
    D[:, BN.index("neck")] += np.clip(P[:, 2] + 0.5, 0, None) * 1.5
    D[:, bi] *= 0.75
    W = np.exp(-(D / 0.06) ** 2)
    # en yakın iki kemik
    idx = np.argsort(-W, 1)[:, :2]
    out = np.zeros_like(W)
    for k in range(2):
        out[np.arange(len(P)), idx[:, k]] = W[np.arange(len(P)), idx[:, k]]
    s = out.sum(1, keepdims=True)
    hard = np.argmin(D, 1)
    out[s[:, 0] < 1e-6] = 0
    out[s[:, 0] < 1e-6, hard[s[:, 0] < 1e-6]] = 1
    s = np.maximum(out.sum(1, keepdims=True), 1e-9)
    return out / s


def skin(ob, fixed=None):
    P = np.array([b2g(v.co) for v in ob.data.vertices])
    for n in BN:
        ob.vertex_groups.new(name=n)
    if fixed:
        ob.vertex_groups[fixed].add(list(range(len(P))), 1.0, "REPLACE")
    else:
        W = weights(P)
        for vi in range(len(P)):
            for bi in np.nonzero(W[vi] > 0.01)[0]:
                ob.vertex_groups[BN[bi]].add([vi], float(W[vi, bi]), "REPLACE")
    ob.parent = rig
    m = ob.modifiers.new("Armature", "ARMATURE"); m.object = rig

skin(horse)
skin(blanket, "body")
skin(saddle, "body")
# yular: baş bölgesi başa, dizginler boyna
skin(bridle, "head")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(OUTDIR, "horse.gltf"), export_format="GLTF_SEPARATE",
                          use_selection=True, export_skins=True, export_animations=False,
                          export_attributes=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False)
bpy.ops.wm.save_as_mainfile(filepath="/home/claude/hwart/out/horse.blend")
print("OK tris", sum(len(o.data.polygons) for o in scene.objects if o.type == "MESH"))
