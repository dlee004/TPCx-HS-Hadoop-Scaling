#!/bin/bash
# Run the whole Milestone 3 experiment plan unattended on the master node.
# It resizes the cluster itself, runs each experiment, and copies results and a progress
# log to Cloud Storage after every step, so nothing is lost when the idle cluster is deleted.
#
# Requires infra/grant_permissions.sh to have run (dataproc.editor and storage roles).
# Start it in the background and log out:
#   nohup bash run_all.sh > /dev/null 2>&1 & disown
# Watch progress from Cloud Shell:
#   gcloud storage cat gs://tpcxhs-team11-results/run_all.log
#
# Plan (edit PLAN to change it): "workers:size ..."
PLAN=${PLAN:-"3:1g 3:10g 4:1g 4:10g 5:1g 5:10g 5:1"}
REGION=${REGION:-asia-northeast3}
CLUSTER=${CLUSTER:-tpcxhs-cluster}
BUCKET=${BUCKET:-gs://tpcxhs-team11-results}
LOG="$HOME/run_all.log"
HERE="$(cd "$(dirname "$0")" && pwd)"

save()    { gcloud storage cp -r "$HOME/results" "$LOG" "$BUCKET/" > /dev/null 2>&1; }
note()    { echo "[$(TZ=Asia/Seoul date '+%m-%d %H:%M')] $*" >> "$LOG"; save; }
workers() { yarn node -list 2>/dev/null | grep -c RUNNING; }

resize() {
  [ "$(workers)" -eq "$1" ] && return
  note "resize -> $1 workers"
  hdfs dfs -rm -r -skipTrash "/user/$USER/TPCx-HS-benchmark/*" > /dev/null 2>&1
  gcloud dataproc clusters update "$CLUSTER" --region="$REGION" --num-workers="$1" >> "$LOG" 2>&1 \
    || { note "RESIZE FAILED"; exit 1; }
  until [ "$(workers)" -eq "$1" ]; do sleep 20; done
  sleep 60
  note "now $(workers) workers"
}

note "start, plan: $PLAN"
for step in $PLAN; do
  resize "${step%%:*}"
  SIZE="${step##*:}"
  note "run w$(workers) size $SIZE"
  RESULT=$(bash "$HERE/run_experiment.sh" "$SIZE" | tr '\n' ' ')
  note "done w$(workers) size $SIZE | $RESULT"
done
note "ALL DONE"
