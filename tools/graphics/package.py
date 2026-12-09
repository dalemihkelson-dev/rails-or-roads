"""Validate PNG exports and package the independently checked outputs."""

import hashlib
import json
from pathlib import Path
import sys
from zipfile import ZIP_DEFLATED, ZipFile

from PIL import Image, ImageDraw

from queue_spec import ANIMATION_FRAMES, SIZE, load_queue


def read_sprite(path):
    with Image.open(path) as image:
        if image.format != "PNG" or image.mode != "RGBA" or image.size != (SIZE, SIZE):
            raise ValueError(f"{path} must be a {SIZE}×{SIZE} RGBA PNG")
        image.verify()
    with Image.open(path) as image:
        alpha = image.getchannel("A")
        box = alpha.getbbox()
        if not box or min(box[:2]) < 4 or max(box[2:]) > SIZE - 4:
            raise ValueError(f"{path} is blank or touches the sprite margin")
        return image.copy()


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main(source, destination):
    jobs = load_queue()
    reports = json.loads((source / "gltf-validation.json").read_text())
    destination.mkdir()
    files = {}
    sheet = Image.new("RGB", (2 * SIZE, ((len(jobs) + 1) // 2) * (SIZE + 30)), "#233140")
    draw = ImageDraw.Draw(sheet)
    for index, job in enumerate(jobs):
        asset = job["id"]
        folder = source / asset
        frames = ANIMATION_FRAMES if job["model"] == "train" else (1,)
        names = ["sprite.png", *(f"frame-{frame:02}.png" for frame in frames[1:])]
        if {path.name for path in folder.iterdir()} != {*names, "model.glb"}:
            raise ValueError(f"{asset} has unexpected or missing output files")
        images = [read_sprite(folder / name) for name in names]
        if len(images) > 1:
            if images[0].getchannel("A").tobytes() == images[2].getchannel("A").tobytes():
                raise ValueError(f"{asset} shunt does not move")
            if images[0].getchannel("A").tobytes() != images[-1].getchannel("A").tobytes():
                raise ValueError(f"{asset} shunt does not return to its starting pose")
            gif = folder / "shunt.gif"
            # Frames 1 and 25 share the starting pose. Omit the duplicate at the loop seam.
            background = Image.new("RGBA", (SIZE, SIZE), "#233140")
            preview = [Image.alpha_composite(background, image).convert("RGB") for image in images[:-1]]
            preview[0].save(gif, save_all=True, append_images=preview[1:], duration=250, loop=0)
            with Image.open(gif) as animation:
                if animation.n_frames != 4 or animation.size != (SIZE, SIZE):
                    raise ValueError(f"{asset} animation preview is incomplete")
        x, y = index % 2 * SIZE, index // 2 * (SIZE + 30)
        sheet.paste(images[0], (x, y), images[0])
        draw.text((x + 14, y + SIZE + 6), asset, fill="white")
        files.update({f"{asset}/{path.name}": path for path in sorted(folder.iterdir())})
        reports[asset]["spriteSize"] = [SIZE, SIZE]
        reports[asset]["renderedFrames"] = list(frames)
    sheet_path = destination / "contact-sheet.png"
    sheet.save(sheet_path)
    files[sheet_path.name] = sheet_path
    manifest = destination / "validation.json"
    hashes = {name: digest(path) for name, path in files.items()}
    manifest.write_text(json.dumps({"assets": reports, "sha256": hashes}, indent=2) + "\n")
    files[manifest.name] = manifest
    archive = destination / "railway-assets.zip"
    with ZipFile(archive, "w", ZIP_DEFLATED) as package:
        for name, path in files.items():
            package.write(path, name)
    with ZipFile(archive) as package:
        for name, path in files.items():
            if hashlib.sha256(package.read(name)).hexdigest() != digest(path):
                raise ValueError(f"Archive integrity check failed for {name}")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
