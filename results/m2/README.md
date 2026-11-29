# Milestone 2: system build and functional validation

Date: 2026-11-02. Goal: show that the cluster runs the full TPCx-HS pipeline end to end.

## Configuration

| Item | Value |
| --- | --- |
| Cluster | 1 master, 3 workers, all e2-standard-2 (2 vCPU, 8 GB) |
| Disk | 100 GB pd-standard per node |
| Image | Dataproc 2.2.88-debian12 (Hadoop 3.3.6, Java 11) |
| Zone | asia-northeast3-a |
| Map / reduce | 24 / 24 |

## Official kit, 1 GB

Both runs passed `HSGen`, `HSSort` and `HSValidate`.

| Run | HSGen (s) | HSSort (s) | HSValidate (s) | Total (s) | HSph@SF |
| --- | --- | --- | --- | --- | --- |
| 1 | 124.5 | 203.9 | 104.1 | 451 | **0.0079** (reported) |
| 2 | 108.1 | 205.5 | 102.6 | 434 | 0.0082 |

Log: [`logs/kit_w3_1gb.log`](logs/kit_w3_1gb.log)

## Data placement check

| Data | Records | Size | With replicas | Average replication |
| --- | --- | --- | --- | --- |
| 1 GB | 10,000,000 | 953.7 MiB | 2.8 GiB | 3.0 |
| 10 GB | 100,000,000 | 9.3 GiB | 27.9 GiB | 3.0 |

## Sanity check with Hadoop TeraSort (before the kit)

`scripts/run_tera.sh`, same cluster. TeraSort does not report a score, so HSph@SF here is computed by us with the TPCx-HS formula (truncated to four decimals like the kit). Total is the sum of the three phases and leaves out the kit's data checks, so these values are not directly comparable to the kit results above.

| Data | Run | Gen (s) | Sort (s) | Validate (s) | Total (s) | HSph@SF | Checksum |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 GB | 1 | 94.7 | 137.9 | 55.3 | 287.9 | 0.0125 | 4c49607ac53602 |
| 1 GB | 2 | 82.4 | 126.3 | 66.9 | 275.6 | 0.0130 | 4c49607ac53602 |
| 10 GB | 1 | 175.2 | 552.6 | 89.9 | 817.7 | 0.0440 | 2fafbaf537afd49 |
| 10 GB | 2 | 170.9 | 2129.6 | stopped | | | |

The second 10 GB run sorted almost four times slower than the first with the same configuration, and we stopped it. We attribute this to the I/O limits of small (100 GB) standard persistent disks; Milestone 3 uses 350 GB disks and its runs stayed within about 5% of each other.

Logs: [`logs/`](logs)
