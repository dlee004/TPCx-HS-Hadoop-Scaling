#!/bin/bash
# Delete the cluster. Results backed up to the bucket are kept.
# The cluster also deletes itself after 2 idle hours (--max-idle=2h).
source "$(dirname "$0")/env.sh"
gcloud dataproc clusters delete "$CLUSTER" --region="$REGION" --quiet
