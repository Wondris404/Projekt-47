"""Reframe the shots whose camera sat inside a building. Opens the saved blend."""

import os
import time

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "report")
OX = 2100.0

moves = {
    "sada_npc_chodec": (-38.0, -92.0, 0.0),
    "sada_npc_zena": (-35.6, -92.0, 0.0),
    "sada_npc_robotnik": (-33.2, -92.0, 0.0),
    "sada_npc_policia": (-30.8, -92.0, 0.0),
    "sada_lampa": (-42.0, -91.0, 0.0),
    "sada_lavicka": (-24.0, -91.0, 0.0),
}
for name, loc in moves.items():
    ob = bpy.data.objects[name]
    ob.location = loc
    print("move", name, tuple(ob.location), flush=True)

scene = bpy.context.scene
scene.cycles.samples = 8
scene.render.resolution_percentage = 100


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def shot(name, loc, target, lens=32, res=(1600, 900)):
    cam = bpy.data.objects.get(name)
    if cam is None:
        cam_data = bpy.data.cameras.new(name)
        cam = bpy.data.objects.new(name, cam_data)
        scene.collection.objects.link(cam)
    cam.data.lens = lens
    cam.data.clip_start = 0.1
    cam.data.clip_end = 4000
    cam.location = loc
    look_at(cam, target)
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = os.path.join(OUT, name + ".png")
    print("RENDER", name, flush=True)
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    print("WROTE", name, round(time.time() - t0, 1), flush=True)


# Door, with a person standing in front of the facade (facade is y=-87).
shot("12-dvere", (-37.2, -99, 1.55), (-36.2, -88, 1.15), lens=45, res=(1280, 720))
# Whole panel from the south-west, balconies face south.
shot("14-panel", (OX - 35, 28, 20), (OX + 45, 72, 11), lens=28)
# Industry from the east, clear of the hotel.
shot("16-priemysel", (OX + 470, 175, 36), (OX + 180, 162, 8), lens=28)
# Clinic, hangar, market from between the rows, fronts face south.
shot("17-dalsie", (OX + 200, 205, 42), (OX + 230, 252, 6), lens=26)
# Four silhouettes, lamp, bench, door.
shot("18-npc", (-46, -100, 1.8), (-32, -90, 1.1), lens=32)

bpy.ops.wm.save_as_mainfile(
    filepath=os.path.join(ROOT, "bliansk-navrh.blend"), compress=True
)
print("RESHOOT_DONE", flush=True)
