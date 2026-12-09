# Robotic turning + milling cell — Webots R2025a

*Version française : [README.fr.md](README.fr.md)*

![Mixed cell: Haas VF-1, Haas ST-20, UR12e on a Rollon CTU rail](docs/mixed_cell.jpg)

A UR12e robot on a Rollon CTU linear rail (7th axis) tends two Haas machines: an ST-20 lathe and a VF-1 vertical
machining centre. It takes Ø50 × 90 mm blanks from a crate, turns them on the ST-20, carries them along the rail,
mills them on the VF-1 (SCHUNK KSP3 vise with vee jaws) and puts the finished parts in a second crate.

**Interactive 3D animation (no install needed):** <https://nicolasbrochen.github.io/turning-milling-cell-webots/>

This cell started as the "mixed cell" of [turning-cell-webots](https://github.com/NicolasBrochen/turning-cell-webots);
this repository holds only what it needs, so it can be cloned and run on its own.

## Running in Webots

```bash
webots worlds/mixed_cell.wbt
```

Keys (click in the 3D view first): **E** emergency stop (toggle), **R** reset, **P** operator walks in, **S**
end-of-cycle stop.

Headless check (fast mode, no rendering; exit code 1 on a collision):

```bash
END=400 tools/sim_check_mixed.sh                 # Webots for Windows when run from WSL, else Linux
WEBOTS_MODE=linux END=400 tools/sim_check_mixed.sh
```

## Cycle

1. **Start-up, once:** tool-length measurement on the Renishaw OTS of each VF-1 tool of the cycle (T1 end mill,
   T5 spot drill, T10 drill).
2. **Crates** (rail stop at the VF-1): put the milled part away, pick a blank.
3. **Rail to the ST-20:** the arm folds into its transport posture whenever the carriage moves (jerk-limited S-curve,
   1.5 m/s, 3 m/s²).
4. **ST-20:** unload the turned part (gripper 2), load the blank (gripper 1), force-guarded seating in the chuck,
   turning cycle.
5. **Rail to the VF-1:** unload the milled part (gripper 3, inner pads of gripper 1), load the turned part (gripper 2)
   in the vise; probing, flat and cross hole, air blast.
6. Back to the crates.

Dual SCHUNK EGK 40 gripper on a 90° bent bracket, with stepped fingers on gripper 1 and an emulated 6-axis F/T sensor.
SICK microScan3 laser scanners slow down then stop the robot when the operator enters the crate area.

## Measured results

Figures from my own runs of this repository after a fresh copy (2026-12-09):

| Check | Result |
|---|---|
| `tools/sim_check_mixed.sh`, 400 s simulated | 3 parts, steady cycle time **87.8 s**, 0 physics collisions |
| `tools/check_mixed_collisions.py` (offline replay of every robot job) | 0 colliding pairs, 0 IK errors, 10 pairs closer than 15 mm |
| `tools/gen_mixed_cell.py` | regenerates `worlds/mixed_cell.wbt` and `worlds/mixed_obstacles.json` byte for byte |

## Layout and software

```
controllers/mixed_plc/mixed_layout.py   single source of the layout (world frame: x along the rail, z up)
controllers/mixed_plc/                  cell PLC (supervisor): scheduling, lathe, VF-1 link, scanners, statistics
controllers/mixed_robot/                UR12e: analytic IK (ur12e_kin.py), jobs, grippers
controllers/mixed_rail/                 Rollon CTU carriage and cable chain
controllers/mixed_vf1/                  Haas VF-1: doors, axes, tool changer, probe, OTS, vise
controllers/cell_plc, ur_tending, ctu_demo, vf1_demo   modules reused from the turning cell
controllers/sim_check, mixed_shots, animation_recorder  headless check, control images, HTML5 animation
tools/gen_mixed_cell.py                 generates the world and the collision volumes
tools/check_mixed_collisions.py         offline collision check (uv run --no-project --with numpy ...)
tools/optimize_mixed_motion.py          motion tuning
tools/build_site.sh                     builds site/ (Webots HTML5 animation) for GitHub Pages
tools/*_to_meshes.py, *_to_proto.py     vendor STEP -> OBJ meshes + PROTO converters (STEP files not included)
```

Reusable PROTOs in `protos/`: `HaasST20`, `HaasVF1`, `RollonCTU`, `UR12eCad`, `SchunkKSP3`, `RenishawOTS`,
`SickMicroScan3`, `RittalTS8`, `WermaKombiSign71`, `EuroBox600`, `URControlBox`, `URTeachPendant`, `GuardBay`.

## Simplifications

- Parts are carried kinematically once the grip is confirmed; the robot moves with its real motors and the fingers
  really clamp the part (physical contact).
- The wrist F/T sensor is emulated (Webots has no 6-axis sensor measuring a wrench transmitted through a joint).
- Turning and milling are shown, not computed (shortening stock, symbolic milling marks).
- Code comments in `tools/` and some controllers are still partly in French.

## Credits

SCHUNK EGK 40-MB-M-B CAD model: © SCHUNK GmbH & Co. KG, distributed by CADENAS under the CC BY-ND 4.0 licence
(`protos/meshes/egk40/`: geometry converted to OBJ, unmodified).

Haas ST-20 lathe: simplified meshes derived from the manufacturer's downloadable 3D model (Haas Automation, Inc.,
haascnc.com; the original STEP is not included). Haas and ST-20 are trademarks of Haas Automation, Inc. Independent
student project, not affiliated with or endorsed by Haas Automation; removed on request.

Haas VF-1 machining centre: same terms (meshes derived from the manufacturer's downloadable 3D model, original STEP not
included; VF-1 is a trademark of Haas Automation, Inc.).

SCHUNK KSP3-F 100-AS-PM (ID 1433684) and KSP3-F 160 (ID 1409350) CAD models: CAD data: CADENAS GmbH, component:
SCHUNK SE & Co. KG, CC BY-ND 4.0 licence (`protos/meshes/schunk_ksp3/`: geometry converted to OBJ, unmodified).
Renishaw OMP40-2 / OTS: simplified shapes drawn for this project from the public dimensions, not manufacturer CAD.

Universal Robots UR12e, control box and teach pendant, Rollon CTU linear axis, SICK microScan3 Core I/O safety laser
scanner (MICS3-AAAZ..AZ1P..), Rittal TS 8 enclosure 8806.500, Werma KombiSIGN 71 signal tower (649.240.05) and the Euro
stacking container 600 x 400 x 220: meshes converted from the manufacturers' downloadable STEP models (re-tessellation,
decimation, change of frame; originals not included). The UR terms of use, the CADENAS terms (Rittal TS 8, CC BY-ND 4.0)
and the TraceParts data sheet (Werma) are copied next to the corresponding meshes in `protos/meshes/`. The Euro container
solid is named "Rako Box 600x400x220" in its STEP file; the manufacturer is not confirmed. The red badge on the VF-1
front is a stylised drawing generated by `tools/make_vf1_logo.py`, not the official artwork. Workshop textures, the
operator and the fire extinguisher come from the Webots R2025a projects (Cyberbotics), loaded by URL. All trademarks
belong to their owners; independent student project, not affiliated with or endorsed by them; removed on request.
