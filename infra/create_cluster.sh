#!/bin/bash
# Create the Dataproc cluster. Run in Cloud Shell.
# Usage: bash infra/create_cluster.sh [NUM_WORKERS] [WORKER_DISK_GB]
#   Milestone 3 (default): 3 workers, 350 GB disks
#   Milestone 2 baseline : bash infra/create_cluster.sh 3 100
# Every node is e2-standard-2 (2 vCPU, 8 GB). The free trial allows 12 vCPUs in total,
# so the cluster can grow to 5 workers. 350 GB per worker keeps 5 workers inside the
# 2048 GB standard-disk quota of the free trial.
set -e
source "$(dirname "$0")/env.sh"

NUM_WORKERS=${1:-3}
WORKER_DISK_GB=${2:-350}

gcloud dataproc clusters create "$CLUSTER" \
  --region="$REGION" \
  --master-machine-type=e2-standard-2 \
  --master-boot-disk-size=100 \
  --num-workers="$NUM_WORKERS" \
  --worker-machine-type=e2-standard-2 \
  --worker-boot-disk-type=pd-standard \
  --worker-boot-disk-size="$WORKER_DISK_GB" \
  --properties=hdfs:dfs.replication=3 \
  --enable-component-gateway \
  --max-idle=2h

echo "image: $(gcloud dataproc clusters describe "$CLUSTER" --region="$REGION" --format="value(config.softwareConfig.imageVersion)")"
echo "zone : $(cluster_zone)"
