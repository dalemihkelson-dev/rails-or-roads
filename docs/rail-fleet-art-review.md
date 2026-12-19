# Rail fleet art study

Original ChatGPT procedural geometry; no third-party assets. Standalone, not wired to gameplay. Three fixed-size meshes centered like current train_car; -Z forward, white vertex paint, UV2.x 1/2/3 head/tail/window lamps. Reuses existing VehicleMeshes._box helper.

## Geometry estimates (source box count, not measured)
- commuter_emu: 10 boxes, 120 triangles, 360 submitted vertices
- freight_wagon: 9 boxes, 108 triangles, 324 submitted vertices
- heritage_locomotive: 15 boxes, 180 triangles, 540 submitted vertices

Existing train_car: 4 boxes / 48 triangles. Do not replace every carriage with a higher-cost prototype automatically. Prefer only selected leading vehicles or closer camera detail after measuring actual draw calls/frame time. Freight and heritage are visual studies, not new transport modes or chronology rules.

## Acceptance
- Godot check/import and instantiate each mesh; verify AABB, normals, paint tint, UV2 and night lighting.
- Render overhead and oblique at actual map scale; verify rail alignment and no clipping.
- Compare current and candidate fleet at same camera and traffic seed; run perf.gd and existing budget gates.
- No changes to simulation or save schema; no release publishing. Native tests and renders not executed by author.

## Infrastructure study
Standalone station (9 boxes, 108 triangles) and warehouse (10 boxes, 120 triangles), ground at y=0; illustrative scale only. Verify actual clearance, map footprint and night emissive shader conventions before placing anywhere. No automatic replacement of OSM buildings or stations. Native compile/render and performance tests remain pending.
