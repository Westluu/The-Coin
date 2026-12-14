"""Shared helpers for the tank and Bubbles builds. Coordinates are given in Godot's frame
(Y up, -Z forward) and turned into Blender's (Z up) by g()."""
import math
import bpy

_materials = {}


def g(x, y, z):
    """A Godot position as a Blender one."""
    return (x, -z, y)


def linear(c):
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c)


def mat(name, color, rough=0.8, metallic=0.0, alpha=1.0):
    if name not in _materials:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        bsdf = m.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = (*linear(color), 1.0)
        bsdf.inputs["Roughness"].default_value = rough
        bsdf.inputs["Metallic"].default_value = metallic
        if alpha < 1.0:
            bsdf.inputs["Alpha"].default_value = alpha
            m.blend_method = "BLEND"
        m.diffuse_color = (*linear(color), alpha)
        _materials[name] = m
    return _materials[name]


def faceted(o, material):
    o.data.materials.append(material)
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def ball(material, r, at, scale=(1, 1, 1), seg=10, rings=6):
    """A ball at Godot position `at`, scaled along Godot's x, y, z."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=rings, radius=r, location=g(*at))
    o = bpy.context.object
    o.scale = (scale[0], scale[2], scale[1])
    return faceted(o, material)


def tube(material, r, h, at, seg=16):
    """An upright cylinder (Godot Y) centred at Godot `at`."""
    bpy.ops.mesh.primitive_cylinder_add(vertices=seg, radius=r, depth=h, location=g(*at))
    return faceted(bpy.context.object, material)


def join(objs, name, origin=None):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    o.data.name = name
    if origin is not None:
        bpy.context.scene.cursor.location = g(*origin)
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return o


def save(blend, glb):
    import os
    os.makedirs(os.path.dirname(glb), exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", blend, "and", glb)
