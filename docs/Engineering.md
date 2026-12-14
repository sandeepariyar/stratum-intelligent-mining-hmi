# STRATUM • Engineering notes

## The decision at the intersection

An operator following one underground loader needs to know where it will go next, whether the perceived free space is trustworthy, and what has to change before work can resume. A camera alone cannot answer those questions. STRATUM keeps the task, motion, load, link condition and stop control in fixed positions. The large surface changes between the mine, route selection, sensor returns, the assembly, diagnostics and the engineering measurements.

The machine, site and fault scenarios are fictional. All motion and sensing are simulated. The program has no physical outputs. Sim stop only holds this local simulation. There is no emergency-stop function, autonomous control product, machine certification or field validation.

## From reference to geometry

The [Toro LH517i dimensional drawing on page 6](https://www.mining.sandvik/globalassets/products/underground-loaders-and-trucks/pdf/lh517i-specification-sheet-english.pdf) gives a useful scale check. Its 3,870 mm axle spacing, 3,070 mm standard bucket width and 42.5° articulation envelope informed a separate design. The [Scooptram ST18 SG technical specification](https://www.epiroc.com/content/dam/epiroc/underground-mining-and-tunneling/lhd/electric-scooptram/st18-battery/technical-specification/9869%200205%2001c%20Scooptram%20ST18%20SG%20Technical%20Specification_digital.pdf) provided a battery-electric comparison. The E16 is a fictional 16 t loader with 3.90 m axle spacing, 0.916 m tyre radius, approximately 11.6 m overall length at rest, a 41° joint clamp and a 15.4 t nominal simulated fill. These are design assumptions. No parts, dimensions or interfaces are supplied for manufacturing.

[Sandvik AutoMine Aura](https://www.mining.sandvik/en/news-and-media/news-archive/2026/05/sandvik-launches-automine-aura-a-first-of-its-kind-automation-platform-for-the-future-of-mining/), [Epiroc automation](https://www.epiroc.com/en-us/products/digital-solutions) and [Normet's underground systems](https://www.normet.com/en/discover-normet/about-us/our-offering) informed the emphasis on supervision, environmental awareness and local fault context. This prototype narrows the task to one machine. The cab camera is a simplified sightline study. It does not reconstruct a production cab.

The [kernelCAD mining catalog](https://kernelcad.com/catalog/mining/) offered reusable low-poly props. The working pins, cylinder endpoints and pivot convention determined the asset structure, so the project generates its own geometry. The authoring process uses profiled plate extrusions, surface-of-revolution tyres, individual tread lugs, tubular rails, replaceable cutting edges and nested axles. Blender casts short hemisphere rays against the assembled model to bake contact occlusion. Two unpainted prototype views are in this directory.

### Machine coordinates

| Reference | Local coordinates in metres | Runtime transform |
| --- | --- | --- |
| Centre joint | (0, 0, 0) | World pose plus grade |
| Rear and front axles | (±1.95, 0.916, 0) | Front rotates around the joint, rear rolls slightly |
| Tyre centers | Z = ±1.147 | Shared indexed surface with individual placement |
| Lift pivot | (0.574, 2.015, 0) | Boom rotation in the XY plane |
| Bucket pin | (3.683, 0.579, 0) at rest | Rotated boom endpoint, independent bucket pitch |
| Scanner centre lines | X = −5.04 and +0.96 | Rear and articulated front frames |

The loader faces +X. Y is elevation and Z is the second map coordinate. The exposed piston length is the distance between transformed pin centers minus the barrel length. Separation in the inspection view is illustrative and cannot support clearance or maintenance decisions. Wheel rotation uses distance divided by rolling radius. The four tyres share a mean rotation. Rear axle oscillation is a bounded visual proxy. Differential slip, tyre deformation and force or oil flow models are outside the simulation.

## One state, multiple views

```mermaid
flowchart TD
  A[Offline survey] --> B[A* route]
  A --> C[Collision envelope]
  B --> D[20 ms step]
  D --> E[Articulated pose]
  D --> F[Local packet]
  E --> G[Qt Quick 3D]
  C --> H[Dual ray fans]
  E --> H
  H --> G
  F --> I[Frame checks]
  I --> J[Diagnostics]
  J --> K[Motion hold]
  K --> D
  I --> L[QML telemetry]
```

- **Survey.** The offline builder buffers a set of sampled branch curves into one connected mine footprint. The contour supplies the vaulted visual shell, the map outline and the scanner collision boundary. The road surface uses a continuous elevation function. Station nodes represent the service bay, two turnouts, loading face, ore pass and a restricted heading.
- **Travel.** A* uses edge arc length and a Euclidean lower bound. Edge 8 is never routable. The alternative preference increases selected edge costs. A blocked crosscut is removed from the search. If a blockage is injected on the occupied edge the simulator prefers the near exit and holds near the obstacle. A committed edge is normally completed before route changes apply. A forced alternative is a preference and can coincide with the shortest route.
- **Steering.** The state integrates travelled distance with acceleration and braking limits. The tangent change across the 3.9 m wheelbase estimates curvature κ. The symmetric articulation approximation is δ = 2 atan(1.95 κ). It tapers to zero at the junctions. The rear frame follows the tangent minus half the joint angle. The longitudinal direction can reverse without flipping the vehicle through 180°. This follows a prescribed path. It does not solve a free-driving dynamics model.
- **Work cycle.** Positioning, load, reverse, haul, hoist, discharge, lower and return use deterministic phase transitions. The boom and bucket ease between authored angles. Discharge particles derive from release time and gravitational fall. Mass is a separate scalar. The rock pile and geotechnical response are static. Distance and ETA describe the current leg. ETA divides route distance by a nominal pace and excludes work phases.
- **Perception.** The [two-scanner underground navigation study](https://www.mdpi.com/2076-3417/11/14/6547) motivated two opposing half fans. The renderer intersects plan rays with survey segments and the injected obstruction, then clips vertical samples to a sloped floor and simplified ceiling. The first hit occludes points behind it. The view batches crossed triangles, occupied half-metre cells, coverage spokes and camera frustum guides. The ray test omits fittings, individual rocks, vehicle self-occlusion, reflectivity and dust. Confidence is a state-based proxy, not a SLAM covariance. The section view removes overhead rock for visibility. Camera clipping and service intersections can still occur during free inspection.
- **Communication.** The only implemented transport is an in-process versioned binary loopback. A sequence check and numerical bounds catch invalid, duplicate, nonfinite or incomplete frames. Source and displayed readings are distinct. Link interruption drops frames and corruption truncates them. Explicit link or invalid-frame injection inhibits travel immediately. The independent age guard goes stale after 15 missed ticks. Both hide live readings. A real integration would need separate wall-clock supervision and hardware validation.
- **Extension boundary.** The Transport interface isolates serialization and acceptance. A read-only adapter could normalize equipment bus signals from CAN, CANopen or J1939. See [CiA's mobile machinery publication](https://www.can-cia.org/fileadmin/cia/documents/publications/cnlm/june_2026/26-2_cnlm.pdf) and the [OPC Foundation mining initiative](https://opcfoundation.org/markets-collaboration/mining/) for fleet integration. MQTT snapshots or a WebSocket test stream would also need connection, authentication, timestamp and stale-data handling. None of these five protocols is implemented or tested here.
- **Diagnostics.** Seven independently toggled scenarios share one bitmask. The status strip selects the highest-priority reason. Active injections and event history remain visible in Diagnostics. A link failure, localization loss, overload, invalid data or overheat holds movement. Clearing the cause leaves travel paused. LiDAR degradation reduces sampling and caps the travel target. The Sim stop latch needs release and a separate restart. Temperature, pressure and energy are first-order workload proxies with illustrative thresholds.
- **Replay.** Command keys and values are stored with their 50 Hz simulation tick. Replay restores the initial machine and applies them at their recorded ticks, including any initial wait. A new input branches from the replay position. Reset clears the tape. Camera gestures, frame cadence, quality settings and wall-clock timing are outside the tape. The render loop interpolates the last two poses and caps long frame catch-up.

## Material and camera design

The loader uses a single vertex attribute to identify paint, steel, tyres, glass and lamps. A Blender ray bake darkens recesses. Surface variation uses local part coordinates so the marks travel with the bucket and turn with each wheel. Enamel and steel reflect an analytic ceiling gradient, and a height mask concentrates dust on the lower body. The windows are reflective opaque surfaces. The cab camera switches the exterior shell for an interior assembly.

The ground and walls share a tileable relief texture. Two projections break up stretching where the crosscuts leave the main drift. The shader blends light from adjacent bays to avoid a visible seam between lamps. Tyre contact and body shadows use projected falloff functions, so the shadow approximation is least accurate on a tight turn. These approximations avoid a second scene render for shadows or dynamic reflections.

The twin camera widens its framing as parts separate. A second correction increases viewing distance on narrow viewports. The UI is sized for a landscape display. A small portrait window scales the entire console down and may make controls too small for touch.

## Design and verification boundaries

The publicly available scope descriptions of [ISO 17757](https://www.iso.org/standard/76126.html), [ISO 19014](https://www.iso.org/standard/87718.html) and [IEC 60073](https://webstore.iec.ch/en/publication/587) informed the separation of display and simulation, explicit operating states, and redundant color, icon and text cues. No compliance assessment, hazard analysis, stopping-distance validation or hardware interlock evaluation has been conducted.

The visual review progressed from front and rear clay studies to native captures at two resolutions. Checking frames uncovered a competing position binding on the bucket, an incorrect camera origin, incomplete service runs, a misaligned front scan mount and an unwanted automatic lift after releasing a hold. The corrections are in the implementation. The independent reviewer also identified a missing first-command delay in replay. The regression test now waits before the first command and compares the resulting pose and battery reading.

## Embedded deployment investigation

[Qt Quick 3D graphics requirements](https://doc.qt.io/qt-6/qtquick3d-requirements.html) are only a starting point. Each candidate needs a compatible board support package, RHI backend and on-device shader tests.

| Candidate | First experiment | Main uncertainty |
| --- | --- | --- |
| [NXP i.MX 8M Plus](https://www.nxp.com/docs/en/reference-manual/IMX8MPRM.pdf) | EGLFS, GLES 3, lightweight, 1280 × 800 | Shared memory bandwidth and fragment cost |
| [TI AM62P](https://www.ti.com/lit/ds/symlink/am62p.pdf) | Compare GLES and Vulkan with the same route | Driver support, antialiasing and thermal headroom |
| [Jetson Orin](https://developer.nvidia.com/embedded/jetson-linux-r3564) | Industrial profile with concurrent perception load | Power mode and realistic competing work |
| [Qualcomm QCS6490 family](https://www.qualcomm.com/internet-of-things/products/q6-series/qcm6490) | Adreno GLES path and 10 Hz scan test | BSP integration and sustained clocks |

No physical embedded targets were tested. A credible next trial would log a fixed route for 30 minutes at thermal equilibrium with a named board, display, driver and power mode. The 60 and 30 FPS targets are design budgets. See [the measured desktop run](Measurements.md) for what was actually observed.
