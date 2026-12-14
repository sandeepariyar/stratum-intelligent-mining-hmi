# STRATUM · Intelligent Underground Operations

An interactive underground load–haul–dump simulator for a fictional battery-electric loader. Built with C++17, Qt Quick, Qt Quick 3D, QML, custom GLSL materials and CMake. The browser build runs the Qt application in WebAssembly.

[Launch the Qt simulator](https://stratum-intelligent-mining-hmi.pages.dev/simulator) · [Explore the case study](https://stratum-intelligent-mining-hmi.pages.dev/) · [Read the measurements](docs/Measurements.md)

![Loaded E16 reversing at the crossover](docs/haul.webp)

## Try a cycle

1. Open **Operations** and select **Start mission**. Tap **1×** twice for 5× playback.
2. While the machine is approaching the face, open **Mission** and select **Block crosscut C6**. Watch the route change after loading. The restricted spur remains excluded.
3. Switch to **Perception**, change the density and scan rate, and compare the camera guides with the scanned boundary.
4. In **Diagnostics**, interrupt the link. The last machine pose stays visible, live readings become unavailable and motion stops. Clear the fault and explicitly resume.
5. In **Digital twin**, drag to orbit, use the wheel to zoom, select a component, explode the assembly or inspect it in clay. Manual bucket control is available during travel or after a task. It pauses travel.
6. In **Validation**, compare rendering profiles or replay recorded inputs. Reset clears the input tape. The top-right controls select reduced motion and a high-visibility UI theme.

The simulated stop is a local latch. The application cannot command industrial equipment. No field trials, machinery certification or embedded hardware qualification have been performed.

## Build in Qt Creator

Open the root CMakeLists.txt. Choose a Qt 6.11.2 desktop kit with Quick 3D and Shader Tools. Configure a Release build and run Stratum. All generated meshes are checked in. No Python or Blender installation is needed for normal builds.

From a shell configured for Qt, CMake, Ninja and the compiler:

```sh
qt-cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build build --parallel 4
ctest --test-dir build --output-on-failure
```

On Windows use the matching qt-cmake.bat. A MinGW 13.1.0 build was verified with the 64-bit Qt 6.11.2 kit. For a portable directory copy Stratum.exe into an empty folder and run the matching windeployqt with --release --no-opengl-sw --no-translations --qmldir ui and the copied executable path.

## Engineering evidence

- [Research, diagrams, transforms and design decisions](docs/Engineering.md)
- [Measured geometry and frame intervals](docs/Measurements.md)
- [Raw 1920 × 1080 data](docs/bench-1920.json) and [1280 × 800 data](docs/bench-1280.json)
- [Regression tests](tests/check.cpp) and [third-party provenance](THIRD_PARTY.md)

The following desktop-only switches write evidence to the working directory. Use an empty results directory to keep previous measurements.

| Switch | Action |
| --- | --- |
| --proof | Capture fixed scenario poses in all workspaces. Use a display that supports 1920 × 1080. |
| --benchmark | Record three follow-view samples in bench-1920.json. |
| --benchmark --small | Repeat at 1280 × 800. |
| --endurance | Execute one complete mission at 5× and report working set and P95 every two seconds. |
| --endurance --repeat | Run three consecutive missions at 5x without restarting the process. |
| --capture | Save one native window capture to frame.png. |

Set QSG_INFO=1 to identify the actual graphics adapter. Set STRATUM_BENCH_DEVICE to that verified label before recording. On Windows set QT_FORCE_STDERR_LOGGING=1 to collect diagnostic messages. Run python tools/report.py RESULTS_DIRECTORY after both benchmark runs to update the measurement tables. The automated test covers the normal and blocked cycle, restricted passage, packet rejection, holds, manual motion, delayed replay, ray budgets, stale suppression and discharge geometry.

## Offline asset pipeline

Use a virtual environment and a private build-art directory. These commands overwrite generated assets. Only unpickle trusted intermediate files generated locally.

```sh
python -m pip install -r tools/requirements.txt
mkdir build-art
python tools/loader.py build-art/model.pkl
blender -b --factory-startup --python-exit-code 1 --python tools/bake.py -- build-art/model.pkl build-art/baked.pkl
python tools/export.py build-art/baked.pkl
python tools/mine.py
```

The Python builder generates three detail levels from common pin locations. Blender bakes ambient occlusion. Surface data uses a big-endian size followed by a zlib stream, two little-endian 32-bit counts, 20-byte packed vertices and 32-bit indices. Geometry is expanded into a GPU-friendly float layout by Surface. The offline survey stores paths and collision outlines for both routing and perception.

## WebAssembly

Activate Emscripten 4.0.7 and the matching Qt 6.11.2 single-thread WASM kit. Point QT_HOST_PATH at a desktop installation of the same Qt version. Use the WASM kit's qt-cmake and keep the output directory outside the source tree.

```sh
qt-cmake -S . -B build-web -G Ninja -DCMAKE_BUILD_TYPE=Release -DQT_HOST_PATH=/path/to/desktop/Qt
cmake --build build-web --parallel 4
python tools/site.py build-web build-site
python -m http.server 8080 --bind 127.0.0.1 --directory build-site
```

Open http://127.0.0.1:8080/ in a desktop browser with WebGL 2 and DecompressionStream support. The static package uses a compressed WASM module and needs an HTTP origin. The application itself requires no remote telemetry service. Web defaults to the Industrial profile. Windows process memory, benchmark switches and capture switches are unavailable in the browser.

## Scope

This is a technical portfolio project by Sandeep Pariyar. The machine is an original design study with simplified kinematics, a procedural mine and synthetic measurements. The engineering notes distinguish implemented behavior from deployment candidates. Original work is licensed under [GPL-3.0-only](LICENSE).
