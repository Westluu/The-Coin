"""Builds the wandering bot: art_src/bots/wander_bot.blend and game/art/models/bots/wander_bot.glb.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art_src/bots/build_wander_bot.py

After the green bot in docs/art-concepts/b-lowpoly-3d-workshop.png: a boxy mossy-green body
with one big yellow eye, a pale dented tin lid on top (its own object, "Lid", which the game
knocks off on the first hit, leaving a dark open top), and two spring legs it hops on.
Copied from build_rusted_bot.py, so some material names still say rust. The origin is the middle of the floor under it.
It faces +Y in Blender, which is Godot's -Z (forward), so the game turns it with look_at.
About 0.8 tall. Blender is Z up; the glTF export turns it to Godot's Y up.
"""
import math
import os
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLEND = os.path.join(ROOT, "art_src", "bots", "wander_bot.blend")
GLB = os.path.join(ROOT, "game", "art", "models", "bots", "wander_bot.glb")

RUST = (0.45, 0.58, 0.30)
RUST_DARK = (0.26, 0.34, 0.18)
PANEL = (0.70, 0.66, 0.40)
METAL = (0.45, 0.45, 0.48)
TYRE = (0.12, 0.12, 0.14)
EYE = (1.0, 0.82, 0.22)
PUPIL = (0.10, 0.08, 0.06)


def linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


_materials = {}


def mat(name, color, metallic=0.0, rough=0.8, glow=0.0):
    if name not in _materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*linear(color), 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = rough
        if glow > 0.0:
            bsdf.inputs["Emission Color"].default_value = (*linear(color), 1.0)
            bsdf.inputs["Emission Strength"].default_value = glow
        m.diffuse_color = (*linear(color), 1.0)
        _materials[name] = m
    return _materials[name]


def finish(o, material):
    o.data.materials.append(material)
    return o


def box(material, size, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.object
    o.scale = size
    return finish(o, material)


def cylinder(material, r, depth, loc, rot=(0, 0, 0), verts=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    return finish(bpy.context.object, material)


def ball(material, r, loc):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=r, location=loc)
    return finish(bpy.context.object, material)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rust, dark, panel = mat("Rust", RUST, 0.3, 0.9), mat("RustDark", RUST_DARK, 0.3, 0.9), mat("Panel", PANEL, 0.2, 0.8)
    metal, tyre = mat("Metal", METAL, 0.7, 0.5), mat("Tyre", TYRE, 0.0, 0.95)
    eye, pupil = mat("Eye", EYE, 0.0, 0.3, glow=1.5), mat("Pupil", PUPIL)
    parts = []
    # Body: a box on wheels, with a lighter panel and rivets on the front.
    parts.append(box(rust, (0.56, 0.48, 0.5), (0, 0, 0.45)))
    parts.append(box(dark, (0.46, 0.38, 0.03), (0, 0, 0.71)))         # the open top, dark inside
    parts.append(box(panel, (0.3, 0.02, 0.16), (0.08, 0.245, 0.33)))   # a patch on the front
    for x, z in ((-0.22, 0.25), (0.22, 0.25), (-0.22, 0.64), (0.22, 0.64)):
        parts.append(ball(metal, 0.022, (x, 0.245, z)))
    # The eye: a dark rim, a yellow lens, a pupil.
    parts.append(cylinder(dark, 0.15, 0.08, (-0.08, 0.26, 0.5), rot=(math.pi / 2, 0, 0), verts=16))
    parts.append(cylinder(eye, 0.12, 0.09, (-0.08, 0.27, 0.5), rot=(math.pi / 2, 0, 0), verts=16))
    parts.append(cylinder(pupil, 0.05, 0.1, (-0.08, 0.28, 0.5), rot=(math.pi / 2, 0, 0), verts=12))
    # The back, which the camera sees most as bots roll at the tank: a grille and a
    # glowing lamp, so the back reads as a robot too.
    for k in range(3):
        parts.append(box(dark, (0.34, 0.02, 0.03), (0.0, -0.245, 0.30 + k * 0.07)))
    parts.append(cylinder(dark, 0.09, 0.05, (0.0, -0.25, 0.6), rot=(math.pi / 2, 0, 0), verts=14))
    parts.append(cylinder(eye, 0.07, 0.06, (0.0, -0.26, 0.6), rot=(math.pi / 2, 0, 0), verts=14))
    # Antenna.
    parts.append(cylinder(metal, 0.015, 0.22, (0.16, -0.05, 0.86)))
    parts.append(ball(dark, 0.045, (0.16, -0.05, 0.98)))
    # Spring legs: a coil of stacked rings and a flat foot on each side.
    for x in (-0.16, 0.16):
        for k in range(4):
            bpy.ops.mesh.primitive_torus_add(major_segments=10, minor_segments=4, major_radius=0.06,
                minor_radius=0.018, location=(x, 0.0, 0.05 + k * 0.045))
            parts.append(finish(bpy.context.object, metal))
        parts.append(box(tyre, (0.14, 0.18, 0.04), (x, 0.02, 0.02)))
    # Arms reaching forward with an open wrench at each end.
    for x in (-0.34, 0.34):
        parts.append(box(metal, (0.06, 0.32, 0.06), (x, 0.12, 0.5)))
        parts.append(box(metal, (0.06, 0.05, 0.14), (x, 0.3, 0.5)))
        parts.append(box(metal, (0.06, 0.08, 0.04), (x, 0.34, 0.56)))
        parts.append(box(metal, (0.06, 0.08, 0.04), (x, 0.34, 0.44)))
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    bot = bpy.context.object
    bot.name = "WanderBot"
    bot.data.name = "WanderBot"
    # The lid: a dented plate with a handle, its own object so the game can knock it off.
    lid_m = mat("Lid", (0.72, 0.70, 0.42), 0.5, 0.6)  # a pale tin lid: its absence shows
    lid_parts = [box(lid_m, (0.64, 0.56, 0.08), (0, 0, 0.76), rot=(0.06, -0.05, 0)),
                 box(metal, (0.16, 0.05, 0.05), (0, 0, 0.83))]
    bpy.ops.object.select_all(action="DESELECT")
    for o in lid_parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = lid_parts[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    lid = bpy.context.object
    lid.name = "Lid"
    lid.data.name = "Lid"
    os.makedirs(os.path.dirname(GLB), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=BLEND)
    bpy.ops.export_scene.gltf(filepath=GLB, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", BLEND, "and", GLB)


main()
