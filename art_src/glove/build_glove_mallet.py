"""Builds the glove and mallet: art_src/glove/glove_mallet.blend and game/art/models/glove/glove_mallet.glb.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art_src/glove/build_glove_mallet.py

The pose is the moment of impact (bottom left of prototypes/art-pass/art_src/mallet.png): the barrel
head stands on the ground, the handle runs along -X from the grip, and the fist holds it with the back
of the hand toward the camera and the red cuff on top. The origin is the grip, the pivot of the swing.
Blender is Z up and the camera looks from -Y; in Godot that is Y up, camera at +Z. Edit the .blend by
hand from here on if you like; this script is the starting point, not the only source.
"""
import math
import os
import bpy
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND = os.path.join(ROOT, "art_src", "glove", "glove_mallet.blend")
GLB = os.path.join(ROOT, "game", "art", "models", "glove", "glove_mallet.glb")

HANDLE_LENGTH = 1.6   # grip to the middle of the head
HEAD_RADIUS = 0.42
HEAD_LENGTH = 0.8     # along its axis, which stands upright at impact
GLOVE_SCALE = 1.45

WOOD = (0.86, 0.52, 0.22)
WOOD_LIGHT = (0.96, 0.70, 0.38)
WOOD_DARK = (0.62, 0.36, 0.16)
METAL = (0.62, 0.62, 0.64)
RIVET = (0.86, 0.86, 0.88)
GLOVE = (0.97, 0.95, 0.90)
CUFF = (0.80, 0.20, 0.18)
STITCH = (0.33, 0.20, 0.18)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


_materials = {}


def linear(c):
    """Colours above are picked as on screen (sRGB); glTF and Blender store linear colour."""
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def mat(name, color, metallic=0.0, rough=0.8):
    color = linear(color)
    if name not in _materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = rough
        m.diffuse_color = (*color, 1.0)  # what Blender's solid view shows
        _materials[name] = m
    return _materials[name]


def finish(obj, material, flat=True):
    obj.data.materials.append(material)
    for p in obj.data.polygons:
        p.use_smooth = not flat
    return obj


def cylinder(material, r, depth, loc, rot=(0, 0, 0), verts=12, flat=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, material, flat)


def ball(material, r, loc, scale=(1, 1, 1), seg=10, rings=7, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    return finish(o, material, flat=False)


def torus(material, major, minor, loc, rot=(0, 0, 0), scale=(1, 1, 1), seg=14, ring=7):
    bpy.ops.mesh.primitive_torus_add(major_segments=seg, minor_segments=ring, major_radius=major,
                                     minor_radius=minor, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = scale
    return finish(o, material, flat=False)


def box(material, size, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    return finish(o, material)


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    o.data.name = name
    return o


def build_mallet():
    parts = []
    hx = -HANDLE_LENGTH
    wood, light, dark = mat("Wood", WOOD), mat("WoodEnd", WOOD_LIGHT), mat("WoodGrain", WOOD_DARK)
    metal, rivet = mat("Band", METAL, 0.6, 0.45), mat("Rivet", RIVET, 0.8, 0.3)
    # The barrel head: wood, a lighter end grain on both faces, two riveted iron bands.
    parts.append(cylinder(wood, HEAD_RADIUS, HEAD_LENGTH, (hx, 0, 0)))
    parts.append(cylinder(light, HEAD_RADIUS * 0.82, HEAD_LENGTH + 0.02, (hx, 0, 0)))
    parts.append(cylinder(dark, HEAD_RADIUS * 0.45, HEAD_LENGTH + 0.03, (hx, 0, 0), verts=10))
    parts.append(cylinder(light, HEAD_RADIUS * 0.3, HEAD_LENGTH + 0.04, (hx, 0, 0), verts=10))
    for z in (-0.24, 0.24):
        parts.append(cylinder(metal, HEAD_RADIUS + 0.035, 0.12, (hx, 0, z)))
        for i in range(8):
            a = i / 8 * math.tau + math.pi / 8
            at = (hx + math.cos(a) * (HEAD_RADIUS + 0.04), math.sin(a) * (HEAD_RADIUS + 0.04), z)
            parts.append(ball(rivet, 0.028, at, seg=6, rings=4))
    # The handle: from inside the head to just past the fist, with a lighter end.
    start, end = hx + HEAD_RADIUS * 0.9, 0.42
    parts.append(cylinder(wood, 0.09, end - start, ((start + end) / 2, 0, 0), rot=(0, math.pi / 2, 0), verts=10))
    parts.append(cylinder(light, 0.075, 0.02, (end + 0.005, 0, 0), rot=(0, math.pi / 2, 0), verts=10))
    return join(parts, "Mallet")


def build_glove():
    g = GLOVE_SCALE
    white, cuff, stitch = mat("Glove", GLOVE, rough=0.9), mat("Cuff", CUFF, rough=0.9), mat("Stitch", STITCH)
    parts = []
    # Back of the hand above the handle, facing the camera (-Y) and up.
    parts.append(ball(white, 1.0, (0.02 * g, 0.02 * g, 0.19 * g), scale=(0.27 * g, 0.19 * g, 0.22 * g)))
    # Four fingers curled around the handle, side by side along it. Their tops sink into the hand.
    for i, x in enumerate((-0.18, -0.06, 0.06, 0.18)):
        size = 0.92 if i == 0 else 1.0
        parts.append(torus(white, 0.135 * g * size, 0.072 * g * size, (x * g, -0.01 * g, 0.0),
                           rot=(0, math.pi / 2, 0), scale=(1.0, 1.05, 1.0)))
    # The thumb, wrapped over the back of the handle (mostly hidden from the camera).
    parts.append(ball(white, 1.0, (0.12 * g, 0.12 * g, 0.06 * g), scale=(0.17 * g, 0.08 * g, 0.08 * g),
                      rot=(0, 0, -0.35)))
    # The wrist and the red cuff on top.
    parts.append(cylinder(white, 0.17 * g, 0.16 * g, (0.04 * g, 0.03 * g, 0.38 * g), verts=12, flat=False))
    parts.append(torus(cuff, 0.17 * g, 0.075 * g, (0.04 * g, 0.03 * g, 0.47 * g), seg=16, ring=8))
    parts.append(cylinder(cuff, 0.17 * g, 0.1 * g, (0.04 * g, 0.03 * g, 0.47 * g), verts=16, flat=False))
    # Three stitch lines on the back of the hand.
    for x in (-0.09, 0.0, 0.09):
        parts.append(box(stitch, (0.02 * g, 0.03 * g, 0.1 * g), (x * g, -0.152 * g, 0.255 * g),
                         rot=(-0.45, 0, x * 0.8)))
    return join(parts, "Glove")


def main():
    reset()
    mallet = build_mallet()
    glove = build_glove()
    root = bpy.data.objects.new("GloveMallet", None)
    bpy.context.scene.collection.objects.link(root)
    mallet.parent = root
    glove.parent = root
    os.makedirs(os.path.dirname(GLB), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", BLEND, "and", GLB)


main()
