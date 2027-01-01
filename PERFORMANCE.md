# Pipe Down 0.16 performance check

These are frame times for the 3D scene alone. Lower values are better. The fixed camera paths use Godot 4.4.1 Forward+ with Vulkan on an RTX 4060 Laptop GPU at 1440 × 810, high graphics, frame cap and VSync off. Each column uses the second pass of the same benchmark, with 16 settling frames followed by 48 samples per view. This is a short local measurement. Live matches also run the HUD, audio, network and simulation.

| Camera | Median ms in 0.15 | Median ms in 0.16 | 95th percentile ms in 0.15 | 95th percentile ms in 0.16 |
| --- | ---: | ---: | ---: | ---: |
| Orc base | 6.05 | 3.87 | 7.18 | 4.39 |
| Driving | 4.39 | 3.09 | 4.80 | 3.49 |
| FPV | 4.37 | 2.96 | 5.01 | 3.44 |
| Drain | 3.00 | 1.73 | 3.39 | 2.20 |
| Washhouse Row | 5.36 | 4.78 | 7.06 | 5.23 |
| Town square | 3.94 | 4.02 | 5.15 | 4.22 |
| Cellar | 3.54 | 2.10 | 4.03 | 2.55 |

The square's median rose by 0.08 ms in this run. The slower frames improved in all seven scenes. Roadside tree batches now cover smaller areas so the renderer can skip individual sections and use cheaper distant trees. This increased driving draw calls from 367 to 758 while reducing submitted primitives from 10.6 million to 4.1 million per frame. On CPU-limited PCs the tradeoff may differ.

## Reproduce the comparison

Use the commands in the [README](README.md#check-rendering-performance). For the baseline, copy the same `work/perf.gd` into a checkout of `v0.15`. Keep the window size, graphics hardware and power settings constant. Run several times to distinguish small changes from normal variation.

The headless `perf_test.gd` compares 2,000 queries against the previous full rectangular collision search and 288 nearby prop queries against a complete scan. It also checks courtyard detail transitions and flag unlocks. The complete two-round `verify.gd` bot simulation produced identical logs in both versions.
