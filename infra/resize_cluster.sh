#!/bin/bash
# Change the number of primary workers. Disk size and machine type stay the same.
# Usage: bash infra/resize_cluster.sh NUM_WORKERS
set -e
source "$(dirname "$0")/env.sh"
gcloud dataproc clusters update "$CLUSTER" --region="$REGION" --num-workers="${1:?number of workers}"
