# C1-v2 validation

Engine: `/usr/bin/godot`, `4.7.2.stable.arch_linux.ed1daf0bf`.

Final headless run:

```text
Seed: 0xC1A2472; randomized frames: 4800; total manual frames: 14134
Edge hits [west,east,north,south]: [3846, 4116, 5917, 5822]
Scale frames: { 0: 1358, 1: 10662, 3: 2114 }
Max void leak: 0.00002861
Settled zoom error: 0.00000381
Immediate grab error: 0.00000426
167638/167638 checks passed
Exit status: 0
```

The maximum ray rounding overrun is below the required 0.05-unit bounds epsilon.
Zoom and grab errors are below their respective 0.1 and 0.05-unit thresholds.
All eight boundary rays are checked after each ordinary manually stepped frame;
drag events also check containment before a process tick. Tiny-map tests check
their own smaller rectangle. Twenty actual engine frames additionally exercise
a paused SceneTree at time_scale=0, with a physical pan key held.

`validation-test.log` contains the final test output. No warnings or errors were
emitted by this final run. The scripted sweep includes randomly held physical
keys for 18–180 frames, repeated wheel-out, cursor wheel zoom, immediate grab,
rapid successive Q/E commands, viewport resizing and simulation scales 0/1/3.

`validation-project.json` reports `ok: true`, zero errors, zero parse errors,
zero warnings and zero node configuration warnings, with warnings treated as
errors. It checked all three GDScripts and instantiated the demo scene.

`validation-scene.json` verifies the saved scene hierarchy:

```text
CameraDemo (Node3D, demo.gd)
└── CameraRig (Node3D, camera_rig.gd)
    └── Camera3D
```

`validation-demo.log` records a successful 60-frame headless run of `demo.tscn`
with no warnings or errors. The demo generates its checkerboard and border at
runtime. The launcher passed `bash -n` syntax validation.

All run data was redirected into this delivery folder using `run_local.sh` or
equivalent project-local XDG/TMPDIR environment variables. No files in the parent
project or the other agent's staging directory were needed for integration.

There is no display server or Xvfb in this session. These results prove Godot
loading and actual camera-ray/transform behaviour using the headless renderer;
they do not establish a rendered screenshot or subjective motion quality.

Reproduce from the RuneCraft project root:

```bash
bash docs/research/camera_rig/run_local.sh \
  --headless --debug --log-file validation-test.log --script test_camera_rig.gd
bash docs/research/camera_rig/run_local.sh \
  --headless --debug --log-file validation-demo.log --quit-after 60 demo.tscn
```
