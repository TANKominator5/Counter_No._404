# Public services office

North is negative Z; the
entrance and exterior landing are at the south end. The central corridor runs
between west and east rooms.

```text
		   NORTH
 ┌──────────────────┬─────┬──────────────────┐
 │ 02 Housing       ╵     ╵ 03 Civilian ID   │
 ├──────────────────┐     ┌──────────────────┤
 │ Xerox Room       ╵     ╵ 04 Main Approval │
 ├──────────────────┤     └──────────────────┤
 │ 01 Education     │       Waiting area     │
 │    Reception     ╵                        │
 └──────────────────┐     ┌──────────────────┘
					│Entry│
					└─────┘
		   SOUTH
```

- Office envelope: 36.6 m wide by 39.0 m deep, measured to wall centerlines.
  Each department spans 14.9 m from the corridor wall to the facade.
  The south, middle and north bays are 11.85, 13.95 and 13.2 m deep.
- Floor-to-ceiling height: 3.30 m. Interior walls: 0.16 m thick. Clear corridor
  width: 6.64 m. Openings are 2.10 m high and 2.00 m wide, except for the
  3.60 m walk-in opening at Education and the 4.00 m main entrance.
- Spawn is on the exterior landing. Start and finish at Main Approval (04).
- The four employee anchors and department trigger volumes are
  authored in `scenes/levels/office_floor.tscn`. `scripts/levels/office_greybox.gd`
  provides the floor and wall volumes, window colliders, and text signs.
  The floor scene uses the imported architectural finishes, furnishings,
  windows, and four pairs of open doors. Keep the central 6 m of the corridor
  clear, plus 1.8 m through each double doorway. Queue marks are visual only.
- The 24 window openings are 1.48 × 1.22 m, with sills at 1.10 m. There are
  nine each on the west and east facades and six on the north.
  Their generated markers run along each wall and represent the center
  of the sill. Collision in the openings prevents exit or interaction.
  The opaque frame casts shadows while the translucent glass admits daylight.
- `scenes/levels/office_lighting.tscn` places the afternoon sun and uses
  `scripts/levels/office_lighting.gd` for a 7 × 9 ceiling light grid.
  `Lighting/FixtureMounts` holds the fitting origins at
  3.30 m; the light emitters sit beneath them at 3.13 m.

## Fluorescent lighting

`resources/office_lighting.res` contains a 2048 × 2048 HDR LightmapGI atlas.
The office attaches it after creating the geometry, using stable `Finish`
mesh paths and secondary UVs. The bake includes fluorescent spill, diffuse
window light and occlusion from fixed furniture. Sunlight, staff and props
are lit in real time. `ROWS` in `scripts/levels/office_lighting.gd` selects
cool (`C`), warm (`W`) or unlit (`0`) tubes, north to south, west to east.

Rebake after moving walls, fixtures, windows or substantial static furniture.
From the project root with Godot 4.7 and Python (NumPy, SciPy, embreex,
rectpack) installed:

```powershell
godot --headless --script tools/office_lightmap.gd
python tools/bake_office.py
godot --script tools/office_lightmap.gd -- pack
godot --headless --script tests/office_architecture_test.gd
```

The first command exports the built floor to `.godot/`. The pack step uses
the graphics renderer to create the texture array. Only the `.res` is needed
to play. For a live lighting preview while editing, clear the floor's
`baked_lighting` slot and reassign it after packing.

## Installing architectural assets

Keep the delivery in `Made_Assets/` and import copies at the destinations in
[Asset Requests](ASSET_REQUESTS.md). The root Inspector of
`scenes/levels/office_floor.tscn` has these slots:

| Slot | Assignment |
| --- | --- |
| Fixed Window Model | A reusable frame-and-glass scene with its origin at the sill midpoint and its indoor face toward −Z. The frame casts shadows; the glass does not. |
| Fluorescent Fitting Model | A reusable fitting scene with the origin at the top mounting face and the fitting extending down toward −Y. Keep the existing light emitters. |
| Floor, Upper Wall, Lower Wall, Ceiling Material | Individual Godot materials. Use the supplied albedo, roughness, normal and occlusion maps where applicable. Keep a world-space 2 m repeat for the tileable maps. |

Keep model wrappers under `scenes/props/`. The level owns the simple collision;
the wrappers only supply visuals. With the model slots empty, the temporary
panes and existing illumination remain active. The main office currently uses
the Set2 window and fitting wrappers and the three `*_pbr.tres` finish
resources. `tests/office_architecture_test.gd` checks the filled slots using
empty in-memory scene probes.

## Walkable waypoints

Plan coordinates are `(X, Z)` in metres. From each corridor waypoint, walk
across the doorway to the target X, then north to the counter or copier.

| Location | Waypoint |
| --- | --- |
| South entrance center | `(0, 18.3)` |
| Waiting area cross aisle | `(11, 12.4)` |
| Corridor at Education | `(0, 14.8)` |
| Education reception counter | `(-12, 11)` |
| Corridor at the near pair of doors | `(0, 2.6)` |
| Xerox Room, center copier | `(-12, -4.2)` |
| Main Approval counter | `(12, -2.9)` |
| Corridor at the far pair of doors | `(0, -11.2)` |
| Housing counter | `(-12, -16.1)` |
| Civilian Identification counter | `(12, -16.1)` |
