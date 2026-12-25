"""Builds the weapon and shield models and writes them to assets/ai/.

blender --background --factory-startup --python tools/export_models.py
tools/check.sh    # reimports them

Change shapes and colours here: the .obj and .mtl files are overwritten.
Models are built along Blender's +Y, which Godot reads as forward (-Z); Blender's Z is up.
Blades are 1.2 long and centred: the game stretches them to the weapon's reach.
"""

import glob
import math
import os
import re

import bmesh
import bpy

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

# As Godot shows them (sRGB): (colour, metallic, roughness).
COLOURS = {
    "steel": ((0.9, 0.92, 0.96), 0.0, 0.35),
    "iron": ((0.313304, 0.313304, 0.33183), 0.3, 0.5),
    "brass": ((0.735357, 0.634253, 0.34919), 0.5, 0.4),
    "leather": ((0.349190, 0.221, 0.152), 0.0, 0.7),
    "cord": ((0.128354, 0.142826, 0.220916), 0.0, 0.7),
    "wood": ((0.45, 0.293, 0.188), 0.0, 0.7),
}


def to_linear(value):
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def material(name):
    colour, metal, rough = COLOURS[name]
    made = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    made.use_nodes = True
    node = made.node_tree.nodes["Principled BSDF"]
    linear = (*map(to_linear, colour), 1)
    node.inputs["Base Color"].default_value = linear
    node.inputs["Metallic"].default_value = metal
    node.inputs["Roughness"].default_value = rough
    made.diffuse_color = linear
    return made


def loft(bm, rings, slot):
    verts = [[bm.verts.new(point) for point in ring] for ring in rings]
    faces = [bm.faces.new(verts[0]), bm.faces.new(verts[-1])]
    for a, b in zip(verts, verts[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            faces.append(bm.faces.new((a[i], a[j], b[j], b[i])))
    for face in faces:
        face.material_index = slot


def tube(bm, y0, y1, rx, rz, slot, sides=10):
    turns = [math.tau * i / sides for i in range(sides)]
    loft(bm, [[(rx * math.cos(a), y, rz * math.sin(a)) for a in turns] for y in (y0, y1)], slot)


def box(bm, x, y, size_x, size_y, size_z, slot):
    corners = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    loft(
        bm,
        [
            [(x + i * size_x / 2, end, k * size_z / 2) for i, k in corners]
            for end in (y - size_y / 2, y + size_y / 2)
        ],
        slot,
    )


def straight_blade(half, thick, shoulder, point):
    def fill(bm):
        stations = ((-0.6, half, thick), (shoulder, half * 0.82, thick * 0.8), (0.6, *point))
        loft(bm, [[(-w, y, 0), (0, y, t), (w, y, 0), (0, y, -t)] for y, w, t in stations], 0)

    return fill


def katana_blade(bm):
    wide, deep = 1.3, 2.6  # drawn thicker than true, or it is lost in play
    rings = []
    for i in range(13):
        along = i / 12.0
        y = -0.6 + 1.2 * along
        bend = 0.08 * along**1.8 - 0.025
        edge, spine, thick = -0.03, 0.028, 0.008
        if i == 12:  # angled point: the edge sweeps up to the spine
            edge, spine, thick = 0.02, 0.024, 0.001
        elif i == 11:
            edge = -0.022
        section = (
            (edge, 0),
            (edge * 0.2, thick),
            (spine, thick * 0.7),
            (spine, -thick * 0.7),
            (edge * 0.2, -thick),
        )
        rings.append([((bend + x) * wide, y, z * deep) for x, z in section])
    loft(bm, rings, 0)


def katana_hilt(bm):
    tube(bm, 0.095, 0.11, 0.065, 0.065, 0, 16)  # round guard
    tube(bm, 0.11, 0.135, 0.034, 0.016, 2)  # collar
    tube(bm, -0.23, 0.095, 0.028, 0.022, 1)  # long two-handed grip
    tube(bm, -0.255, -0.23, 0.031, 0.025, 0)


def sword_hilt(bm):
    box(bm, 0, 0.11, 0.24, 0.03, 0.035, 0)  # crossguard
    tube(bm, -0.11, 0.095, 0.025, 0.022, 1)
    tube(bm, -0.155, -0.11, 0.045, 0.022, 0, 12)  # pommel


def greatsword_hilt(bm):
    box(bm, 0, 0.11, 0.44, 0.035, 0.04, 0)  # wide crossguard
    for x in (-0.22, 0.22):
        box(bm, x, 0.125, 0.04, 0.07, 0.045, 0)
    tube(bm, -0.3, 0.095, 0.028, 0.025, 1)
    tube(bm, -0.36, -0.3, 0.048, 0.035, 0, 8)


def shield(bm):
    # Heater outline, clockwise from the top left, as (x, z).
    outline = [
        (-0.325, 0.4), (-0.11, 0.4), (0.11, 0.4), (0.325, 0.4), (0.325, 0.1), (0.29, -0.09),
        (0.2, -0.24), (0.1, -0.34), (0, -0.4), (-0.1, -0.34), (-0.2, -0.24), (-0.29, -0.09),
        (-0.325, 0.1),
    ]  # fmt: skip
    count = len(outline)

    def front(x, z, scale):  # curved like a slice of a barrel
        return (x * scale, -0.01 + 0.05 * (1 - (x * scale / 0.325) ** 2), z * scale)

    def back(x, z, scale):
        px, py, pz = front(x, z, scale)
        return (px, py - 0.035, pz)

    def ring(side, scale):
        return [side(x, z, scale) for x, z in outline]

    def band(a, b, slot):
        va = [bm.verts.new(point) for point in a]
        vb = [bm.verts.new(point) for point in b]
        for i in range(count):
            j = (i + 1) % count
            bm.faces.new((va[i], va[j], vb[j], vb[i])).material_index = slot

    band(ring(front, 1.0), ring(front, 0.88), 1)  # rim
    band(ring(front, 0.88), ring(front, 0.45), 0)
    band(ring(back, 1.0), ring(front, 1.0), 1)
    band(ring(back, 1.0), ring(back, 0.45), 0)
    for side in (front, back):
        centre = bm.verts.new(side(0, 0, 1))
        verts = [bm.verts.new(point) for point in ring(side, 0.45)]
        for i in range(count):
            bm.faces.new((verts[i], verts[(i + 1) % count], centre)).material_index = 0
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0001)
    tube(bm, 0.035, 0.075, 0.075, 0.075, 1, 12)  # boss


# (folder, name, materials in slot order, shape)
MODELS = [
    ("katana", "ai_katana_blade", ["steel"], katana_blade),
    ("katana", "ai_katana_hilt", ["iron", "cord", "brass"], katana_hilt),
    ("sword", "ai_sword_blade", ["steel"], straight_blade(0.036 * 1.3, 0.012 * 2.0, 0.4, (0.0026, 0.004))),
    ("sword", "ai_sword_hilt", ["iron", "leather"], sword_hilt),
    ("greatsword", "ai_greatsword_blade", ["steel"], straight_blade(0.042, 0.014 * 1.6, 0.42, (0.002, 0.0032))),
    ("greatsword", "ai_greatsword_hilt", ["iron", "leather"], greatsword_hilt),
    ("shield", "ai_shield", ["wood", "iron"], shield),
]


def export(folder, name, materials, fill):
    bm = bmesh.new()
    fill(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for colour in materials:
        mesh.materials.append(material(colour))
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    bpy.ops.object.select_all(action="DESELECT")
    made.select_set(True)
    bpy.context.view_layer.objects.active = made
    os.makedirs(f"{ROOT}/assets/ai/{folder}", exist_ok=True)
    path = f"{ROOT}/assets/ai/{folder}/{name}"
    bpy.ops.wm.obj_export(
        filepath=f"{path}.obj",
        export_selected_objects=True,
        forward_axis="NEGATIVE_Z",
        up_axis="Y",
        export_uv=False,
        # Without normals Godot shades the blades as they were approved.
        export_normals=not name.endswith("_blade"),
        export_materials=True,
        export_triangulated_mesh=True,
    )
    # Blender writes linear colour, Godot reads it as sRGB.
    with open(f"{path}.mtl") as file:
        text = file.read()
    for colour in materials:
        rgb = " ".join(f"{value:.6f}" for value in COLOURS[colour][0])
        text = re.sub(rf"(newmtl {colour}\n(?:(?!newmtl).*\n)*?Kd ).*", rf"\g<1>{rgb}", text)
    with open(f"{path}.mtl", "w") as file:
        file.write(text)
    # Godot does not reimport a model when only its .mtl changed.
    for cached in glob.glob(f"{ROOT}/.godot/imported/{name}.obj-*"):
        os.remove(cached)


for model in MODELS:
    export(*model)
