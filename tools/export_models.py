"""Exports each .blend in assets/ai/ to the .glb beside it, which the game loads.

blender --background --factory-startup --python-exit-code 1 --python tools/export_models.py

The rules for the .blend files are in assets/MODELS.md.
"""

import glob
import os

import bpy

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

blends = sorted(glob.glob(f"{ROOT}/assets/ai/*/ai_*.blend"))
assert blends, "no .blend files in assets/ai/"
for blend in blends:
    bpy.ops.wm.open_mainfile(filepath=blend)
    path = blend.removesuffix(".blend") + ".glb"
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True)
