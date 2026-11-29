# Workload: TPCx-HS

TPCx-HS (TPC Express Benchmark HS, "Hadoop Sort") is a benchmark from the Transaction Processing Performance Council (TPC). It measures how fast a big data system can **generate, sort and validate** a large dataset. It was derived from Hadoop's TeraSort and stresses the storage, the network and the task scheduling of a distributed cluster much more than its CPUs.

We use kit version **2.0.3** with the **MapReduce** framework (`TPCx-HS-master_MR2.jar`).

## Dataset

The dataset is a sequence of fixed-size 100-byte records written by `HSGen`.

| Field | Size | Content |
| --- | --- | --- |
| Key | 10 bytes | Random bytes. This is the sort key |
| Value | 90 bytes | Row id and filler. Not used for sorting |

The generator is deterministic: the same size always produces the same records, so a run can be reproduced and its checksum compared.

### Scale factor

The size is given as a number of records. The scale factor (SF) is the data size in TB, where 1 TB = 10^12 bytes.

| Size | Records | SF | In the kit |
| --- | --- | --- | --- |
| 1 GB | 10,000,000 | 0.001 | Added by `scripts/setup_kit.sh` |
| 10 GB | 100,000,000 | 0.01 | Added by `scripts/setup_kit.sh` |
| 100 GB | 1,000,000,000 | 0.1 | Option `1`, marked "test purpose only, not a valid Scale Factor" |
| 1 TB | 10,000,000,000 | 1 | Option `2`, the smallest valid scale factor |
| 3 TB to 10 PB | | 3 to 10,000 | Options `3` to `10` |

### Where the data lives

`HSGen` writes directly into HDFS, so unlike database benchmarks such as TPC-H there is no separate loading step. HDFS splits the files into 128 MB blocks and keeps **3 replicas** of every block, as the specification requires. With 3 workers and 3 replicas every worker holds a full copy of the data; with 5 workers each holds about 60%.

## Operations

TPCx-HS has **no SQL queries**. One benchmark run is a fixed pipeline of MapReduce jobs driven by `TPCx-HS-master.sh`:

| Step | Program | What it does |
| --- | --- | --- |
| 0 | cleanup | Deletes the previous run's data and waits 60 s (not timed) |
| 1 | `HSGen` | Generates the records into HDFS (map-only job) |
| 2 | `HSDataCheck` | Checks the size and replication of the generated data |
| 3 | `HSSort` | Sorts all records by key (map, shuffle, reduce) |
| 4 | `HSDataCheck` | Checks the size and replication of the sorted data |
| 5 | `HSValidate` | Checks that the output is globally sorted with no lost or duplicated record, and prints a checksum |

The whole pipeline is executed **twice**, and the slower run is the reported result.

### How the distributed sort works

1. A sample of keys is read to choose range boundaries, one key range per reducer.
2. **Map**: each map task reads one input split, usually on a worker that stores that block (data locality), and tags every record with the range its key falls in. The number of map tasks follows the number of HDFS blocks: in our runs 24 at 1 GB, about 96 at 10 GB and 744 at 100 GB.
3. **Shuffle**: records travel over the network to the worker running the reducer for their range. Every worker sends data to every other worker, which makes this the most expensive phase.
4. **Reduce**: each reducer sorts its range and writes it to HDFS with 3 replicas. We fix the reducer count at 24.

The ranges do not overlap, so concatenating the reducer outputs in order gives one globally sorted dataset. `HSValidate` checks the order inside each output file and across file boundaries, and finishes in a single reducer.

## Metric

The performance metric is **HSph@SF**: how many times per hour the system could process the given scale factor. Higher is better.

```
HSph@SF = SF / (T / 3600)
```

`T` is the elapsed time in seconds from the start of `HSGen` to the end of `HSValidate`, including the data checks. The kit truncates the value to four decimals. Example: 10 GB (SF 0.01) in 653 s gives 0.01 / (653 / 3600) = 0.0551.

The official metric also includes price/performance and an independent audit; neither applies to this project.

## Run rules that matter here

* HDFS replication must be 3 or more.
* Two runs with the same configuration; the slower one is reported.
* `HSGen`, `HSSort` and `HSValidate` must all succeed in both runs.
* A publishable result needs SF 1 (1 TB) or larger. All our runs are below this and are **unofficial**.

## References

* TPCx-HS specification and kit: [tpc.org current specifications](https://www.tpc.org/tpc_documents_current_versions/current_specifications5.asp)
* Milestone 1 report: *Target Data and Workload Analysis of TPCx-HS* (Team 11)
