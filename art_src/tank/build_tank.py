"""Builds Bubbles' tank: art_src/tank/tank.blend and game/art/models/tank/tank.glb.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art_src/tank/build_tank.py

A striped stand ("Stand") and, under the empty "Bowl" at the glass's centre, the gravel,
weed, water, water surface and glass. The game shakes "Bowl" on a hit, gives "Water" its
shader and "Glass" and "Surface" their see-through materials. Radius 0.8, centre 1.15 up.
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from common import g, mat, ball, tube, join, save, faceted

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
R = 0.8
CENTRE = 0.35 + R
LEVEL = R * 0.5  # the water line above the centre


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    grey, yellow, dark = mat("StandGrey", (0.36, 0.38, 0.44)), mat("StandYellow", (0.98, 0.76, 0.2)), mat("StandTop", (0.28, 0.29, 0.34))
    stand = [tube(grey, 0.78, 0.32, (0, 0.16, 0)), tube(yellow, 0.8, 0.1, (0, 0.22, 0)), tube(dark, 0.62, 0.08, (0, 0.36, 0))]
    join(stand, "Stand")
    bowl = bpy.data.objects.new("Bowl", None)
    bowl.location = g(0, CENTRE, 0)
    bpy.context.scene.collection.objects.link(bowl)
    parts = []
    gravel = ball(mat("Gravel", (0.93, 0.84, 0.62)), R * 0.75, (0, CENTRE - R * 0.78, 0), (1, 0.3, 1), seg=12, rings=4)
    gravel.name = "Gravel"
    parts.append(gravel)
    weed = mat("Weed", (0.3, 0.72, 0.32))
    blades = []
    angles = [(-12, 15), (8, -18), (14, 6), (-6, 12), (10, -9), (-15, -14), (5, 17), (-9, -6), (12, 10)]
    for k, at in enumerate([(-0.35, -0.55, -0.2), (0.38, -0.55, 0.18), (0.05, -0.55, -0.4)]):
        for i in range(3):
            bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.035, depth=0.3,
				location=g(at[0] + i * 0.05 - 0.05, CENTRE + at[1] + 0.12, at[2]))
            o = bpy.context.object
            rx, rz = angles[k * 3 + i]
            o.rotation_euler = (math.radians(rx), math.radians(rz), 0)
            blades.append(faceted(o, weed))
    parts.append(join(blades, "Weeds"))
    water = ball(mat("Water", (0.4, 0.75, 1.0), alpha=0.5), R * 0.95, (0, CENTRE, 0), seg=24, rings=16)
    water.name = "Water"
    parts.append(water)
    surface_r = math.sqrt((R * 0.95) ** 2 - LEVEL ** 2)
    surface = tube(mat("Surface", (0.7, 0.95, 1.0), rough=0.05, alpha=0.18), surface_r, 0.01, (0, CENTRE + LEVEL, 0), seg=24)
    surface.name = "Surface"
    parts.append(surface)
    glass_m = mat("Glass", (0.85, 0.96, 1.0), rough=0.04, alpha=0.16)
    globe = ball(glass_m, R, (0, CENTRE, 0), seg=24, rings=16)
    bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=6, major_radius=R * 0.585, minor_radius=R * 0.035,
		location=g(0, CENTRE + R * 0.8, 0))
    lip = faceted(bpy.context.object, glass_m)
    parts.append(join([globe, lip], "Glass"))
    for o in parts:
        o.parent = bowl
        o.matrix_parent_inverse = bowl.matrix_world.inverted()
    save(os.path.join(ROOT, "art_src", "tank", "tank.blend"), os.path.join(ROOT, "game", "art", "models", "tank", "tank.glb"))


main()
