# STRATUM | Measured results

The desktop benchmark replays the approach to North face 04. Each profile starts at tick 640 and uses the same follow camera. A warm-up precedes each timed window of approximately 5.5 seconds. The host desktop was active.

## Offline geometry budget

Triangle and vertex counts include four placements of the shared tyre and index all loader subassemblies, including optional and hidden parts. Transfer size counts one file per unique assembly within a profile. The executable carries all profiles. The stock hydraulic primitives, routes, perception and animated discharge geometry are outside the offline counts.

| Profile | Loader triangles | Loader vertices | Packed loader bytes | Mine triangles | Mine vertices | Packed mine bytes |
|---|---:|---:|---:|---:|---:|---:|
| High | 46,266 | 67,062 | 319,640 | 30,364 | 69,856 | 521,427 |
| Industrial | 35,008 | 53,358 | 255,601 | 28,364 | 63,856 | 479,302 |
| Lightweight | 21,714 | 34,224 | 164,061 | 23,520 | 50,584 | 385,781 |

Lightweight removes 53.1% of the full loader triangle budget. Silhouette and pivots use the same metre coordinates at every level. The detailed mesh is the reference. All three are indexed and packed.

The mine uses a 512 × 512 RGB relief and variation texture. One RGBA8 allocation would occupy 1 MiB or about 1.33 MiB including mip levels. The loader reuses the same source. Texture residency and reuse depend on the backend. The two custom fragment programs for field operation use vertex finish codes in place of one material per part. The studio adds its own floor program.

## Windows desktop run

Intel UHD Graphics (0x9A60), driver 32.0.101.7085 · Windows 11 Version 26H2 · D3D11 · Qt 6.11.2 · MinGW 13.1 · Release.

### 1920 × 1080

Process entry to first frame swap was 1560 ms at startup, before the test resizes the window.

| Profile | Intervals | FPS | Mean ms | P95 ms | P99 ms | Draw calls | Mesh MiB | Working set MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| High | 315 | 57.5 | 17.38 | 24.80 | 34.85 | 30 | 4.49 | 363.5 |
| Industrial | 329 | 60.1 | 16.64 | 22.20 | 23.40 | 30 | 4.01 | 390.4 |
| Lightweight | 329 | 60.0 | 16.65 | 22.34 | 23.80 | 30 | 3.03 | 398.7 |

### 1280 × 800

Process entry to first frame swap was 1459 ms at startup, before the test resizes the window.

| Profile | Intervals | FPS | Mean ms | P95 ms | P99 ms | Draw calls | Mesh MiB | Working set MiB |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| High | 308 | 56.0 | 17.86 | 32.66 | 35.16 | 30 | 4.49 | 389.9 |
| Industrial | 302 | 55.1 | 18.14 | 34.04 | 36.33 | 30 | 4.02 | 426.5 |
| Lightweight | 321 | 58.6 | 17.07 | 22.41 | 35.10 | 30 | 3.03 | 431.8 |

FPS is 1000 divided by mean frame-swap interval. Percentiles use the lower sorted index. The display is paced near 60 Hz. Short runs and scheduling jitter can move the average slightly above 60. These measurements do not establish an FPS advantage. Draw calls and mesh bytes are Quick 3D snapshots. Working set includes Qt, driver allocations and previously loaded assets. GPU time was unavailable. The raw quick3d array stores draw count, submitted vertices, mesh bytes, API, GPU timing and render timing. Zero GPU timing indicates no reading.

The benchmark approach uses an empty bucket. No embedded hardware, real controller or mine was involved.

## Functional regression

The reference route took 134.58 simulated seconds and the bypass took 166.84. Each returned unloaded to node 4. The test binary also exercises frame validation, restricted routes, stop latching, manual motion, delayed replay, ray budgets, stale point suppression and discharge geometry. See tests/check.cpp.
