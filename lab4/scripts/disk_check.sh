#!/bin/bash
# disk_check.sh - warn when a filesystem is 80% full or more.
# Usage: disk_check.sh [threshold_percent]   (default: 80)
THRESHOLD=${1:-80}
LOG=/var/log/disk_space.log

df -P -x tmpfs -x devtmpfs | awk -v limit=$THRESHOLD 'NR>1 && $5+0 >= limit {print $6, $5}' | while read -r mount usage
do
    message='WARNING: disk '$mount' is '$usage' full (threshold '${THRESHOLD}'%)'
    echo $(date '+%F %T') $message >> $LOG
    wall $message
    logger -t disk_check $message
done
