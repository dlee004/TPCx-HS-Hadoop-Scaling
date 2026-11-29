# Milestone 3: performance and scalability

Date: 2026-11-28 to 2026-11-29. The whole plan ran unattended with `scripts/run_all.sh`.

## Setup

Only two things change between experiments: **the number of workers** and **the data size**.

| Item | Value |
| --- | --- |
| Workers | 3, 4, 5 (5 is the maximum under the 12 vCPU free-trial quota) |
| Data size | 1 GB, 10 GB, 100 GB (100 GB at 5 workers only) |
| Fixed | e2-standard-2 nodes, 350 GB pd-standard per worker, HDFS replication 3, 24 reducers |
| Image | Dataproc 2.2.90-debian12, Hadoop 3.3.6, OpenJDK 11.0.30 |
| Zone | asia-northeast3-c |
| Runs | Two per configuration (kit rule); the slower one is reported |

All 14 runs passed `HSGen`, `HSSort` and `HSValidate`.

## Reported results

| Workers | 1 GB | 10 GB | 100 GB |
| --- | --- | --- | --- |
| 3 | 448 s, 0.0080 | 1035 s, 0.0347 | |
| 4 | 362 s, 0.0099 | 797 s, 0.0451 | |
| 5 | 340 s, 0.0105 | 653 s, 0.0551 | 7269 s, 0.0495 |

Each cell is total time and HSph@SF. Every run, with per-phase times: [`m3_all_runs.csv`](m3_all_runs.csv). Reported runs with speedup and efficiency: [`m3_reported.csv`](m3_reported.csv). Raw kit logs: [`logs/`](logs).

## Findings

### 1. 10 GB scales almost linearly; 1 GB does not

![speedup](../../figure/fig1_speedup.png)

| Workers | Ideal | 10 GB speedup | Efficiency | 1 GB speedup | Efficiency |
| --- | --- | --- | --- | --- | --- |
| 4 | 1.33x | 1.30x | 97% | 1.24x | 93% |
| 5 | 1.67x | 1.58x | 95% | 1.32x | 79% |

Speedup is the 3-worker total time divided by the N-worker total time; efficiency is speedup divided by N/3. At 1 GB each job has little work, so the fixed cost of starting and finishing jobs (job submission, container allocation, JVM start, the kit's data checks) takes a growing share as workers are added.

### 2. Throughput rises with data size, then levels off

![throughput](../../figure/fig2_throughput_vs_size.png)

At 5 workers, HSph@SF rises about 5x from 1 GB to 10 GB as the fixed costs are amortized, then stays flat or dips slightly at 100 GB (0.0551 to 0.0495). Once the data is large enough, the cluster is bounded by disk and network throughput rather than by overhead; it sustains roughly 50 GB per hour of generate, sort and validate.

### 3. Sorting dominates and scales best; validation scales least

![phases](../../figure/fig3_phase_breakdown_10gb.png)

| Phase (10 GB) | 3 workers | 5 workers | Speedup |
| --- | --- | --- | --- |
| HSGen | 201.7 s | 130.6 s | 1.54x |
| HSSort | 685.7 s | 411.7 s | 1.67x |
| HSValidate | 130.7 s | 93.9 s | 1.39x |

`HSSort` is two thirds of the time at 10 GB and three quarters at 100 GB, and it speeds up exactly in proportion to the workers. `HSValidate` speeds up least because it ends in a single reducer, a serial part that more workers cannot shorten.

## Notes

* **Run-to-run variation.** Every configuration stayed within about 5% between its two runs except 100 GB (10.7%, 6569 s vs 7269 s). Almost all of that difference is in `HSGen` (14.5 min vs 22.9 min); `HSSort` differed by 3%.
* **Map task count.** `NUM_MAPS=24` controls `HSGen` only. In `HSSort` the map count follows the number of HDFS blocks: 24 at 1 GB, about 96 at 10 GB, 744 at 100 GB.
* **Reducer count.** Logs show 25 to 28 launched reduce tasks for 24 configured: the extra ones are speculative or retried attempts.
* **Disk headroom.** 100 GB at 3 workers would need about 80% of each 350 GB disk, so it was left out.

## Reproduce the figures

```bash
python3 results/m3/make_figures.py
```
