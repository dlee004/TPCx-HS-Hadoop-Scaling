#!/bin/bash
# Copy the TPCx-HS kit zip and this repository's scripts to the master node, then open a shell there.
# Usage: bash infra/copy_to_master.sh path/to/TPCx-HS-kit.zip
set -e
source "$(dirname "$0")/env.sh"

KIT_ZIP=${1:?give the path of the TPCx-HS kit zip downloaded from tpc.org}
ZONE=$(cluster_zone)
REPO_ROOT="$(dirname "$0")/.."

gcloud compute scp "$KIT_ZIP" "$CLUSTER-m:~/tpcxhs-kit.zip" --zone="$ZONE"
gcloud compute scp "$REPO_ROOT"/scripts/*.sh "$CLUSTER-m:~" --zone="$ZONE"
gcloud compute ssh "$CLUSTER-m" --zone="$ZONE"
