# 3D visual overhaul: status and how to resume

Parked on 2026-12-19 when the studio moved most effort off games. Everything below is merged or in an open PR; nothing is half-done on a private branch.

## Done (parts 1-6)
- Part 1 (PR 47): sky and clouds, AgX tonemap, building shader v2 (UV = seed + class, UV2.x = roof height), water, fields, Kenney CC0 trains/cars/trees through `game/map/kit_mesh.gd`, `tools/look.gd` camera spots, Gemini art review workflow, real names removed from the Ontario region.
- Part 2 (PR 47): `label_declutter.gd`, paved lots, rooftop props, night glow.
- Part 3 (PR 56): street lamps, beaches and seawalls (`_shores()`).
- Part 4 (PR 57): Poly Haven CC0 brick/concrete/roof textures in the BUILDING shader; `_photo()` rebuilds mipmaps for `assets/ext` images.
- Part 5 (PR 65): tree canopy in the GROUND shader (`canopy()`), SURF shader strip (shallows and foam).
- Part 6 (PR 66): golden hour, park/island lawn (`park_mat`), marinas with Kenney boats, harbour labels without real names.

## Tools
- Look shots: `XDG_DATA_HOME=$(mktemp -d) xvfb-run -a -s "-screen 0 1600x900x24" godot --path game --rendering-method forward_plus -s res://tools/look.gd -- <outdir> <view>` (views a_region ... i_union_close). Always use a throwaway `XDG_DATA_HOME`, or autosaves change the scene.
- Budget: `tools/perf.gd` (same form). Budget about 4.54M primitives; part 6 is at about 4.39M locally (CI reads ~1.5% higher). New work should be shader/texture work or trade triangles.
- Gemini review: the art review workflow scores the look shots (last score 4/10).
- Assets: `tools/fetch_assets.sh`; every asset is listed in `game/assets/LICENSES.md` (CC0 only).

## Next, in order (when resumed)
1. Station buildings and an elevated rail viaduct with clearance over towers.
2. Airport apron detail (stands, taxiway markings) and runway that ends on land.
3. Region overview style: sage land #C8D1A8, navy water #2C4558, amber glows #FF9E4F (overlays that show sim data are shared with gameplay work).
4. Denser 3D trees near the camera, street props.
5. Map labels as icons; remaining real names in 3D labels and sim text (brand-removal job).
6. Windows build for the owner once the look is good enough.

## Shader notes
- ALBEDO is linear: convert sRGB colours with pow(c, 2.2) or use a `source_color` uniform.
- Godot fragment shaders can't `return`.
- MultiMesh `visibility_range` is measured from the node origin, not each instance.
