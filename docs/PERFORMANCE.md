# Runtime migration measurements and review

## Method

Local Lua 5.1 fixtures compare QuestTogether `bf4081ce` and ChocolateBars `ec450f7` with the migrated runtime. The ChocolateBars baseline already includes stance layers and MaxDps. Both clients embed LibChev `3e158b0e0d67`. Timings are process CPU per simulated second. A change of 1 ms/s is one millisecond of CPU time in one second of simulation. Hardware, active addon combinations, client API overhead and frame pacing affect in-game results.

Run from the relevant checkout. To reproduce the baseline, use a separate worktree at the stated commit and copy just the corresponding benchmark scripts from the migrated checkout. Use the same Lua 5.1 interpreter with LuaBitOp and the same machine. Keep the game-linked checkout in place.

```sh
# QuestTogether
bash scripts/benchmark_runtime.sh
lua5.1 scripts/benchmark_runtime.lua network 20 60 120 65 detail solo regional
lua5.1 scripts/benchmark_pair.lua ../chocolatebars

# ChocolateBars
lua5.1 scripts/benchmark_runtime.lua
```

## QuestTogether

The table measures the coordinator including nested work, per simulated client, over ten seconds after 45–65 seconds of warm-up. The harness also times ingress separately. The two- and five-player parties have 30 quests per player with mixed objective counts. The five-player case uses the CPU profiling clock for budget enforcement. The other runs use the default fixture clock. The harness invokes the frame handler even on idle frames to measure its fast exit. Native timer suspension has a separate deterministic test.

All pairs of numbers read **baseline → migrated**. Frame percentiles are CPU microseconds per coordinator invocation. Calls/s counts the communication coordinator only.

| Clients | FPS | CPU ms/s | p95 µs | p99 µs | Calls/s |
| --- | ---: | ---: | ---: | ---: | ---: |
| Solo | 60 | 3.90 → 1.24 | 166 → 57 | 789 → 666 | 60 → 5.80 |
| Party of 2 | 60 | 7.76 → 3.42 | 708 → 265 | 820 → 438 | 60 → 16.00 |
| Party of 5 | 60 | 51.90 → 22.27 | 4477 → 1060 | 5176 → 1386 | 55.32 → 35.00 |
| Mesh of 20 | 60 | 15.76 → 9.08 | 542 → 723 | 1129 → 1535 | 60 → 15.13 |
| Solo | 144 | 6.97 → 1.98 | 87 → 49 | 208 → 311 | 144 → 5.80 |
| Party of 2 | 144 | 14.14 → 2.91 | 139 → 131 | 812 → 211 | 144 → 18.95 |
| Party of 5 | 144 | 77.88 → 29.65 | 754 → 602 | 3979 → 878 | 139 → 60.98 |
| Mesh of 20 | 144 | 34.04 → 15.01 | 469 → 605 | 707 → 974 | 144 → 26.77 |

The two-player run finished with all 30 remote entries on each side. In the five-player run, each client had 120 remote records. Mean filled entries at the sample boundary went from 20.6 to 24.4 at 60 FPS and 21.4 to 23.0 at 144 FPS. Accepted submissions stayed at 3.78 and 3.82 per second respectively. Full convergence takes longer than this sample. The fixture lacks native channel ordering and reports one ordering warning per client in both runs. Submission counts alone do not establish remote receipt.

### Tail latency and network coverage

The short 20-peer runs used less CPU and had slower tail frames. They also sampled fewer visible locations. Extending the 60 FPS window to 120 seconds reduced CPU from 27.32 to 10.68 ms/s, p95 from 796 to 661 µs and p99 from 1225 to 1164 µs. Worst frames remained expensive at 15.48 and 14.42 ms. Mean neighbors were 7.6 → 7.7, accepted packets/s 1.62 → 1.59 and visible map dots 5.8 → 5.2. Active work and sampling times vary with scheduling. These measurements leave open a possible discovery or freshness tradeoff. Check coverage and slow frames on a populated realm before release. The normal and reverse-order network suites exercise loss, authentication, retransmission, movement, privacy changes and recovery.

### Allocation and work avoided

Allocation is the change in Lua heap while collection is stopped over a short sample. It estimates allocation pressure. It does not measure retained memory. Time is the median of five runs in µs per call.

| Workload | Time | KiB per call |
| --- | ---: | ---: |
| 120 fresh objective records | 2815.93 → 0.53 | 2.21 → 0.00 |
| Closed world map with 100 map-only peers | 1019.97 → 7.59 | 2.60 → 0.46 |
| Unrelated tooltip with FlareUI | 1572.70 → 9.41 | 276.66 → 1.88 |
| 24 minimap markers | 373.39 → 132.30 | 8.18 → 8.17 |
| Four stationary streams | 121.53 → 30.94 | 1.76 → 1.76 |
| Forced drain of 24 blocked regional packets | 383.14 → 99.73 | 3.93 → 2.81 |

Fresh-cache probes made zero ignore and normalization calls, down from 600 and 720. An unrelated tooltip caused zero tracker rebuilds, down from one. The forced transport probe bypasses the scheduler. Expiry checks still cost time if called manually. In normal operation the coordinator skips drains while credit or a retry deadline blocks sending.

## ChocolateBars

Eight visible spell assignments, two cooldown events and two usability events per simulated frame for ten seconds. Full refreshes count calls to `refreshHUD`. Per-frame allocation uses 100 additional frames with garbage collection suspended.

| FPS | CPU ms/s | p95 µs | p99 µs | Full refreshes | KiB/frame |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 60 | 10.18 → 3.31 | 215 → 94 | 261 → 118 | 600 → 0 | 15.81 → 5.02 |
| 144 | 23.67 → 6.37 | 213 → 78 | 278 → 91 | 1440 → 0 | 15.81 → 5.02 |

`tests/reactive.lua` also queues 100 events before one drain. The HUD receives one cooldown and one usability update. Disable during combat leaves the active configuration intact until combat ends, then clears the range job and overrides. Logout cancels a pending editor effect.

## Together

`benchmark_pair.lua` loads both actual addon manifests into one Lua VM with separate native fixtures. It runs two communicating QT peers and one active ChocolateBars assignment, then stops ChocolateBars with jobs of the same key pending in each runtime. Only the QT callback runs. This harness measures the entire simulated frame including fixture overhead.

| FPS | CPU ms/s | p95 µs | p99 µs | KiB/frame |
| ---: | ---: | ---: | ---: | ---: |
| 60 | 6.58 | 401 | 1194 | 4.22 |
| 144 | 8.76 | 270 | 979 | 3.43 |

## Work that remains continuous

- QT samples changing world and native UI state when there is no complete invalidation signal. This includes player position, presence, native tooltips and tracker geometry. Active map pins follow moving or rotating views, and active hover, fades and controller input need timely frames. Several reconciliation deadlines still use 200 ms. Each feature arms its own work. Restricted UI queues and animation drivers have explicit lifetimes.
- Network work can occupy consecutive frames during authentication, budget recovery and active transfers. The mesh reconciliation bound is 200 ms. Admission and send-time policy checks remain synchronous. A parked queue still has deadlines for expiry, retry and available credit.
- ChocolateBars checks range every 350 ms only for relevant assignments or a visible flyout. The input observer samples active key surfaces at up to 60 Hz. Visible drag, resize, peel and feedback animations use native frame callbacks. Spell events without a control ID can still visit every active assignment in the relevant category.
- Each policy file lists the audited native and frame exceptions. State ownership checks cover declared names, conventional feature APIs and direct writes. Existing services retain internal host fields, and static checks cannot prove arbitrary aliasing safe. Per-feature metrics cover scheduled callbacks. Synchronous native work outside those callbacks has separate costs.

## Live acceptance

These are offline results. Use both addons together in the target WoW client to check party joins, quest completion, packet recovery, movement through populated maps, tooltip reuse, controller input, settings changes, secure actions across combat, MaxDps, stance layers and restoring native bindings. Compare `/qt diagnostics` and the ChocolateBars troubleshooting report over similar sessions. Record actual frame times and workload before drawing conclusions about whole-machine CPU or a specific player's setup.
