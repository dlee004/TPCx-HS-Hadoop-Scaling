#!/bin/bash
# Show the quotas that limit the cluster size.
# Free trial values we saw: CPUS_ALL_REGIONS 12, DISKS_TOTAL_GB 2048, SSD_TOTAL_GB 250.
source "$(dirname "$0")/env.sh"

gcloud compute project-info describe --flatten="quotas[]" \
  --format="value(quotas.metric,quotas.limit,quotas.usage)" | grep CPUS_ALL_REGIONS
gcloud compute regions describe "$REGION" --flatten="quotas[]" \
  --format="value(quotas.metric,quotas.limit,quotas.usage)" \
  | grep -E "^(CPUS|E2_CPUS|DISKS_TOTAL_GB|SSD_TOTAL_GB)\s"
