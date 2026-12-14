#!/usr/bin/env python3
"""Import texture masters, pack only desktop texture resources, and sign the release."""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
import zipfile
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PACK = "dartstorm-uhd.pck"
INSTALL_LIMIT = 500 * 1024 * 1024
PROJECT = '''config_version=5
[application]
config/name="Dartstorm UHD texture import"
config/features=PackedStringArray("4.4", "Forward Plus")
[rendering]
textures/vram_compression/import_s3tc_bptc=true
textures/vram_compression/import_etc2_astc=false
textures/vram_compression/compress_with_gpu=false
'''
IMPORT_SETTINGS = '''[remap]
importer="texture"
type="CompressedTexture2D"
[params]
compress/mode=2
compress/high_quality={quality}
compress/normal_map={normal}
mipmaps/generate=true
detect_3d/compress_to=0
process/fix_alpha_border=false
'''


def _check_key(key):
    embedded = (ROOT / "scripts/core/uhd_trust.gd").read_text().split('"""')[1]
    public = subprocess.check_output(["openssl", "pkey", "-in", key, "-pubout"], text=True)
    if embedded != public:
        raise SystemExit("The private key does not match Dartstorm's UHD trust key.")


def _prepare_project(stage, masters, preview):
    (stage / "project.godot").write_text(PROJECT)
    shutil.copy(HERE / "pack.gd", stage / "pack.gd")
    imported = stage / "uhd"
    imported.mkdir()
    keys = []
    material_jobs = json.loads((HERE / "materials.json").read_text())
    for material_id, job in material_jobs.items():
        size = 256 if preview else job["size"]
        for channel in job["maps"]:
            texture_id = f"{material_id}_{channel}"
            name = f"{texture_id}.png"
            source = masters / name
            with Image.open(source) as data:
                data.load()
                if data.mode != "RGB" or data.size != (size, size):
                    raise SystemExit(f"{source} must be an RGB {size}×{size} PNG.")
            shutil.copyfile(source, imported / name)
            (imported / f"{name}.import").write_text(IMPORT_SETTINGS.format(
                normal=1 if channel == "normal" else 2,
                quality="false" if channel == "normal" else "true",
            ))
            keys.append(texture_id)
    return keys


def _build(args):
    _check_key(args.key)
    args.out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="dartstorm-uhd-") as tmp_name:
        tmp = Path(tmp_name)
        textures = _prepare_project(tmp, args.masters, args.preview)
        subprocess.run([args.godot, "--headless", "--path", tmp, "--import"], check=True)
        pack = tmp / PACK
        subprocess.run([args.godot, "--headless", "--path", tmp,
                        "-s", "res://pack.gd", "--", pack], check=True)
        byte_count = pack.stat().st_size
        if byte_count > INSTALL_LIMIT:
            raise SystemExit(f"Pack is {byte_count:,} bytes, above the 500 MiB limit.")
        with pack.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        manifest = tmp / "manifest.json"
        info = {
            "id": "dartstorm-uhd-showcase", "schema": 1, "version": args.version,
            "renderer": "forward_plus", "platforms": ["windows", "linux"],
            "bytes": byte_count, "sha256": digest, "textures": sorted(textures),
        }
        manifest.write_text(json.dumps(info, indent=2) + "\n")
        signature = tmp / "manifest.sig"
        subprocess.run(["openssl", "dgst", "-sha256", "-sign", args.key,
                        "-out", signature, manifest], check=True)
        name = f"DARTSTORM-UHD-Showcase-{args.version}{'-preview' if args.preview else ''}.zip"
        archive = tmp / name
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED, compresslevel=3) as bundle:
            for file in (pack, manifest, signature):
                bundle.write(file, arcname=file.name)
            bundle.writestr("README.txt", (
                "Extract all files into one folder. In Dartstorm open Settings > Video & Sound > UHD Pack.\n"
                "Choose Import, select dartstorm-uhd.pck, turn the pack on, then restart.\n"
                "The pack requires Windows or Linux with the Forward+ renderer.\n"
            ))
            provenance = args.masters / "provenance.json"
            if provenance.is_file():
                bundle.write(provenance, arcname="provenance.json")
        for file in (pack, manifest, signature, archive):
            shutil.move(file, args.out / file.name)
        print(f"{args.out / name}  ({byte_count / 2**20:.1f} MiB PCK)")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--masters", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--key", type=Path, required=True, help="Private release key stored outside the repo")
    parser.add_argument("--version", required=True)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN", "godot"))
    parser.add_argument("--preview", action="store_true", help="Package 256px pipeline test outputs")
    args = parser.parse_args()
    if not re.fullmatch(r"[0-9]+(?:\.[0-9]+){2}(?:-[a-zA-Z0-9.-]+)?", args.version):
        parser.error("version must be a semantic version such as 1.0.0")
    _build(args)


if __name__ == "__main__":
    main()
