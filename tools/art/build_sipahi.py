"""Gerçekçi Osmanlı Sipahisi: MakeHuman CC0 gövde + prosedürel kıyafet/zırh -> GLB (Godot)."""
import sys, math, os
sys.path.insert(0, "/home/claude/hwart")
import numpy as np
import bpy, bmesh
from mathutils import Vector, Matrix
import mh_body

TEX = "/home/claude/hwart/tex"
VARIANT = os.environ.get("HW_VARIANT", "sipahi")
OUT = "/home/claude/hwart/out/%s.glb" % VARIANT
KAFTAN = {"sipahi": "kaftan", "yeniceri": "kaftan_blue", "corbaci": "kaftan_green",
          "turk_ancient": "kaftan_brown", "turk_medieval": "kaftan_teal", "landsknecht": "kaftan_green",
          "gaul": "plaid", "fr_knight": "surcoat_fr", "fr_line": "kaftan_blue", "roman": "kaftan",
          # rakip ordular
          "han": "robe_red", "tang": "kaftan", "byzantine": "kaftan_purple", "sasanian": "kaftan_ochre",
          "umayyad": "robe_white", "ghaznavid": "kaftan_green", "safavid": "kaftan_saffron", "tercio": "buff"}.get(VARIANT, "kaftan")
ARMORED = VARIANT in ("sipahi", "turk_ancient", "turk_medieval", "landsknecht", "fr_knight",
                      "byzantine", "sasanian", "umayyad", "ghaznavid", "tercio")
HAS_MAIL = VARIANT in ("sipahi", "turk_medieval", "landsknecht", "fr_knight", "byzantine", "sasanian", "umayyad", "ghaznavid", "safavid")
# Millete özel kıyafet ayarları (gövde, etek, pantolon, kemer)
TORSO_MAT = {"gaul": "plaid", "fr_knight": "surcoat_fr", "fr_line": "kaftan_blue_body"}.get(VARIANT, KAFTAN + "_body" if KAFTAN != "kaftan" else "kaftan_body")
SKIRT_MAT = {"gaul": "plaid", "fr_knight": "surcoat_fr", "fr_line": "kaftan_blue"}.get(VARIANT, KAFTAN)
SKIRT_YBOT = {"gaul": 0.64, "fr_knight": 0.5, "fr_line": 0.62, "roman": 0.7, "han": 0.36, "tang": 0.5, "byzantine": 0.6,
              "sasanian": 0.58, "umayyad": 0.34, "ghaznavid": 0.4, "safavid": 0.3, "tercio": 0.78}.get(VARIANT, 0.30)
SKIRT_OPEN = {"roman": 0.0, "gaul": 0.0, "fr_knight": 0.22, "fr_line": 1.75, "han": 0.12, "tang": 0.2, "byzantine": 0.0,
              "sasanian": 0.25, "umayyad": 0.15, "tercio": 0.0}.get(VARIANT, 0.20)
SKIRT_FLARE = {"roman": 0.2, "gaul": 0.22, "fr_knight": 0.3, "fr_line": 0.12, "han": 0.3, "byzantine": 0.2, "tercio": 0.15}.get(VARIANT, 0.42)
TROUSER_MAT = {"roman": "leather_brown", "gaul": "plaid_red", "fr_knight": "mail", "fr_line": "felt_white",
               "han": "trouser_dark", "tang": "trouser_dark", "byzantine": "felt_white", "sasanian": "salvar_purple",
               "umayyad": "felt_white", "ghaznavid": "salvar_blue", "safavid": "salvar", "tercio": "trouser_dark"}.get(VARIANT, "salvar")
BELT_MAT = {"roman": "leather_dark", "gaul": "leather_dark", "fr_knight": "leather_dark", "fr_line": None,
            "han": "leather_dark", "tang": "leather_brown", "byzantine": "sash", "tercio": "sash_red", "sasanian": "leather_dark"}.get(VARIANT, "sash")
HAS_PLATES = VARIANT in ("sipahi", "landsknecht", "roman", "tercio")
HAS_LAMELLAR = VARIANT in ("turk_ancient", "han", "tang", "byzantine", "ghaznavid")
LAMELLAR_MAT = {"han": "lamellar_black", "tang": "lamellar_red"}.get(VARIANT, "lamellar")
HELMET = {"sipahi": "chichak", "turk_ancient": "conical", "turk_medieval": "turban", "landsknecht": "morion",
          "fr_knight": "conical", "gaul": "montefortino", "fr_line": "shako", "roman": "galea",
          "han": "han", "tang": "tang", "byzantine": "conical", "sasanian": "ridge", "umayyad": "turban",
          "ghaznavid": "chichak", "safavid": "qizilbash", "tercio": "morion"}.get(VARIANT, "bork")
BEARD = VARIANT in ("byzantine", "sasanian", "umayyad", "ghaznavid", "safavid", "tercio", "han")
ETH = {"han": {"asian": 0.85, "caucasian": 0.15}, "tang": {"asian": 0.85, "caucasian": 0.15}}.get(VARIANT)
SKIN_MAT = "skin_asia" if ETH else "skin"
os.makedirs(os.path.dirname(OUT), exist_ok=True)
B = mh_body.straighten(mh_body.build(muscle=0.7, weight=0.55, eth=ETH))
V, VT, FACES, PIV, W = B["v"], B["vt"], B["faces"], B["piv"], B["W"]
BONES = mh_body.OUR_BONES

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ------------------------------------------------------------------ malzemeler
_mats = {}
def mat(name, alpha_clip=False, double=False):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    def img(fn, non_color=False):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(os.path.join(TEX, fn))
        if non_color:
            n.image.colorspace_settings.name = "Non-Color"
        return n
    a = img(name + "_albedo.png")
    nt.links.new(a.outputs["Color"], bsdf.inputs["Base Color"])
    o = img(name + "_orm.png", True)
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(o.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    nm = img(name + "_normal.png", True)
    nmap = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(nm.outputs["Color"], nmap.inputs["Color"])
    nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])
    m.use_backface_culling = not double
    _mats[name] = m
    return m


def plain(name, color, rough=0.6, metal=0.0):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    _mats[name] = m
    return m

# ------------------------------------------------------------------ iskelet
arm_data = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("SoldierRig", arm_data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
L = {"hips": 0.02, "spine": 0.45, "chest": 0.1, "head": 0.2}
def g2b(p):   # Godot (x, y-yukarı, z) -> Blender (x, -z, y)
    return Vector((p[0], -p[2], p[1]))
eb = {}
for n in BONES:
    b = arm_data.edit_bones.new(n)
    h = PIV[n]
    if n in ("hips", "spine", "chest", "head"):
        t = h + np.array([0, L[n], 0])
    else:
        t = h + np.array([0, -0.2, 0])
    b.head, b.tail = g2b(h), g2b(t)
    b.roll = 0
    eb[n] = b
for n in BONES:
    p = mh_body.PARENT[n]
    if p:
        eb[n].parent = eb[p]
bpy.ops.object.mode_set(mode="OBJECT")

# ------------------------------------------------------------------ yardımcılar
def vertex_normals(v, faces):
    n = np.zeros_like(v)
    for f in faces:
        idx = f[0]
        p = v[idx]
        fn = np.cross(p[1] - p[0], p[-1] - p[0])
        n[idx] += fn
    l = np.linalg.norm(n, axis=1, keepdims=True)
    return n / np.maximum(l, 1e-9)

body_faces = [f for f in FACES if f[2] == "body"]
NRM = vertex_normals(V, body_faces)
dom = W.argmax(1)
BI = {n: i for i, n in enumerate(BONES)}


def make_obj(name, verts, faces, uvs, weights, mats, face_mat=None, smooth=True):
    """verts: Godot koordinatı (N,3); faces: index listeleri; uvs: face-corner listeleri."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(g2b(p)) for p in verts], [], faces)
    me.update()
    uvl = me.uv_layers.new(name="UV")
    k = 0
    for poly in me.polygons:
        for li in poly.loop_indices:
            uvl.data[li].uv = uvs[k]; k += 1
    for m in mats:
        me.materials.append(m)
    if face_mat is not None:
        for i, poly in enumerate(me.polygons):
            poly.material_index = face_mat[i]
    for poly in me.polygons:
        poly.use_smooth = smooth
    ob = bpy.data.objects.new(name, me)
    scene.collection.objects.link(ob)
    for bn in BONES:
        ob.vertex_groups.new(name=bn)
    for vi in range(len(verts)):
        for bi in np.nonzero(weights[vi] > 0.001)[0]:
            ob.vertex_groups[BONES[bi]].add([vi], float(weights[vi, bi]), "REPLACE")
    ob.parent = rig
    mod = ob.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    return ob


def laplace(nv, faces, spec):
    """spec = (iterasyon, maske_fonksiyonu(p) -> 0..1)"""
    from collections import defaultdict
    it, maskf = spec
    nb = defaultdict(set)
    for f in faces:
        for k in range(len(f)):
            a, b = f[k], f[(k + 1) % len(f)]
            nb[a].add(b); nb[b].add(a)
    m = np.array([maskf(p) for p in nv])
    nv = nv.copy()
    for _ in range(it):
        avg = np.array([np.mean(nv[list(nb[i])], 0) if nb[i] else nv[i] for i in range(len(nv))])
        nv = nv + (avg - nv) * (0.6 * m)[:, None]
    return nv


def smooth_border(nv, faces, it=25):
    from collections import defaultdict
    ec = defaultdict(int)
    for f in faces:
        for k in range(len(f)):
            e = tuple(sorted((f[k], f[(k + 1) % len(f)])))
            ec[e] += 1
    nb = defaultdict(set)
    for (a, b), c in ec.items():
        if c == 1:
            nb[a].add(b); nb[b].add(a)
    nv = nv.copy()
    for _ in range(it):
        new = nv.copy()
        for v, ns in nb.items():
            if len(ns) == 2:
                new[v] = nv[v] * 0.5 + np.mean([nv[n] for n in ns], 0) * 0.5
        nv = new
    return nv


def cyl_uv(p, bone, su=3.0, sv=3.0):
    c = PIV[bone]
    ang = math.atan2(p[0] - c[0], p[2] - c[2])
    return ((ang / (2 * math.pi) + 0.5) * su, p[1] * sv)


def shell(name, pred, offset, material, su=3.0, sv=3.0, extra=None, smooth=None):
    sel = [f for f in body_faces if pred(f)]
    used = sorted({i for f in sel for i in f[0]})
    remap = {o: n for n, o in enumerate(used)}
    off = offset if extra is None else None
    nv = np.array([V[i] + NRM[i] * (offset if extra is None else extra(V[i], offset)) for i in used])
    faces, uvs = [], []
    for f in sel:
        faces.append([remap[i] for i in f[0]])
    nv = smooth_border(nv, faces)
    if smooth:
        nv = laplace(nv, faces, smooth)
    for f in sel:
        b = BONES[dom[f[0][0]]]
        for i in f[0]:
            uvs.append(cyl_uv(V[i], b if b not in ("hips", "spine", "chest") else "hips", su, sv))
    return make_obj(name, nv, faces, uvs, W[used], [material])


def fverts(f):
    return V[f[0]]

def fbones(f):
    return {BONES[dom[i]] for i in f[0]}

WRIST_Y = PIV["wrist_r"][1]
NECK_Y = PIV["head"][1]
KNEE_Y = PIV["shin_r"][1]

# ------------------------------------------------------------------ gövde (deri + eldiven)
import skin_bake
skin_bake.bake(V, VT, body_faces, TEX + "/%s_albedo.png" % SKIN_MAT, TEX + "/%s_normal.png" % SKIN_MAT,
               **({"tone": (0.74, 0.56, 0.42)} if ETH else {}))
if SKIN_MAT != "skin":
    import shutil; shutil.copy(TEX + "/skin_orm.png", TEX + "/%s_orm.png" % SKIN_MAT)
eye_faces = [f for f in FACES if f[2] in ("helper-l-eye", "helper-r-eye")]
def _visible_body(f):
    y = fverts(f)[:, 1]
    if y.min() > NECK_Y - 0.06:
        return True                                  # baş ve boyun
    if fbones(f) & {"forearm_r", "forearm_l"} and y.max() < WRIST_Y + 0.03:
        return True                                  # eller (eldiven)
    return False
allf = [f for f in body_faces if _visible_body(f)] + eye_faces
used = sorted({i for f in allf for i in f[0]})
remap = {o: n for n, o in enumerate(used)}
faces, uvs, fm = [], [], []
_eye_c = {}
for nm in ("helper-l-eye", "helper-r-eye"):
    ev = V[[i for f in eye_faces if f[2] == nm for i in f[0]]]
    if len(ev):
        _eye_c[nm] = ev.mean(0)
EYE_K = 0.117 / 0.0062                       # doku: iris yarıçapı 0.117 UV ≈ gerçek 6.2 mm
for f in allf:
    faces.append([remap[i] for i in f[0]])
    if f[2] in _eye_c:
        c = _eye_c[f[2]]
        # göz yuvarlağını önden düzlemsel izdüşür: iris dokudaki göz bebeğinin üstüne gelsin
        uvs += [(0.705 + (V[i][0] - c[0]) * EYE_K, 0.71 + (V[i][1] - c[1]) * EYE_K) for i in f[0]]
    else:
        uvs += [tuple(VT[t]) for t in f[1]]
    if f[2] != "body":
        fm.append(2)
    elif fverts(f)[:, 1].max() < WRIST_Y + 0.01 and fbones(f) & {"forearm_r", "forearm_l"}:
        fm.append(1)        # eldiven
    else:
        fm.append(0)
eye_m = bpy.data.materials.new("eye"); eye_m.use_nodes = True
_et = eye_m.node_tree.nodes.new("ShaderNodeTexImage")
_et.image = bpy.data.images.load("/home/claude/makehumancommunity/makehuman/makehuman/data/eyes/materials/brown_eye.png")
eye_m.node_tree.links.new(_et.outputs["Color"], eye_m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
eye_m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.08
body = make_obj("Body", V[used], faces, uvs, W[used], [mat(SKIN_MAT), mat("leather_dark"), eye_m], fm)

# ------------------------------------------------------------------ kıyafet katmanları
def is_torso(f):
    y = fverts(f)[:, 1]
    return y.min() > 0.90 and y.max() < NECK_Y - 0.02 and fbones(f) <= {"hips", "spine", "chest", "arm_r", "arm_l", "forearm_r", "forearm_l", "head"} and y.min() > 0.9

def is_arm_kaftan(f):
    y = fverts(f)[:, 1]
    return fbones(f) & {"arm_r", "arm_l", "forearm_r", "forearm_l"} and y.min() > WRIST_Y + 0.015

shell("Kaftan", lambda f: (is_torso(f) or is_arm_kaftan(f)) and fverts(f)[:, 1].max() < NECK_Y - 0.01, 0.008 if ARMORED else 0.016, mat(TORSO_MAT), smooth=None if ARMORED else (12, lambda p: 1.0))
shell("Salvar", lambda f: fbones(f) <= {"leg_r", "leg_l", "shin_r", "shin_l", "hips"} and 0.45 < fverts(f)[:, 1].mean() < 1.0, 0.012, mat(TROUSER_MAT))
HAS_MAIL and shell("Mail", lambda f: fverts(f)[:, 1].min() > 0.92 and fverts(f)[:, 1].max() < NECK_Y - 0.015
      and fbones(f) <= {"hips", "spine", "chest", "arm_r", "arm_l", "head"} and fverts(f)[:, 1].min() > PIV["forearm_r"][1] - 0.02, 0.032, mat("mail"), su=2, sv=2, smooth=(8, lambda p: 1.0))
HAS_PLATES and shell("Plates", lambda f: 1.04 < fverts(f)[:, 1].mean() < 1.40 and fverts(f)[:, 2].mean() < -0.06
      and abs(fverts(f)[:, 0].mean()) < 0.15 and fbones(f) <= {"hips", "spine", "chest"}, 0.045, mat("plates"), su=2, sv=2.5, smooth=(40, lambda p: 1.0))
HAS_PLATES and shell("Plates_back", lambda f: 1.04 < fverts(f)[:, 1].mean() < 1.36 and fverts(f)[:, 2].mean() > 0.06
      and abs(fverts(f)[:, 0].mean()) < 0.13 and fbones(f) <= {"hips", "spine", "chest"}, 0.045, mat("plates"), su=2, sv=2.5, smooth=(40, lambda p: 1.0))
(HAS_MAIL or HAS_LAMELLAR) and shell("Vambrace", lambda f: fbones(f) <= {"forearm_r", "forearm_l"} and fverts(f)[:, 1].min() > WRIST_Y + 0.025
      and fverts(f)[:, 1].max() < PIV["forearm_r"][1] - 0.035, 0.017, mat("steel"), su=2, sv=4)
shell("Boots", lambda f: fbones(f) <= {"shin_r", "shin_l"} and fverts(f)[:, 1].max() < KNEE_Y + 0.02, 0.018, mat("leather_brown" if VARIANT == "sipahi" else "leather_dark"),
      su=2, sv=3, extra=lambda p, o: o + 0.012 * float(np.clip((0.16 - p[1]) / 0.08, 0, 1)), smooth=(90, lambda p: float(np.clip((0.22 - p[1]) / 0.1, 0, 1))))
BELT_MAT and shell("Sash", lambda f: 0.93 < fverts(f)[:, 1].mean() < 1.03 and fbones(f) <= {"hips", "spine", "leg_r", "leg_l", "chest"}
      and fverts(f)[:, 1].min() > 0.92, 0.042, mat(BELT_MAT or "sash"), su=4, sv=6)

if HAS_LAMELLAR:
    shell("Lamellar", lambda f: fverts(f)[:, 1].min() > 0.9 and fverts(f)[:, 1].max() < NECK_Y - 0.03
          and fbones(f) <= {"hips", "spine", "chest", "head"}, 0.034, mat(LAMELLAR_MAT), su=3, sv=3, smooth=(30, lambda p: 1.0))
    shell("Pauldrons", lambda f: fbones(f) <= {"arm_r", "arm_l", "chest"} and fverts(f)[:, 1].min() > PIV["arm_r"][1] - 0.17
          and abs(fverts(f)[:, 0].mean()) > 0.15 and fverts(f)[:, 1].max() < NECK_Y - 0.03, 0.03, mat(LAMELLAR_MAT), su=3, sv=3, smooth=(20, lambda p: 1.0))

# ------------------------------------------------------------------ etek (kaftan eteği, önü açık)
def section_radius(y):
    sel = V[[i for f in body_faces for i in f[0]]]
    band = sel[np.abs(sel[:, 1] - y) < 0.01]
    return np.abs(band[:, 0]).max(), np.abs(band[:, 2]).max(), band[:, 2].mean()

rx0, rz0, cz = section_radius(0.96)
SEG, RINGS = 96, 14
ytop, ybot = 0.99, SKIRT_YBOT
sv, sf, suv, sw = [], [], [], []
for r in range(RINGS + 1):
    t = r / RINGS
    y = ytop + (ybot - ytop) * t
    flare = 1.0 + SKIRT_FLARE * t ** 1.4
    for s in range(SEG + 1):
        a = s / SEG * 2 * math.pi           # a=0 -> ön (-z)
        fold = 1.0 + 0.07 * t ** 1.2 * math.sin(a * 13 + math.sin(a * 5) * 1.7) + 0.03 * t * math.sin(a * 29)
        x = math.sin(a) * (rx0 + 0.03) * flare * fold
        z = cz - math.cos(a) * (rz0 + 0.035) * flare * 1.05 * fold
        sv.append([x, y, z])
        suv.append((s / SEG * 4.0, 1.0 - t * 0.97))
        w = np.zeros(len(BONES))
        side = "leg_r" if x > 0 else "leg_l"
        lw = min(1.0, t * 1.5) * min(1.0, abs(x) / (rx0 * 0.6))
        w[BI[side]] = lw * 0.85
        w[BI["hips"]] = 1 - lw * 0.85
        sw.append(w)
opening = SKIRT_OPEN                         # önde açıklık (radyan, iki yana); ceket: sadece arka etekler
for r in range(RINGS):
    t = (r + 0.5) / RINGS
    for s in range(SEG):
        a = (s + 0.5) / SEG * 2 * math.pi
        da = min(a, 2 * math.pi - a)
        if da < opening and (t > 0.18 or opening > 1.0):
            continue
        i0 = r * (SEG + 1) + s
        sf.append([i0, i0 + 1, i0 + SEG + 2, i0 + SEG + 1])
uv_corners = [suv[i] for f in sf for i in f]
make_obj("Skirt", np.array(sv), sf, uv_corners, np.array(sw), [mat(SKIRT_MAT, double=True)])

# ------------------------------------------------------------------ miğfer (çiçak) + zincir peçe
head_verts = V[[i for f in body_faces for i in f[0] if V[i][1] > NECK_Y + 0.03]]
top_y = head_verts[:, 1].max()
HCZ = -0.062                                 # baş merkezinin z'si (ölçüldü)
rim = top_y - 0.082
RX, RZ = 0.112, 0.124


def lathe(name, profile, seg, material, keep=None, flute=0.0, uv_scale=(2, 1), weights=None):
    verts, faces, uvs = [], [], []
    for i, (r, y) in enumerate(profile):
        for s_ in range(seg + 1):
            a = s_ / seg * 2 * math.pi
            rr = r * (1 + flute * math.cos(a * 18) * (i / max(1, len(profile) - 1)))
            verts.append([math.sin(a) * rr * RX, y, HCZ - math.cos(a) * rr * RZ])
    for i in range(len(profile) - 1):
        for s_ in range(seg):
            a = (s_ + 0.5) / seg * 2 * math.pi
            if keep and not keep(i, a):
                continue
            i0 = i * (seg + 1) + s_
            quad = [(i, s_), (i + 1, s_), (i + 1, s_ + 1), (i, s_ + 1)]
            if profile[-1][1] < profile[0][1]:          # aşağı inen profil: yüzü dışa çevir
                quad = quad[::-1]
            faces.append([ii * (seg + 1) + ss for ii, ss in quad])
            for (ii, ss) in quad:
                uvs.append((ss / seg * uv_scale[0], ii / (len(profile) - 1) * uv_scale[1]))
    w = np.zeros((len(verts), len(BONES)))
    if weights is None:
        w[:, BI["head"]] = 1
    else:
        for k, p in enumerate(verts):
            w[k] = weights(p)
    return make_obj(name, np.array(verts), faces, uvs, w, [material])

if ARMORED:
    # kâse: yivli, sivri tepeli
    bowl = [(1.0, rim - 0.006), (1.04, rim), (1.02, rim + 0.012)]
    for k in range(1, 11):
        t = k / 10
        bowl.append((1.0 * math.cos(t * math.pi / 2) ** 0.75 * (1 - 0.1 * t), rim + 0.012 + 0.10 * math.sin(t * math.pi / 2) ** 1.1))
    bowl += [(0.09, rim + 0.118), (0.05, rim + 0.13), (0.02, rim + 0.20), (0.0, rim + 0.21)]
    if HELMET == "conical":
        bowl = [(1.0, rim - 0.006), (1.03, rim), (1.0, rim + 0.012)]
        for k in range(1, 10):
            t = k / 9
            bowl.append((1.0 - 0.92 * t ** 1.15, rim + 0.012 + 0.17 * t))
        bowl += [(0.03, rim + 0.19), (0.0, rim + 0.215)]
    if HELMET == "ridge":
        # Sasani sırtlı miğferi: yuvarlak kâse, ortadan geçen sırt
        bowl = [(1.0, rim - 0.006), (1.03, rim), (1.01, rim + 0.012)]
        for k in range(1, 10):
            t = k / 9
            bowl.append((1.01 * math.cos(t * math.pi / 2) ** 0.85, rim + 0.012 + 0.15 * math.sin(t * math.pi / 2)))
        bowl += [(0.0, rim + 0.165)]
        cv_ = []
        for k in range(13):
            t = k / 12
            z = HCZ - RZ * 1.0 + t * RZ * 2.0
            top = rim + 0.165 * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + 0.012
            cv_ += [[-0.003, top - 0.03, z], [-0.003, top + 0.006, z]]
        cf = [[2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1] for k in range(12)]
        w = np.zeros((len(cv_), len(BONES))); w[:, BI["head"]] = 1
        make_obj("Ridge", np.array(cv_), cf, [(k % 2, k // 2 / 12) for f in cf for k in f], w, [mat("brass", double=True)])
    if HELMET == "morion":
        # Avrupa morion miğferi: yüksek kubbe, geniş kenarlık, tepede ibik
        bowl = [(1.55, rim + 0.035), (1.5, rim + 0.03), (1.2, rim + 0.012), (1.02, rim + 0.014)]
        for k in range(1, 10):
            t = k / 9
            bowl.append((1.02 * math.cos(t * math.pi / 2) ** 0.6, rim + 0.014 + 0.15 * math.sin(t * math.pi / 2)))
        bowl += [(0.0, rim + 0.166)]
        lathe("Helmet", bowl, 64, mat("steel", double=True))
        # ibik: başın üstünde önden arkaya ince levha
        cv_ = []
        for k in range(13):
            t = k / 12
            z = HCZ - RZ * 0.95 + t * RZ * 1.9
            top = rim + 0.166 * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + 0.055 * math.sin(t * math.pi)
            cv_ += [[-0.002, rim + 0.10 * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)), z], [-0.002, top, z]]
        cf = [[2 * k, 2 * k + 2, 2 * k + 3, 2 * k + 1] for k in range(12)]
        w = np.zeros((len(cv_), len(BONES))); w[:, BI["head"]] = 1
        make_obj("Comb", np.array(cv_), cf, [(k % 2, k // 2 / 12) for f in cf for k in f], w, [mat("steel", double=True)])
    else:
        lathe("Helmet", bowl, 64, mat("steel"), flute=0.035 if HELMET == "chichak" else 0.0)
        if HELMET == "ridge":
            lathe("HelmetBand", [(1.04, rim - 0.004), (1.05, rim + 0.012), (1.035, rim + 0.03)], 64, mat("brass"))
    if HELMET == "turban":
        tb = []
        for k in range(9):
            a_ = k / 8 * math.pi
            tb.append((1.08 + 0.07 * math.sin(a_), rim + 0.005 + 0.05 * (1 - math.cos(a_)) / 2 + 0.0))
        lathe("Turban", tb, 48, mat("turban"))
if ARMORED and HELMET != "morion":
    # yanak siperleri
    cheek = [(1.03, rim), (1.02, rim - 0.04), (0.98, rim - 0.08), (0.92, rim - 0.105)]
    if HELMET != "ridge":
        lathe("Cheeks", cheek, 64, mat("steel", double=True),
              keep=lambda i, a: 0.55 < min(a, 2 * math.pi - a) < 1.35)
    # zincir peçe (ense ve yanlar)
    def avw(p):
        w = np.zeros(len(BONES)); t = np.clip((rim - p[1]) / 0.22, 0, 1)
        w[BI["head"]] = 1 - 0.6 * t; w[BI["chest"]] = 0.6 * t; return w
    aventail = [(1.01, rim - 0.004)]
    for k in range(1, 10):
        t = k / 9
        aventail.append((1.01 + 0.62 * t ** 1.6, rim - 0.004 - 0.215 * t))
    lathe("Aventail", aventail, 64, mat("mail", double=True), keep=lambda i, a: min(a, 2 * math.pi - a) > ((0.62 if i < 6 else 0.5) if HELMET == "ridge" else (1.25 if i < 6 else 0.95)),
          uv_scale=(7, 2.2), weights=avw)
    # burun siperi
    nv = []
if ARMORED and HELMET not in ("morion", "ridge"):
    for (x, y) in ((-0.008, rim + 0.01), (0.008, rim + 0.01), (0.006, rim - 0.07), (-0.006, rim - 0.07)):
        nv.append([x, y, HCZ - RZ * 1.05 - 0.004])
    w = np.zeros((4, len(BONES))); w[:, BI["head"]] = 1
    make_obj("Nasal", np.array(nv), [[0, 1, 2, 3]], [(0, 0), (1, 0), (1, 1), (0, 1)], w, [mat("steel", double=True)])


elif HELMET == "shako":
    # Napolyon dönemi şako: siyah keçe silindir, deri siper, pirinç plaka, kırmızı ponpon
    sh = [(1.02, rim - 0.03), (1.05, rim - 0.01)]
    for k in range(1, 7):
        t = k / 6
        sh.append((1.05 + 0.1 * t, rim - 0.01 + 0.17 * t))
    sh += [(1.15, rim + 0.165), (0.0, rim + 0.17)]
    lathe("Shako", sh, 48, plain("shako_felt", (0.03, 0.03, 0.035), 0.7))
    lathe("ShakoBand", [(1.07, rim - 0.03), (1.08, rim - 0.005), (1.08, rim + 0.012)], 48, mat("leather_dark"))
    lathe("ShakoTop", [(1.16, rim + 0.15), (1.17, rim + 0.165), (1.16, rim + 0.175)], 48, mat("leather_dark"))
    # siper (önde, yarım halka)
    lathe("Visor", [(1.08, rim - 0.025), (1.42, rim - 0.04)], 48, mat("leather_dark", double=True),
          keep=lambda i, a: min(a, 2 * math.pi - a) < 1.2)
    # pirinç plaka ve ponpon
    pv = []
    for k in range(9):
        a_ = (k / 8 - 0.5) * 0.7
        for yy in (rim + 0.03, rim + 0.11):
            r_ = 1.12 + 0.06 * (yy - rim) / 0.17
            pv.append([math.sin(a_) * r_ * RX * 1.005, yy, HCZ - math.cos(a_) * r_ * RZ * 1.005 - 0.002])
    pf = [[2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2] for k in range(8)]
    w = np.zeros((len(pv), len(BONES))); w[:, BI["head"]] = 1
    make_obj("ShakoPlate", np.array(pv), pf, [(k % 2, k // 2 / 8) for f in pf for k in f], w, [mat("brass", double=True)])
    pom = [(0.0, rim + 0.17), (0.25, rim + 0.175)]
    for k in range(1, 8):
        a_ = k / 8 * math.pi
        pom.append((0.25 * math.sin(a_) + 0.02, rim + 0.2 + 0.03 * (1 - math.cos(a_))))
    pom += [(0.0, rim + 0.265)]
    def pom_shift(p):
        w_ = np.zeros(len(BONES)); w_[BI["head"]] = 1; return w_
    po = lathe("Pompon", pom, 16, plain("pompon_red", (0.65, 0.05, 0.04), 0.9))
    # beyaz çapraz kayışlar (göğüste X)
    def belt_pred(f, sgn):
        p = fverts(f).mean(0)
        if not (1.0 < p[1] < NECK_Y - 0.05 and abs(p[0]) < 0.2 and fbones(f) <= {"hips", "spine", "chest", "head", "arm_r", "arm_l"}):
            return False
        return abs(p[0] - sgn * (p[1] - 1.18) * 0.62) < 0.028
    shell("BeltR", lambda f: belt_pred(f, 1), 0.026, mat("felt_white"), su=1, sv=6)
    shell("BeltL", lambda f: belt_pred(f, -1), 0.03, mat("felt_white"), su=1, sv=6)
elif HELMET in ("montefortino", "galea"):
    # Kelt tunç miğferi: yuvarlak kâse, tepede topuz, kısa ense siperi
    mb = [(1.0, rim - 0.01), (1.04, rim + 0.002), (1.02, rim + 0.012)]
    for k in range(1, 9):
        t = k / 8
        mb.append((1.02 * math.cos(t * math.pi / 2) ** 0.8, rim + 0.012 + 0.135 * math.sin(t * math.pi / 2)))
    mb += [(0.12, rim + 0.15), (0.13, rim + 0.17), (0.07, rim + 0.19), (0.0, rim + 0.195)]
    hm = mat("steel") if HELMET == "galea" else mat("brass")
    hmd = mat("steel", double=True) if HELMET == "galea" else mat("brass", double=True)
    lathe("Helmet", mb, 48, hm)
    lathe("Neckguard", [(1.03, rim + 0.0), (1.3 if HELMET == "galea" else 1.22, rim - 0.04)], 48, hmd,
          keep=lambda i, a: min(a, 2 * math.pi - a) > 1.9)
    cheek = [(1.03, rim), (1.02, rim - 0.04), (0.98, rim - 0.08), (0.94, rim - 0.1)]
    lathe("Cheeks", cheek, 48, hmd, keep=lambda i, a: 0.65 < min(a, 2 * math.pi - a) < 1.35)
    if HELMET == "galea":
        # kırmızı tüylü sorguç (önden arkaya)
        cv_ = []
        for k in range(13):
            t = k / 12
            z = HCZ - RZ * 0.8 + t * RZ * 1.6
            base = rim + 0.15 * math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) + 0.02
            cv_ += [[-0.012, base, z], [0.0, base + 0.09 * math.sin(t * math.pi) ** 0.5, z], [0.012, base, z]]
        cf = []
        for k in range(12):
            a0 = 3 * k
            cf += [[a0, a0 + 3, a0 + 4, a0 + 1], [a0 + 1, a0 + 4, a0 + 5, a0 + 2]]
        w = np.zeros((len(cv_), len(BONES))); w[:, BI["head"]] = 1
        make_obj("Crest", np.array(cv_), cf, [(0.5, 0.5)] * (len(cf) * 4), w, [plain("crest_red", (0.62, 0.05, 0.04), 0.95)])
elif HELMET == "han":
    # Han miğferi: kararmış demir yuvarlak kâse + siyah lake lamel ense/kulak koruması
    hb = [(1.02, rim - 0.01), (1.05, rim + 0.002), (1.03, rim + 0.012)]
    for k in range(1, 9):
        t = k / 8
        hb.append((1.03 * math.cos(t * math.pi / 2) ** 0.8, rim + 0.012 + 0.13 * math.sin(t * math.pi / 2)))
    hb += [(0.1, rim + 0.145), (0.11, rim + 0.165), (0.0, rim + 0.17)]
    lathe("Helmet", hb, 48, mat("iron_black"))
    def flw(p):
        w = np.zeros(len(BONES)); t = np.clip((rim - p[1]) / 0.2, 0, 1)
        w[BI["head"]] = 1 - 0.5 * t; w[BI["chest"]] = 0.5 * t; return w
    fl = [(1.04, rim + 0.0)]
    for k in range(1, 7):
        t = k / 6
        fl.append((1.04 + 0.32 * t, rim - 0.15 * t))
    lathe("NeckFlap", fl, 48, mat("lamellar_black", double=True), keep=lambda i, a: min(a, 2 * math.pi - a) > 0.9,
          uv_scale=(5, 1.5), weights=flw)
    lathe("Tassel", [(0.0, rim + 0.17), (0.12, rim + 0.18), (0.16, rim + 0.21), (0.0, rim + 0.25)], 12,
          plain("tassel_red", (0.6, 0.05, 0.04), 0.95))
elif HELMET == "tang":
    # Tang miğferi: yüksek kâse, kenarı kalkık geniş kulak/ense kanatları, kırmızı püskül
    tb = [(1.02, rim - 0.01), (1.05, rim + 0.0), (1.02, rim + 0.012)]
    for k in range(1, 10):
        t = k / 9
        tb.append((1.02 * math.cos(t * math.pi / 2) ** 0.7 * (1 - 0.15 * t), rim + 0.012 + 0.17 * math.sin(t * math.pi / 2)))
    tb += [(0.08, rim + 0.19), (0.04, rim + 0.25), (0.0, rim + 0.26)]
    lathe("Helmet", tb, 56, mat("steel"))
    lathe("HelmetBand", [(1.05, rim - 0.006), (1.06, rim + 0.01), (1.045, rim + 0.03)], 56, mat("brass"))
    def tfw(p):
        w = np.zeros(len(BONES)); t = np.clip((rim - p[1]) / 0.2, 0, 1)
        w[BI["head"]] = 1 - 0.4 * t; w[BI["chest"]] = 0.4 * t; return w
    wing = [(1.05, rim + 0.0)]
    for k in range(1, 8):
        t = k / 7
        wing.append((1.05 + 0.22 * t + 0.25 * t ** 3, rim - 0.13 * t + 0.07 * t ** 3))
    lathe("EarWings", wing, 56, mat("lamellar_red", double=True), keep=lambda i, a: min(a, 2 * math.pi - a) > 0.75,
          uv_scale=(5, 1.5), weights=tfw)
    lathe("Plume", [(0.0, rim + 0.25), (0.1, rim + 0.25), (0.2, rim + 0.29), (0.14, rim + 0.33), (0.0, rim + 0.36)], 12,
          plain("plume_red", (0.62, 0.05, 0.04), 0.95))
elif HELMET == "qizilbash":
    # Kızılbaş tacı: on iki dilimli kırmızı uzun külah, etrafında beyaz sarık
    tj = [(0.92, rim - 0.01)]
    for k in range(1, 8):
        t = k / 7
        tj.append((0.92 - 0.62 * t, rim + 0.02 + 0.3 * t))
    tj += [(0.22, rim + 0.33), (0.12, rim + 0.36), (0.0, rim + 0.37)]
    lathe("Taj", tj, 48, plain("taj_red", (0.6, 0.04, 0.035), 0.85), flute=0.06)
    tb = []
    for k in range(11):
        a_ = k / 10 * math.pi
        tb.append((1.08 + 0.17 * math.sin(a_), rim - 0.01 + 0.11 * (1 - math.cos(a_)) / 2))
    lathe("Turban", tb, 48, mat("turban"))
elif not ARMORED:
    # Yeniçeri börkü: uzun keçe başlık, arkaya sarkan yatırma
    rb = rim + 0.028
    bork = [(1.02, rb - 0.035), (1.05, rb - 0.01), (1.0, rb + 0.03)]
    for k in range(1, 9):
        t = k / 8
        bork.append((0.98 - 0.22 * t, rb + 0.03 + 0.16 * t))
    bork += [(0.70, rb + 0.20), (0.0, rb + 0.205)]
    lathe("Bork", bork, 48, mat("felt_white"))
    band = [(1.07, rb - 0.035), (1.08, rb - 0.01), (1.07, rb + 0.02)]
    lathe("BorkBand", band, 48, mat("sash"))
    def flapw(p):
        w = np.zeros(len(BONES)); t = np.clip((rim + 0.2 - p[1]) / 0.55, 0, 1)
        w[BI["head"]] = 1 - t; w[BI["chest"]] = t; return w
    fv, ff, fu = [], [], []
    for r_ in range(11):
        t = r_ / 10
        y = rim + 0.19 - 0.58 * t
        z = HCZ + RZ * (0.55 + 0.6 * min(1, t * 3)) + 0.02 * t
        for c in range(5):
            x = (c / 4 - 0.5) * (0.09 + 0.06 * t)
            fv.append([x, y, z + 0.015 * math.cos((c / 4 - 0.5) * math.pi)])
            fu.append((c / 4, t))
    for r_ in range(10):
        for c in range(4):
            i0 = r_ * 5 + c
            ff.append([i0, i0 + 1, i0 + 6, i0 + 5])
    make_obj("BorkFlap", np.array(fv), ff, [fu[i] for f in ff for i in f], np.array([flapw(p) for p in fv]), [mat("felt_white", double=True)])

# bıyık: ince tüp tellerden
hair_m = plain("hair", (0.04, 0.028, 0.02), 0.65)
mouth_y = 1.609
mf = head_verts[np.abs(head_verts[:, 1] - 1.618) < 0.006][:, 2].min()
mv, mfaces, muv = [], [], []
rs = np.random.default_rng(3)
for side in (-1, 1):
    for strand in range(9):
        jy, jz = rs.normal(0, 0.003), rs.normal(0, 0.002)
        pts = []
        for k in range(7):
            t = k / 6
            x = side * (0.003 + 0.052 * t)
            y = mouth_y + 0.011 - 0.034 * t ** 1.8 + jy
            z = mf + 0.002 + 0.03 * t ** 1.5 + jz
            pts.append(np.array([x, y, z]))
        for k, p in enumerate(pts):
            r = 0.0045 * (1 - k / 7) + 0.0006
            base = len(mv)
            for q in range(5):
                ang = q / 5 * 2 * math.pi
                mv.append(p + np.array([0, math.cos(ang) * r, math.sin(ang) * r]))
            if k > 0:
                for q in range(5):
                    a0 = base - 5 + q; a1 = base - 5 + (q + 1) % 5
                    mfaces.append([a0, a1, a1 + 5, a0 + 5]); muv += [(0, 0), (1, 0), (1, 1), (0, 1)]
w = np.zeros((len(mv), len(BONES))); w[:, BI["head"]] = 1
make_obj("Moustache", np.array(mv), mfaces, muv, w, [hair_m])
if BEARD:
    # sakal: çene ve yanaklara oturan, aşağı doğru uzayan katman
    def beard_pred(f):
        p = fverts(f).mean(0)
        if p[1] < NECK_Y - 0.02 or p[1] > mouth_y + 0.022 or p[2] > HCZ - 0.005:
            return False
        if abs(p[0]) < 0.024 and p[1] > mouth_y - 0.018:
            return False                      # dudaklar açık kalsın
        if abs(p[0]) > 0.075 and p[1] > mouth_y - 0.005:
            return False
        return fbones(f) <= {"head", "chest"}
    shell("Beard", beard_pred, 0.007, mat("beard"), su=4, sv=2,
          extra=lambda p, o: o + 0.03 * float(np.clip((mouth_y - 0.02 - p[1]) / 0.06, 0, 1)) * float(np.clip(1 - abs(p[0]) / 0.09, 0, 1)),
          smooth=(10, lambda p: 1.0))

# ------------------------------------------------------------------ dışa aktar
bpy.ops.object.select_all(action="SELECT")
for img in bpy.data.images:          # mobil: dokular küçük, normal haritalar daha küçük
    if img.size[0] == 0:
        continue
    tgt = 1024 if img.name.startswith("skin_albedo") else 512
    if "normal" in img.name and not img.name.startswith("skin"):
        tgt = 512
    if img.size[0] > tgt:
        img.scale(tgt, tgt)
GDIR = "/home/claude/historical-war/assets/models/soldiers"
bpy.ops.export_scene.gltf(filepath=os.path.join(GDIR, VARIANT + ".gltf"), export_format="GLTF_SEPARATE",
                          export_texture_dir="tex", use_selection=True, export_skins=True,
                          export_animations=False, export_apply=False, export_image_format="JPEG",
                          export_jpeg_quality=88)
bpy.ops.wm.save_as_mainfile(filepath=OUT.replace(".glb", ".blend"))
tri = sum(len(o.data.polygons) * 2 for o in scene.objects if o.type == "MESH")
print("OK", OUT, "~tris", tri, "pivots", {k: np.round(v, 3).tolist() for k, v in PIV.items() if k in BONES})
