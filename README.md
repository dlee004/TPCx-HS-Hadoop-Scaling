# TPCx-HS-Hadoop-Scaling: Building and Scaling a Hadoop Sort Benchmark System on Google Cloud

This repository contains our end-to-end big data system for the **TPCx-HS** benchmark and the scalability study we ran on it: how the cluster is defined, how the official TPC kit is prepared and run, and the raw results of every run.

TPCx-HS measures how fast a distributed system can generate, sort and validate a large dataset of 100-byte records. We built an Apache Hadoop cluster (HDFS, YARN, MapReduce) on Google Cloud Dataproc, ran the official TPCx-HS kit v2.0.3 on it, and measured how performance changes as the cluster grows from 3 to 5 worker nodes and the data grows from 1 GB to 100 GB.

**Main results**

* With 10 GB of data, going from 3 to 5 workers speeds the benchmark up 1.58x out of an ideal 1.67x (95% efficiency). With 1 GB it reaches only 1.32x (79%), because fixed per-job costs dominate small inputs.
* Throughput rises about 5x from 1 GB to 10 GB and then levels off at 100 GB (HSph@SF 0.0551 to 0.0495 on 5 workers), where disk and network become the limit.
* The sort phase takes two thirds to three quarters of the run time and scales exactly with the worker count; validation scales least because it ends in a single reducer.

> All results are from an unofficial, scaled-down experiment. They are not audited and cannot be compared with published TPC results. See [Differences from an official run](#differences-from-an-official-run).

## System Design

The system is a single Google Cloud Dataproc cluster in the Seoul region with one master node and three to five worker nodes. The master runs the HDFS NameNode, which records where every data block is stored, and the YARN ResourceManager, which assigns tasks to the workers; the TPCx-HS kit is launched from the master. Each worker runs an HDFS DataNode, which stores blocks on its local disk, and a YARN NodeManager, which executes map and reduce tasks.

Data flows through the cluster in three steps. HSGen writes the generated records straight into HDFS as 128 MB blocks, each replicated on three workers. HSSort reads every block on a worker that holds it, shuffles the records over the network so that each reducer receives one key range, and writes the sorted ranges back to HDFS. HSValidate then reads the sorted output and checks that the order holds within and across files.

| Layer | Component | Role | Runs on |
| --- | --- | --- | --- |
| Benchmark | TPCx-HS kit v2.0.3 | Runs HSGen, HSSort and HSValidate twice and computes HSph@SF | Master |
| Compute | Hadoop MapReduce | Splits each job into map and reduce tasks executed in parallel | Workers |
| Resource management | YARN | ResourceManager assigns CPU and memory; NodeManagers run the tasks | Master, workers |
| Storage | HDFS | Stores data in 128 MB blocks with 3 replicas each | Master (NameNode), workers (DataNode) |

| Item | Value |
| --- | --- |
| Platform | Google Cloud Dataproc, region asia-northeast3 (Seoul) |
| Software | Dataproc image 2.2 (Debian 12), Apache Hadoop 3.3.6, OpenJDK 11 |
| Nodes | 1 master and 3 to 5 workers, all e2-standard-2 (2 vCPU, 8 GB) |
| Worker disk | 350 GB pd-standard (100 GB in Milestone 2) |
| HDFS replication | 3, as required by TPCx-HS |
| Reducers | 24 |

Design choices:

* **Hadoop MapReduce** because TPCx-HS is derived from Hadoop TeraSort and the official kit ships a MapReduce jar.
* **At least 3 workers** because HDFS cannot keep more replicas than it has DataNodes.
* **Small nodes** because the Google Cloud free trial allows 12 vCPUs in total: 1 master and up to 5 workers.
* **350 GB pd-standard disks** because standard disks get faster with size, and 5 workers at 350 GB still fit the 2048 GB disk quota. With 100 GB disks in Milestone 2 one run sorted four times slower than its twin.
* **24 reducers**, about 4 per worker vCPU at 3 workers, instead of the kit default of 768 meant for large clusters.

## Repository Structure

```
.
├── README.md
├── figure/                architecture diagram and result figures
├── workload/              TPCx-HS: dataset, operations, metric, run rules
├── infra/                 create, resize and delete the Dataproc cluster (run in Cloud Shell)
├── scripts/               prepare the kit and run experiments (run on the master node)
└── results/
    ├── m2/                Milestone 2: build and functional validation
    └── m3/                Milestone 3: scalability results, CSV tables, logs, figure script
```

## Workload

TPCx-HS has no queries: each run generates the data into HDFS, sorts it, and validates the sorted output. Details of the record format, scale factors, phases and metric are in [workload/README.md](workload/README.md).

## Getting Started

### Prerequisites

* A Google Cloud project (the free trial is enough).
* The **TPCx-HS kit v2.0.3** from [tpc.org](https://www.tpc.org/tpc_documents_current_versions/current_specifications5.asp), downloaded after accepting the TPC EULA. **The kit is not included in this repository**, because the TPC license does not allow redistribution. Our changes to it are applied by `scripts/setup_kit.sh`.

All commands below start in [Cloud Shell](https://shell.cloud.google.com), so nothing has to be installed locally. Project, region, cluster and bucket names are set in `infra/env.sh`.

### 1. Prepare the project and create the cluster

```bash
git clone https://github.com/dlee004/TPCx-HS-Hadoop-Scaling.git
cd TPCx-HS-Hadoop-Scaling
bash infra/grant_permissions.sh      # once per project: APIs, service account roles, result bucket
bash infra/create_cluster.sh 3 350   # 3 workers, 350 GB disks; about 5 minutes
```

### 2. Copy the kit and scripts to the master, then prepare the kit

```bash
bash infra/copy_to_master.sh ~/TPCx-HS-kit.zip   # opens a shell on the master
bash setup_kit.sh                                # on the master
```

### 3. Run

One experiment (two benchmark runs) at the current cluster size:

```bash
nohup bash run_experiment.sh 10g > /dev/null 2>&1 &   # 1g, 10g, 1 (100 GB) or 2 (1 TB)
cat ~/results/w3_10gb/summary.txt                     # when it has finished
```

Or the full Milestone 3 plan, unattended. It resizes the cluster itself and backs everything up to Cloud Storage, so you can log out:

```bash
nohup bash run_all.sh > /dev/null 2>&1 & disown
```

Progress, from Cloud Shell:

```bash
gcloud storage cat gs://tpcxhs-team11-results/run_all.log
```

Without the kit, `bash run_tera.sh 1g 10000000` checks the cluster with Hadoop's built-in TeraGen, TeraSort and TeraValidate.

### 4. Clean up

```bash
bash infra/delete_cluster.sh
```

The cluster also deletes itself after 2 idle hours.

## Results

### Milestone 3: scalability

| Workers | 1 GB | 10 GB | 100 GB |
| --- | --- | --- | --- |
| 3 | 448 s, 0.0080 | 1035 s, 0.0347 | |
| 4 | 362 s, 0.0099 | 797 s, 0.0451 | |
| 5 | 340 s, 0.0105 | 653 s, 0.0551 | 7269 s, 0.0495 |

Total time and HSph@SF of the reported (slower) run. All 14 runs passed generate, sort and validate.

<p>
<img src="figure/fig1_speedup.png" width="49%">
<img src="figure/fig2_throughput_vs_size.png" width="49%">
</p>

![phase breakdown](figure/fig3_phase_breakdown_10gb.png)

Full analysis, tables and logs: [results/m3](results/m3/README.md).

### Milestone 2: functional validation

The official kit at 1 GB on 3 workers (100 GB disks) passed both runs with HSph@SF 0.0079. Details: [results/m2](results/m2/README.md).

## Differences from an official run

| Item | Official | This project |
| --- | --- | --- |
| Data size | 1 TB or larger | 1 GB to 100 GB |
| Kit script | Unmodified | 1 GB and 10 GB size options added to `TPCx-HS-master.sh` |
| Kit parameters | Site-specific | User set to our account, 24 map and reduce tasks |
| Cluster validation suite | Run | Skipped (`clush` not installed) |
| Audit and pricing | Required | Not done |

The compute jar (`TPCx-HS-master_MR2.jar`) and the scoring logic were not modified. The md5 checksums the kit prints are kept in every result log.

## Team

Team 11, CAS4121.01-00 Big Data course (Yonsei University, Fall 2026): June Young Kong, Jiwan Mun, Junhyeok Yang, Donguk Lee, Jiwon Lee.

## License

The scripts and documentation in this repository are released under the [MIT License](LICENSE). TPC, TPCx-HS and HSph are trademarks of the Transaction Processing Performance Council; the TPCx-HS kit is distributed by the TPC under its own license and is not part of this repository.
