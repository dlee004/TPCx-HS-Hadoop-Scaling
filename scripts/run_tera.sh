#!/bin/bash
# Quick cluster check without the TPC kit, using Hadoop's built-in TeraGen, TeraSort and
# TeraValidate (the programs TPCx-HS was derived from). Used in Milestone 2.
# Usage: bash run_tera.sh LABEL ROWS     (one row = 100 bytes)
#   bash run_tera.sh 1g 10000000
#   bash run_tera.sh 10g 100000000
SIZE=${1:?label, e.g. 1g}
ROWS=${2:?number of 100-byte rows}
JAR=/usr/lib/hadoop-mapreduce/hadoop-mapreduce-examples.jar
DIR=/tera/$SIZE
LOG=~/result_${SIZE}_$(date +%m%d_%H%M).log

hdfs dfs -rm -r -f -skipTrash $DIR

echo "== GEN ==" | tee -a $LOG
{ time hadoop jar $JAR teragen $ROWS $DIR/in ; } 2>&1 | tail -3 | tee -a $LOG

echo "== CHECK INPUT ==" | tee -a $LOG
hdfs dfs -du -s -h $DIR/in | tee -a $LOG
hdfs fsck $DIR/in | grep -i "replication" | tee -a $LOG

echo "== SORT ==" | tee -a $LOG
{ time hadoop jar $JAR terasort $DIR/in $DIR/out ; } 2>&1 | tail -3 | tee -a $LOG

echo "== VALIDATE ==" | tee -a $LOG
{ time hadoop jar $JAR teravalidate $DIR/out $DIR/report ; } 2>&1 | tail -3 | tee -a $LOG
hdfs dfs -cat $DIR/report/part-r-00000 | tee -a $LOG

echo "log: $LOG"
