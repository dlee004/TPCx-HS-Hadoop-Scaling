#!/bin/bash
# Prepare the official TPCx-HS kit on the master node. Run once per cluster.
# Usage: bash setup_kit.sh [KIT_ZIP] [NUM_TASKS]
#   KIT_ZIP    the kit zip from tpc.org (default ~/tpcxhs-kit.zip)
#   NUM_TASKS  value for NUM_MAPS and NUM_REDUCERS (default 24)
#
# The kit itself is not in this repository (TPC license). This script applies our changes
# to the copy you downloaded:
#   Benchmark_Parameters.sh  HADOOP_USER and HDFS_USER -> current user, NUM_MAPS and NUM_REDUCERS -> NUM_TASKS
#   TPCx-HS-master.sh        adds size options 1g (1 GB) and 10g (10 GB) next to the kit's own options
# The compute jar (TPCx-HS-master_MR2.jar) and the scoring code are not modified.
set -e

KIT_ZIP=${1:-$HOME/tpcxhs-kit.zip}
NUM_TASKS=${2:-24}

[ -d "$HOME/tpcxhs-kit" ] || unzip -q "$KIT_ZIP" -d "$HOME/tpcxhs-kit"
KIT=$(dirname "$(find "$HOME/tpcxhs-kit" -name TPCx-HS-master.sh | head -1)")
cd "$KIT"

cp -n Benchmark_Parameters.sh Benchmark_Parameters.sh.orig
cp -n TPCx-HS-master.sh TPCx-HS-master.sh.orig

sed -i -e "s/^HADOOP_USER=.*/HADOOP_USER=$USER/" \
       -e "s/^HDFS_USER=.*/HDFS_USER=$USER/" \
       -e "s/^NUM_MAPS=.*/NUM_MAPS=$NUM_TASKS/" \
       -e "s/^NUM_REDUCERS=.*/NUM_REDUCERS=$NUM_TASKS/" Benchmark_Parameters.sh

if ! grep -q '1g) hssize' TPCx-HS-master.sh; then
sed -i '/case \$sze in/r /dev/stdin' TPCx-HS-master.sh << 'EOF'
                                1g) hssize="10000000"
                                   prefix="1GB"
                                     ;;
                                10g) hssize="100000000"
                                   prefix="10GB"
                                     ;;
EOF
fi

which bc > /dev/null || sudo apt-get install -y bc
sudo -u hdfs hdfs dfs -mkdir -p "/user/$USER"
sudo -u hdfs hdfs dfs -chown "$USER" "/user/$USER"

echo "kit:     $KIT"
echo "hadoop:  $(hadoop version | head -1)"
echo "java:    $(java -version 2>&1 | head -1)"
grep -E "^(HADOOP_USER|HDFS_USER|NUM_MAPS|NUM_REDUCERS)=" Benchmark_Parameters.sh
grep -c '1g) hssize' TPCx-HS-master.sh > /dev/null && echo "size options 1g and 10g added"
