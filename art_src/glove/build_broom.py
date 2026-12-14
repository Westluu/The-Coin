"""Builds the push broom: art_src/glove/broom.blend and game/art/models/glove/broom.glb.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art_src/glove/build_broom.py

The origin is the middle of the head, on the floor. The head lies along X, 1 unit wide, so
the game scales it to the broom's width. The broom pushes toward +Y (Godot's -Z, away from
the camera when unturned); the handle rises behind it to the grip, which is where the
glove holds it. Blender is Z up; the glTF export turns it to Godot's Y up.
"""
import math
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND = os.path.join(ROOT, "art_src", "glove", "broom.blend")
GLB = os.path.join(ROOT, "game", "art", "models", "glove", "broom.glb")

GRIP = (0.0, -0.85, 1.25)  # Godot (0, 1.25, 0.85): behind the head and up

WOOD = (0.86, 0.52, 0.22)
WOOD_DARK = (0.55, 0.32, 0.14)
BRISTLE = (0.95, 0.78, 0.30)
BAND = (0.80, 0.20, 0.18)


def linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


_materials = {}


def mat(name, color, rough=0.85):
    if name not in _materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*linear(color), 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        m.diffuse_color = (*linear(color), 1.0)
        _materials[name] = m
    return _materials[name]


def finish(obj, material):
    obj.data.materials.append(material)
    return obj


def box(material, size, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    return finish(o, material)


def cylinder(material, r, depth, loc, rot=(0, 0, 0), verts=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, material)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    wood, dark, bristle, band = mat("Wood", WOOD), mat("WoodDark", WOOD_DARK), mat("Bristle", BRISTLE, 0.95), mat("Band", BAND)
    parts = []
    # The head: a wooden block with a red band, and a row of bristle tufts under it.
    parts.append(box(wood, (1.0, 0.18, 0.12), (0, 0, 0.16)))
    parts.append(box(band, (1.02, 0.19, 0.035), (0, 0, 0.19)))
    tufts = 9
    for i in range(tufts):
        x = -0.45 + i * 0.9 / (tufts - 1)
        parts.append(box(bristle, (0.085, 0.16, 0.12), (x, 0.01, 0.06), rot=(0.12, 0, 0)))
    # The handle from the head's top to just past the grip.
    top = (0.0, -0.02, 0.2)
    dx, dy, dz = GRIP[0] - top[0], GRIP[1] - top[1], GRIP[2] - top[2]
    length = math.sqrt(dx * dx + dy * dy + dz * dz) + 0.25
    mid = (top[0] + dx * 0.5 * length / (length - 0.25), top[1] + dy * 0.5 * length / (length - 0.25),
           top[2] + dz * 0.5 * length / (length - 0.25))
    tilt = math.atan2(-dy, dz)  # lean back from upright toward -Y
    parts.append(cylinder(wood, 0.045, length, mid, rot=(tilt, 0, 0)))
    parts.append(cylinder(dark, 0.06, 0.08, top, rot=(tilt, 0, 0)))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    broom = bpy.context.object
    broom.name = "Broom"
    broom.data.name = "Broom"
    os.makedirs(os.path.dirname(GLB), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", BLEND, "and", GLB)


main()
