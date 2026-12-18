"""Poly Haven CC0 modellerini mobil için hafifletir: dokular 512px, gerekirse üçgen azaltma, tek GLB."""
import bpy, os, glob, sys
SRC = "/home/claude/raw/HW_kaynaklar/models"
DST = "/home/claude/historical-war/assets/models/props"
os.makedirs(DST, exist_ok=True)
MAX_TRIS = 6000
for d in sorted(glob.glob(SRC + "/*")):
    name = os.path.basename(d)
    g = glob.glob(d + "/*.gltf")
    if not g:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=g[0])
    for img in bpy.data.images:
        if img.size[0] > 512:
            img.scale(512, 512)
    tris = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            t = sum(len(p.vertices) - 2 for p in o.data.polygons)
            tris += t
    for o in bpy.data.objects:
        if o.type == "MESH" and tris > MAX_TRIS:
            m = o.modifiers.new("dec", "DECIMATE")
            m.ratio = MAX_TRIS / tris
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier="dec")
    out = os.path.join(DST, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85)
    nt = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH")
    print("PROP", name, "tris", tris, "->", nt, "MB", round(os.path.getsize(out) / 1e6, 2))
