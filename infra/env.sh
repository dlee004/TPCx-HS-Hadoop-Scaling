# Shared settings for the infra scripts. Edit here, or override with environment variables.
PROJECT_ID=${PROJECT_ID:-tpcx-hs-team11}
REGION=${REGION:-asia-northeast3}
CLUSTER=${CLUSTER:-tpcxhs-cluster}
BUCKET=${BUCKET:-gs://tpcxhs-team11-results}

# Dataproc chooses the zone inside the region, so look it up instead of hard-coding it.
cluster_zone() {
  gcloud dataproc clusters describe "$CLUSTER" --region="$REGION" \
    --format="value(config.gceClusterConfig.zoneUri)" | awk -F/ '{print $NF}'
}
