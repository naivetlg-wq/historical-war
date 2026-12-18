"""MakeHuman (CC0) taban gövdesini okuyup Historical War'un 11 kemikli iskeletine uyarlar."""
import json, os
import numpy as np

MH = "/home/claude/makehumancommunity/makehuman/makehuman/data"

BONE_MAP = {
    "hips": ["root", "spine05", "pelvis.L", "pelvis.R"],
    "spine": ["spine04", "spine03"],
    "chest": ["spine02", "spine01", "breast.L", "breast.R", "clavicle.L", "clavicle.R", "shoulder01.L", "shoulder01.R"],
}
OUR_BONES = ["hips", "spine", "chest", "head", "arm_r", "forearm_r", "arm_l", "forearm_l", "leg_r", "shin_r", "leg_l", "shin_l"]
PARENT = {"hips": None, "spine": "hips", "chest": "spine", "head": "chest", "arm_r": "chest", "forearm_r": "arm_r",
          "arm_l": "chest", "forearm_l": "arm_l", "leg_r": "hips", "shin_r": "leg_r", "leg_l": "hips", "shin_l": "leg_l"}


def map_bone(name):
    for k, v in BONE_MAP.items():
        if name in v:
            return k
    side = None
    if name.endswith(".R"):
        side = "_r"   # MakeHuman .R = karakterin sağı
    elif name.endswith(".L"):
        side = "_l"
    base = name.split(".")[0]
    if side:
        if base.startswith("upperarm"):
            return "arm" + side
        if base.startswith(("lowerarm", "wrist", "finger", "metacarpal")):
            return "forearm" + side
        if base.startswith("upperleg"):
            return "leg" + side
        if base.startswith(("lowerleg", "foot", "toe")):
            return "shin" + side
        return "head"
    return "head"   # boyun, baş, çene, dil, yüz kasları


def load_obj():
    vs, vts, faces = [], [], []
    group = None
    with open(os.path.join(MH, "3dobjs/base.obj")) as f:
        for line in f:
            if line.startswith("v "):
                vs.append([float(x) for x in line.split()[1:4]])
            elif line.startswith("vt "):
                vts.append([float(x) for x in line.split()[1:3]])
            elif line.startswith("g "):
                group = line.split()[1]
            elif line.startswith("f "):
                idx = [p.split("/") for p in line.split()[1:]]
                faces.append(([int(p[0]) - 1 for p in idx], [int(p[1]) - 1 for p in idx], group))
    return np.array(vs, np.float64), np.array(vts, np.float64), faces


def apply_target(v, path, w):
    with open(os.path.join(MH, "targets", path)) as f:
        for line in f:
            if not line.strip() or line[0] == "#":
                continue
            p = line.split()
            v[int(p[0])] += w * np.array([float(p[1]), float(p[2]), float(p[3])])


def build(muscle=0.65, weight=0.5, eth=None):
    v, vt, faces = load_obj()
    eth = eth or {"caucasian": 1.0}
    for k, w_ in eth.items():
        apply_target(v, "macrodetails/%s-male-young.target" % k, w_)
    apply_target(v, "macrodetails/universal-male-young-maxmuscle-averageweight.target", muscle)
    apply_target(v, "macrodetails/universal-male-young-averagemuscle-averageweight.target", 1.0 - muscle)
    if weight > 0.5:
        apply_target(v, "macrodetails/universal-male-young-averagemuscle-maxweight.target", (weight - 0.5) * 0.6)

    v = curl_fingers(v)
    skel = json.load(open(os.path.join(MH, "rigs/default.mhskel")))
    J = {k: v[idx].mean(axis=0) for k, idx in skel["joints"].items()}
    def head(b):
        return J[skel["bones"][b]["head"]]

    # MakeHuman: Y yukarı, birim desimetre, yüz +Z. Godot karakteri -Z'ye bakar -> Y etrafında 180°.
    def conv(p):
        p = np.asarray(p) * 0.1
        return np.stack([-p[..., 0], p[..., 1], -p[..., 2]], axis=-1)

    piv = {
        "hips": (head("upperleg01.L") + head("upperleg01.R")) / 2,
        "leg_r": head("upperleg01.R"), "leg_l": head("upperleg01.L"),
        "shin_r": head("lowerleg01.R"), "shin_l": head("lowerleg01.L"),
        "arm_r": head("upperarm01.R"), "arm_l": head("upperarm01.L"),
        "forearm_r": head("lowerarm01.R"), "forearm_l": head("lowerarm01.L"),
        "head": head("neck01"),
        "wrist_r": head("wrist.R"), "wrist_l": head("wrist.L"),
        "ankle_r": head("foot.R"), "ankle_l": head("foot.L"),
    }
    piv["spine"] = piv["hips"] + np.array([0, 0.2, 0])
    piv["chest"] = (piv["arm_r"] + piv["arm_l"]) / 2
    vv = conv(v)
    piv = {k: conv(p) for k, p in piv.items()}
    floor = vv[:, 1][[i for f in faces if f[2] == "body" for i in f[0]]].min()
    s = 0.95 / (piv["hips"][1] - floor)          # kalça yüksekliği 0.95 m (oyun kodu ile aynı)
    off = np.array([0, -floor, 0])
    vv = (vv + off) * s
    piv = {k: (p + off) * s for k, p in piv.items()}
    piv["hips"][0] = 0.0
    piv["hips"][2] = 0.0

    nv = len(v)
    W = np.zeros((nv, len(OUR_BONES)))
    wd = json.load(open(os.path.join(MH, "rigs/default_weights.mhw")))["weights"]
    for bname, lst in wd.items():
        ob = OUR_BONES.index(map_bone(bname))
        for vi, w in lst:
            W[vi, ob] += w
    sw = W.sum(1, keepdims=True)
    W = np.where(sw > 0, W / np.maximum(sw, 1e-9), 0)
    W[sw[:, 0] == 0, 0] = 1.0
    return dict(v=vv, vt=vt, faces=faces, piv=piv, W=W, scale=s)


if __name__ == "__main__":
    b = build()
    print({k: np.round(p, 3).tolist() for k, p in b["piv"].items()})
    body = [f for f in b["faces"] if f[2] == "body"]
    print("body faces", len(body), "height", b["v"][:, 1].max())


def _rot_to(a, b):
    """a yönünü b yönüne çeviren 3x3 dönüş matrisi."""
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b)
    v = np.cross(a, b); c = float(np.dot(a, b))
    if np.linalg.norm(v) < 1e-8:
        return np.eye(3)
    vx = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + vx + vx @ vx * (1 / (1 + c))


def straighten(b):
    """A-pozundan oyunun dinlenme pozuna: kollar ve bacaklar dümdüz aşağı."""
    v, W, piv = b["v"], b["W"], b["piv"]
    down = np.array([0, -1.0, 0])
    M = {n: (np.eye(3), np.zeros(3)) for n in OUR_BONES}  # world: x' = R x + t
    def chain(top, low, p_top, p_low, p_end):
        R1 = _rot_to(piv[p_low] - piv[p_top], down)
        t1 = piv[p_top] - R1 @ piv[p_top]
        M[top] = (R1, t1)
        low_new = R1 @ piv[p_low] + t1
        end_new = R1 @ piv[p_end] + t1
        R2 = _rot_to(end_new - low_new, down)
        R = R2 @ R1
        t = R2 @ t1 + low_new - R2 @ low_new
        M[low] = (R, t)
        piv[p_low] = low_new
        piv[p_end] = R @ piv[p_end] + t
    for s in ("r", "l"):
        chain("arm_" + s, "forearm_" + s, "arm_" + s, "forearm_" + s, "wrist_" + s)
        chain("leg_" + s, "shin_" + s, "leg_" + s, "shin_" + s, "ankle_" + s)
    out = np.zeros_like(v)
    for i, n in enumerate(OUR_BONES):
        R, t = M[n]
        out += W[:, i:i + 1] * (v @ R.T + t)
    b["v"] = out
    # zemin tekrar 0'a
    body_idx = sorted({i for f in b["faces"] if f[2] == "body" for i in f[0]})
    fl = out[body_idx, 1].min()
    b["v"][:, 1] -= fl
    for k in piv:
        piv[k] = piv[k] - np.array([0, fl, 0])
    return b


def curl_fingers(v, amount=1.25):
    """Parmakları avuca doğru büker (yumruk). MakeHuman koordinatlarında, kemik ağırlıklarıyla."""
    skel = json.load(open(os.path.join(MH, "rigs/default.mhskel")))
    wd = json.load(open(os.path.join(MH, "rigs/default_weights.mhw")))["weights"]
    J = {k: v[idx].mean(axis=0) for k, idx in skel["joints"].items()}
    head = lambda b: J[skel["bones"][b]["head"]]
    tail = lambda b: J[skel["bones"][b]["tail"]]
    out = v.copy()
    for side in ("L", "R"):
        across = head("finger5-1.%s" % side) - head("finger2-1.%s" % side)
        across /= np.linalg.norm(across)
        thumb_base = head("finger1-1.%s" % side)
        for f in (2, 3, 4, 5):
            chain = ["finger%d-%d.%s" % (f, k, side) for k in (1, 2, 3)]
            tip = tail(chain[-1])
            # avuca doğru bükülen yön: parmak ucu başparmak köküne yaklaşmalı
            sign = 1.0
            best = None
            for sg in (1.0, -1.0):
                R = _axis_rot(across, sg * amount)
                p = head(chain[0]); t2 = R @ (tip - p) + p
                d = np.linalg.norm(t2 - thumb_base)
                if best is None or d < best:
                    best, sign = d, sg
            # her eklem kendi alt zincirini döndürür (sonraki eklem noktaları da döner)
            pivs = [head(b).copy() for b in chain]
            for k, b in enumerate(chain):
                piv = pivs[k]
                R = _axis_rot(across, sign * amount * (0.9 if k == 0 else 1.0))
                for bb in chain[k:]:
                    for vi, w in wd.get(bb, []):
                        out[vi] = out[vi] + w * ((R @ (out[vi] - piv) + piv) - out[vi])
                for m in range(k + 1, len(chain)):
                    pivs[m] = R @ (pivs[m] - piv) + piv
        # başparmak hafifçe içeri
        for b in ("finger1-2.%s" % side, "finger1-3.%s" % side):
            piv = head(b)
            R = _axis_rot(across, 0.5)
            for vi, w in wd.get(b, []):
                out[vi] = out[vi] + w * ((R @ (out[vi] - piv) + piv) - out[vi])
    return out


def _axis_rot(axis, ang):
    a = axis / np.linalg.norm(axis)
    K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(ang) * K + (1 - np.cos(ang)) * K @ K
