"""Generate original railway assets with headless, CPU-only Blender."""

from pathlib import Path
import sys

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from queue_spec import ANIMATION_FRAMES, SIZE, load_queue


def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1)
    return mat


def roof_material():
    mat = material("Slate roof", (0.15, 0.21, 0.25))
    image = bpy.data.images.new("Slate courses", width=32, height=32, alpha=False)
    pixels = []
    for row in range(32):
        for col in range(32):
            seam = row % 8 == 0 or (col + (row // 8 % 2) * 8) % 16 == 0
            pixels.extend((0.035, 0.050, 0.058, 1) if seam else (0.12, 0.18, 0.23, 1))
    image.pixels[:] = pixels
    image.pack()
    texture = mat.node_tree.nodes.new("ShaderNodeTexImage")
    texture.image = image
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    mat.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def box(name, position, size, mat):
    bpy.ops.mesh.primitive_cube_add(size=1, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj


def station(paint, stone, dark, glass):
    # Platform, brick office and sheltered waiting area from the infrastructure study.
    box("Platform", (0, 0, 0.12), (7.2, 3.4, 0.24), stone)
    box("Office", (-1.6, 0.18, 1.24), (3.4, 2.25, 2.0), paint)
    box("Office roof", (-1.6, 0.18, 2.34), (3.65, 2.5, 0.23), roof_material())
    box("Canopy", (1.85, 0.18, 1.98), (3.28, 2.42, 0.16), dark)
    for x in (0.55, 3.13):
        for y in (-0.88, 1.14):
            box("Canopy post", (x, y, 1.1), (0.12, 0.12, 1.72), dark)
    for x in (-2.6, -0.6):
        box("Window", (x, -0.96, 1.4), (0.75, 0.04, 0.65), glass)
    box("Door", (-1.6, -0.96, 0.94), (0.64, 0.05, 1.4), dark)


def bridge(paint, stone, dark, _glass):
    box("Deck", (0, 0, 1.45), (8, 2.8, 0.3), paint)
    for x in (-3.55, 3.55):
        box("Abutment", (x, 0, 0.66), (0.9, 3.2, 1.32), stone)
    for y in (-1.26, 1.26):
        box("Top chord", (0, y, 3.3), (8, 0.17, 0.17), paint)
        for index in range(5):
            x = -3.2 + 1.6 * index
            brace = box("Diagonal", (x, y, 2.42), (2.38, 0.16, 0.16), paint)
            brace.rotation_euler.y = 0.83 * (-1) ** index
    for index in range(16):
        box("Sleeper", (-3.75 + index * 0.5, 0, 1.68), (0.18, 2.2, 0.16), dark)
    for y in (-0.69, 0.69):
        box("Rail", (0, y, 1.81), (8, 0.09, 0.11), stone)


def train(paint, stone, dark, glass):
    # Adapt the body, window band, roof and underframe of VehicleMeshes.train_car.
    box("Car body", (0, 0, 1.16), (6.2, 2.25, 1.62), paint)
    box("Window band", (0, 0, 1.61), (5.55, 2.27, 0.39), glass)
    box("Roof", (0, 0, 2.04), (5.95, 1.84, 0.22), stone)
    box("Underframe", (0, 0, 0.42), (5.2, 1.66, 0.30), dark)
    box("Cab windscreen", (3.11, 0, 1.64), (0.04, 1.66, 0.44), glass)
    for y in (-0.78, 0.78):
        box("Headlamp", (3.12, y, 0.98), (0.07, 0.22, 0.18), stone)
    for x in (-2.15, -1.48, 1.48, 2.15):
        for y in (-0.97, 0.97):
            bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.24, depth=0.20,
                                               location=(x, y, 0.24))
            wheel = bpy.context.object
            wheel.name = "Wheel"
            wheel.rotation_euler.x = 1.5707963267948966
            wheel.data.materials.append(dark)


def pines(paint, stone, dark, _glass):
    box("Ballast verge", (0, 0, 0.12), (5.1, 3.3, 0.24), stone)
    for x, y, height in ((-1.45, 0.38, 2.75), (0, -0.57, 2.2), (1.32, 0.53, 3.45)):
        box("Trunk", (x, y, 0.59), (0.18, 0.18, 0.9), dark)
        for tier in range(3):
            bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=height * (0.29 - tier * 0.052),
                                          depth=height * 0.49,
                                          location=(x, y, height * (0.41 + tier * 0.19)))
            bpy.context.object.name = "Pine foliage"
            bpy.context.object.data.materials.append(paint)


def aim(obj, target):
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()


def render_asset(job, output):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    builder = {"station": station, "bridge": bridge, "train": train, "pines": pines}[job["model"]]
    builder(material("Paint", job["paint"]), material("Stone", (0.43, 0.42, 0.38)),
            material("Charcoal", (0.064, 0.075, 0.076)), material("Glazing", (0.04, 0.15, 0.22)))
    meshes = list(scene.objects)
    root = bpy.data.objects.new(job["id"], None)
    scene.collection.objects.link(root)
    for obj in meshes:
        obj.parent = root
    if job["model"] == "train":
        for frame, offset in ((1, 0), (13, 0.8), (25, 0)):
            root.location.x = offset
            root.keyframe_insert(data_path="location", frame=frame)
        root.animation_data.action.name = "Shunt"
    scene.frame_end = 25
    scene.render.fps = 24
    scene.frame_set(1)
    bpy.ops.export_scene.gltf(filepath=str(output / "model.glb"), export_format="GLB")

    bpy.ops.object.camera_add(location=(9, -12, 9))
    scene.camera = bpy.context.object
    aim(scene.camera, (0, 0, 1.15))
    scene.camera.data.type = "ORTHO"
    scene.camera.data.ortho_scale = 9.4
    for position, power, radius in (((1, -5, 8), 1800, 7), ((-5, 3, 6), 1400, 6)):
        bpy.ops.object.light_add(type="AREA", location=position)
        light = bpy.context.object
        light.data.energy = power
        light.data.size = radius
        aim(light, (0, 0, 0))

    scene.world = bpy.data.worlds.new("Studio")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = 0.35
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 64
    # Ubuntu's Blender build omits OpenImageDenoise.
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = SIZE
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    frames = ANIMATION_FRAMES if job["model"] == "train" else (1,)
    for frame in frames:
        scene.frame_set(frame)
        filename = "sprite.png" if frame == 1 else f"frame-{frame:02}.png"
        scene.render.filepath = str(output / filename)
        bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    destination = Path(sys.argv[sys.argv.index("--") + 1]).resolve()
    destination.mkdir()
    for assignment in load_queue():
        folder = destination / assignment["id"]
        folder.mkdir()
        render_asset(assignment, folder)
