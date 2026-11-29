#!/bin/bash
# One-time setup for a new Google Cloud project. Run in Cloud Shell.
#  1. Enables the Dataproc and Compute Engine APIs.
#  2. Gives the default compute service account the roles it needs:
#     roles/dataproc.worker          required to create a cluster at all
#     roles/dataproc.editor          lets scripts/run_all.sh resize the cluster from the master
#     roles/iam.serviceAccountUser   needed together with dataproc.editor to add workers
#     roles/storage.objectAdmin      lets the master back results up to Cloud Storage
#  3. Creates the Cloud Storage bucket used for result backups.
set -e
source "$(dirname "$0")/env.sh"

gcloud config set project "$PROJECT_ID"
gcloud config set dataproc/region "$REGION"
gcloud services enable dataproc.googleapis.com compute.googleapis.com

PROJECT_NUMBER=$(gcloud projects describe "$PROJECT_ID" --format="value(projectNumber)")
SA="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"
for ROLE in roles/dataproc.worker roles/dataproc.editor roles/iam.serviceAccountUser roles/storage.objectAdmin; do
  gcloud projects add-iam-policy-binding "$PROJECT_ID" \
    --member="serviceAccount:$SA" --role="$ROLE" --condition=None > /dev/null
  echo "granted $ROLE"
done

gcloud storage buckets create "$BUCKET" --location="$REGION" || echo "bucket $BUCKET already exists"
