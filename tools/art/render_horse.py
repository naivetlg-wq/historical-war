import bpy, math, sys
from mathutils import Vector
bpy.ops.wm.open_mainfile(filepath="/home/claude/hwart/out/horse.blend")
sc = bpy.context.scene
sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.cycles.device = "CPU"
sc.render.resolution_x = 640; sc.render.resolution_y = 420
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.62, 0.66, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN")); sun.data.energy = 3.5
sun.rotation_euler = (math.radians(50), 0, math.radians(35)); sc.collection.objects.link(sun)
for o in sc.objects:
    if o.type == "MESH":
        for m in o.data.materials:
            pass
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
views = [((4.2, -0.6, 1.3), (0, -0.1, 1.05)), ((2.6, -3.4, 1.9), (0, -0.2, 1.1))]
for i, (p, t) in enumerate(views):
    cam.location = p
    d = Vector(t) - Vector(p); cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = "/tmp/horse_%d.png" % i
    bpy.ops.render.render(write_still=True)
