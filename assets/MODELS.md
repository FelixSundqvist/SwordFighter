# 3D models

How models are made, following Godot's advice for Blender.

- The `.blend` is the source. Edit it, then run `tools/export_models.py` (how: top of that file). Never edit a `.glb`.
- The game loads glTF (`.glb`), one per `.blend`, with the same name. Godot's own `.blend` import is off.
- A weapon has two objects named `Blade` and `Hilt`; a shield has one named `Shield`.
- Forward in Godot (-Z) is +Y in Blender, Z is up, 1 unit is 1 metre.
- Apply each object's transform, and keep its origin where the game holds it: the grip for a hilt, the middle for a shield.
  A blade is 1.2 long and centred on the origin, as the game stretches it to the weapon's reach.
- Materials have Backface Culling on, so Godot culls as well.
- Flat colours, no textures for now.
