"""Historical War – ücretsiz kaynak indirici (Pixabay ses/müzik + Poly Haven CC0 doku/model/HDRI).
Çalıştır: python3 fetch_assets.py <hedef_klasör>"""
import json, os, sys, time, urllib.request

DST = sys.argv[1] if len(sys.argv) > 1 else "raw_assets"
HERE = os.path.dirname(os.path.abspath(__file__))
UA = {"User-Agent": "Mozilla/5.0 (HistoricalWar asset fetch)"}

TEXTURES = ["forest_ground_04", "sparse_grass", "aerial_grass_rock", "brown_mud_leaves_01", "muddy_tracks",
            "dry_ground_rocks", "rocky_terrain_02", "aerial_sand", "snow_02", "withered_grass", "gravel_road",
            "rocks_ground_02", "castle_brick_01", "defense_wall", "medieval_wall_01", "rock_wall_08", "raw_plank_wall",
            "red_sand", "leafy_grass", "stony_dirt_path"]
MODELS = ["fir_tree_01", "pine_tree_01", "tree_small_02", "dead_tree_trunk", "dead_tree_trunk_02", "shrub_01",
          "shrub_02", "shrub_04", "fern_02", "grass_medium_01", "grass_medium_02", "boulder_01", "rock_moss_set_01",
          "namaqualand_boulder_02", "rock_07", "tree_stump_01", "cannon_01", "wooden_barrels_01", "wooden_crate_01",
          "Barrel_01", "pine_sapling_medium", "fir_sapling_medium", "island_tree_02", "quiver_tree_01"]
HDRIS = ["kloofendal_48d_partly_cloudy_puresky", "syferfontein_1d_clear_puresky", "kloofendal_overcast_puresky",
         "spruit_sunrise", "golden_bay"]


def get(url, path, tries=4):
    if os.path.exists(path) and os.path.getsize(path) > 0:
        return True
    os.makedirs(os.path.dirname(path), exist_ok=True)
    for t in range(tries):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=120) as r, open(path + ".part", "wb") as f:
                f.write(r.read())
            os.replace(path + ".part", path)
            return True
        except Exception as e:
            print("  retry", t, url, e)
            time.sleep(3 + t * 3)
    print("FAILED", url)
    return False


def api(path):
    req = urllib.request.Request("https://api.polyhaven.com/" + path, headers=UA)
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read())


ok = fail = 0
for rel, url in json.load(open(os.path.join(HERE, "audio_urls.json"))):
    if get(url, os.path.join(DST, "audio", rel)):
        ok += 1
    else:
        fail += 1

for t in TEXTURES:
    try:
        f = api("files/" + t)
        for key, kind in (("Diffuse", "diff"), ("nor_gl", "nor"), ("arm", "arm"), ("Rough", "rough")):
            if key in f and "1k" in f[key]:
                fmt = "jpg" if "jpg" in f[key]["1k"] else list(f[key]["1k"].keys())[0]
                url = f[key]["1k"][fmt]["url"]
                if get(url, os.path.join(DST, "textures", t, f"{t}_{kind}_1k.{fmt}")):
                    ok += 1
                else:
                    fail += 1
    except Exception as e:
        print("TEX FAIL", t, e); fail += 1

for m in MODELS:
    try:
        f = api("files/" + m)
        g = f["gltf"]["1k"]["gltf"]
        base = os.path.join(DST, "models", m)
        get(g["url"], os.path.join(base, os.path.basename(g["url"])))
        for rel, inc in g.get("include", {}).items():
            get(inc["url"], os.path.join(base, rel))
        ok += 1
    except Exception as e:
        print("MODEL FAIL", m, e); fail += 1

for h in HDRIS:
    try:
        f = api("files/" + h)
        url = f["hdri"]["2k"]["hdr"]["url"]
        if get(url, os.path.join(DST, "hdri", h + "_2k.hdr")):
            ok += 1
    except Exception as e:
        print("HDRI FAIL", h, e); fail += 1

print("DONE ok=%d fail=%d" % (ok, fail))
