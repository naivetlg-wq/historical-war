import bpy, sys, math
from mathutils import Vector, Euler
args = sys.argv[sys.argv.index("--") + 1:]
blend, out = args[0], args[1]
pose = args[2] if len(args) > 2 else "rest"
bpy.ops.wm.open_mainfile(filepath=blend)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 48
sc.cycles.use_denoising = True
sc.cycles.device = "CPU"
sc.render.resolution_x, sc.render.resolution_y = 900, 1100
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes["Background"]
sky = w.node_tree.nodes.new("ShaderNodeTexSky")
w.node_tree.links.new(sky.outputs["Color"], bg.inputs["Color"])
bg.inputs["Strength"].default_value = 0.18
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
sun.data.energy = 3.2; sun.rotation_euler = Euler((math.radians(55), 0, math.radians(200)))
sc.collection.objects.link(sun)
bpy.ops.mesh.primitive_plane_add(size=20)
g = bpy.context.active_object
gm = bpy.data.materials.new("ground"); gm.use_nodes = True
gm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.18, 0.15, 0.11, 1)
g.data.materials.append(gm)
rig = bpy.data.objects["SipahiRig"]
if pose == "action":
    pb = rig.pose.bones
    for n, e in {"arm_r": (-1.2, 0, 0.3), "forearm_r": (-0.6, 0, 0), "leg_l": (-0.6, 0, 0), "shin_l": (0.9, 0, 0),
                 "leg_r": (0.4, 0, 0), "arm_l": (0.6, 0, -0.2), "spine": (0.15, 0, 0.2)}.items():
        pb[n].rotation_mode = "XYZ"; pb[n].rotation_euler = Euler(e)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 55
for name, pos in (("front", (1.5, 3.6, 1.3)), ("back", (-1.4, -3.6, 1.35))):
    cam.location = Vector(pos)
    d = Vector((0, 0, 0.95)) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = out.replace(".png", "_" + name + ".png")
    bpy.ops.render.render(write_still=True)
print("done")
