# Dartstorm UHD Showcase

## Install and switch graphics

The `2.0.0` UHD Expansion covers **all 9 arenas** (Backyard Fortress, Home Turf & Garage, Tempest Treehouse, Playground, Sunny Park, Soccer Stadium, Two Fortresses, Dust Courtyard, and Duststorm II) and **all 9 shared presentation scopes** (Lobby Island, Garage Workbench, Characters & First-Person Arms, all 11 Blasters & 15 Attachments, Foam Darts, Dog House, Podium, and all Arena Pickups, Combat FX & Hazards) using **34 material families (100 packed textures)**. The expanded client remains backwards compatible with the original **37-texture Showcase `1.0.0`** PCK (`build/uhd/release/dartstorm-uhd.pck`). It uses Windows or Linux desktop builds running Godot Forward+.

1. Download the **DARTSTORM-UHD-Showcase** ZIP from the release and extract it into a folder.
2. Open **Settings → Video & Sound → UHD Pack → Import** and select `dartstorm-uhd.pck` in that folder. Keep `manifest.json` and `manifest.sig` beside it during import.
3. Turn **UHD Pack** on and restart. Use the same switch and restart to return to the base look. The installed pack is available for the next toggle.

Graphics Quality still controls MSAA and viewport scaling. Choose your monitor resolution or fullscreen to render at that resolution. UHD affects local visuals and works with base-game players in the same match.

## Asset production

Run the runtime inventory and review it with the image references before assigning new art. The inventory reports procedural geometry, decoration, material families, packed scenes, unmatched material samples and direct references for shared presentation code. The stable texture IDs and their binding points are in [`tools/uhd/materials.json`](../tools/uhd/materials.json). Generated node names in the runtime inventory are for locating samples during review.

```bash
mkdir -p build/uhd
godot --headless --path . -s res://tools/uhd/inventory.gd -- --out="$PWD/build/uhd/asset-inventory.json"
```

The first art job is one material through to a paired capture. Give Antigravity the ID, original game capture, scale and surface brief from the register. Use an isolated job folder and save its model, prompt, generated master and usage rights alongside the output. For image-based candidates ask for seamless, orthographic, evenly lit albedo. Pair approved albedo with a relief source for the normals and calibrate roughness and metals for that physical material.

```bash
agy --mode accept-edits --sandbox --print-timeout 220s --output-format json \
  --print='Generate an original seamless 4096×4096 sRGB albedo for Dartstorm material timber. Use the treehouse reference and 18 cm plank scale. Render an orthographic tile under even diffuse illumination. Save timber_albedo.png and report the image model and native dimensions.'
```

Antigravity's Gemini image service returned a capacity error during the first timber request. The checked-in generator is the deterministic procedural art authored in Antigravity for this showcase. It uses NumPy and Pillow, derives normals from generated relief, packs linear occlusion, roughness and metallic into RGB, and writes the material seed, physical tile size and recipe into `provenance.json`.

```bash
python3 tools/uhd/generate_materials.py --preview --out-dir build/uhd/preview
python3 tools/uhd/generate_materials.py --out-dir build/uhd/masters
```

Review tiling at the approved world scale, surface response under moving light, detail at distance and consistency with Dartstorm's palette. Approve a fixed-camera base/UHD pair and an in-match view before expanding assets. The next batches share materials across Home Turf and the Garage, Tempest Treehouse, Playground and Sunny Park, Soccer Stadium, Two Forts, then the two desert arenas. Use the existing original Dartstorm content and the existing gameplay geometry.

## Build the release bundle

The separate staging project imports at the published resolution with mipmaps, desktop GPU compression and a normal-map import policy. The packer includes only texture remaps and the desktop texture payloads. The base projects and exports have no dependency on the staged art.

Keep generated masters and release outputs under `build/`, where Godot skips them via `.gdignore`.

```bash
python3 tools/uhd/build_pack.py \
  --masters build/uhd/expansion/masters_combined --out build/uhd/release --version 2.0.0 \
  --key /secure/path/dartstorm-uhd-release-private.pem
```

Use Godot 4.4.1, Python 3.12+, NumPy, Pillow and OpenSSL. The builder checks that the signing key matches the public key in `scripts/core/uhd_trust.gd`. Store the private key in the release secret store and use it only from the maintainer's release environment. Publish the generated ZIP as a separate GitHub Release asset for the compatible Dartstorm client series. Bump the pack schema when a new client changes the stable binding contract. Keep the signed manifest, ZIP digest and validation captures with the release record.

## Verify a build

Use disposable user data. Start with the base client, then import and switch on, relaunch to verify the pack, switch off, relaunch again and compare. Test a tampered signature, a truncated or modified PCK, missing files, and replacement while the original pack is active. Run the standard validation suite and check that mixed-setting online clients and local split-screen play render correctly.

Use `tools/uhd/probe.gd` for launch-state checks and `tools/uhd/capture.gd` for native 3840×2160 capture with 2× MSAA and fixed viewpoints (`--arena`, `--scope`, `--no-match`). Capture a session with each pack state, report the collision signature, median FPS, p95 frame interval and renderer memory, and check the screenshots at player eye height. The pack target cap is 500 MiB.

- **Showcase `1.0.0` baseline**: `341.37 MiB` PCK (37 textures / 13 families), `207 MiB` ZIP; Backyard Teams benchmark measured `68 FPS` median / `15.8 ms` p95 on an RTX 3060 12 GB (`Linux` export; `Windows` export built).
- **Expansion `2.0.0` verified staging**: `473.44 MiB` (`496,438,528` B) uncached PCK (`100` packed textures across `34` material families, `26.56 MiB` below the `500 MiB` cap), `294.97 MiB` (`309,301,516` B) ZIP (`manifest.json` `2,250` B, `manifest.sig` `256` B). Base Linux `.pck` export isolation check measured `28.83 MiB` across `557` TOC files with `0` UHD asset paths.
- **Expansion `2.0.0` RTX 3060 12 GB native 4K 2× MSAA suite**: Verified across all 9 arenas with 100% collision SHA-256 parity (`41.61–82.29 FPS` median, `15.041–26.903 ms` p95, `2041.9–2406.3 MiB` UHD VRAM vs `1832.3–1878.0 MiB` Base; see [`tools/uhd/PROGRESS.md`](../tools/uhd/PROGRESS.md) and [`tools/uhd/coverage.json`](../tools/uhd/coverage.json)), alongside genuine `1.0.0` backwards compatibility, rejected invalid/tampered bundles, and local split-screen play.

```bash
DISPLAY=:0 godot --path . --resolution 320x180 -s res://tools/uhd/capture.gd \
  -- --shots="$PWD/build/uhd/captures/on"
```

## Later in-game download

A future client can offer **Download UHD Pack** in the same Settings row. Publish the signed manifest and its signature beside the PCK. The downloader fetches those small files first, verifies the signature with the existing trust key, and shows the authenticated pack version and size before transferring the PCK. Download to a partial file in a staging directory and show byte progress, cancellation and retry. Use HTTPS, check the declared size and checksum, then pass the staged bundle to the same installer. Keep the installed version available until an update is verified and saved, and apply the same restart behaviour. Offer updates by comparing the authenticated pack version with the installed manifest.
