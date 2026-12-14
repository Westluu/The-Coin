"""Builds Bubbles, the smug goldfish: art_src/tank/bubbles.blend and
game/art/models/tank/bubbles.glb.

    /Applications/Blender.app/Contents/MacOS/Blender -b -P art_src/tank/build_bubbles.py

A chunky orange fish with big eyes, facing Godot's +X. Two objects: "Body", and "Tail" with
its origin at the tail joint so the game can wag it. Made at the size the tank shows him.
"""
import math
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
import bpy
from common import g, mat, ball, join, save

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
S = 1.1  # the fish's overall size


def p(x, y, z):
    return (x * S, y * S, z * S)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    orange, fin = mat("Orange", (1.0, 0.5, 0.12)), mat("Fin", (1.0, 0.36, 0.1))
    belly_m, white = mat("Belly", (1.0, 0.78, 0.45)), mat("White", (1, 1, 1), rough=0.4)
    pupil_m, mouth_m = mat("Pupil", (0.08, 0.08, 0.12), rough=0.3), mat("Mouth", (0.55, 0.12, 0.1))
    body = [ball(orange, 0.2 * S, p(0, 0, 0), (1.25, 1.0, 0.85))]
    body.append(ball(belly_m, 0.15 * S, p(0.03, -0.07, 0), (1.3, 0.8, 0.95), seg=8, rings=5))
    top = ball(fin, 0.12 * S, p(-0.04, 0.2, 0), (1.4, 0.9, 0.25), seg=6, rings=4)
    top.rotation_euler = (0, math.radians(20), 0)  # Godot's -20 deg about Z is +20 about Blender's Y (Z_g = -Y_b)
    body.append(top)
    for side in (-1.0, 1.0):
        body.append(ball(fin, 0.07 * S, p(0.0, -0.09, side * 0.16), (1.3, 0.4, 0.9), seg=6, rings=4))
        body.append(ball(white, 0.085 * S, p(0.14, 0.06, side * 0.11)))
        body.append(ball(pupil_m, 0.045 * S, p(0.185, 0.065, side * 0.14), seg=8, rings=4))
        body.append(ball(white, 0.015 * S, p(0.215, 0.085, side * 0.145), seg=4, rings=3))
    bpy.ops.mesh.primitive_cube_add(size=1, location=g(*p(0.25, -0.03, 0)))
    m = bpy.context.object
    m.scale = (0.02 * S, 0.07 * S, 0.025 * S)
    m.data.materials.append(mouth_m)
    body.append(m)
    join(body, "Body")
    lobes = []
    for up in (-1.0, 1.0):
        lobe = ball(fin, 0.12 * S, p(-0.32, 0.01 + up * 0.07, 0), (1.2, 0.6, 0.2), seg=6, rings=4)
        lobe.rotation_euler = (0, math.radians(-up * 30.0), 0)
        lobes.append(lobe)
    join(lobes, "Tail", origin=p(-0.22, 0.01, 0))
    save(os.path.join(ROOT, "art_src", "tank", "bubbles.blend"), os.path.join(ROOT, "game", "art", "models", "tank", "bubbles.glb"))


main()
