#!/bin/sh
# Bertrand B.

DEFAULT_RECLAIM_SIZE="2G";
RECLAIM_FILE="/sys/fs/cgroup/user.slice/memory.reclaim";

usage() {
  echo "Free kernel caches and reclaim least recently used memory from user session processes.";
  echo "";
  echo "Usage: $(basename "$0") [OPTIONS] [SIZE]";
  echo "  SIZE: Amount of memory to reclaim, e.g. 512M, 4G (default: ${DEFAULT_RECLAIM_SIZE}).";
  echo "  -h, --help: Display usage.";
}

mem_free() {
  echo "Writing pending changes to disk.";
  sync;
  echo "Freeing pagecache and reclaimable slab objects (dentries and inodes).";
  echo 3 | sudo tee /proc/sys/vm/drop_caches > /dev/null;
  echo "Reclaiming $1 of least recently used memory from user session processes.";
  echo "$1" | sudo tee "$RECLAIM_FILE" > /dev/null;
}

run() {
  if [ $# -ge 2 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage;
    return;
  fi

  if [ $# -eq 1 ]; then
    if echo "$1" | grep -Eq '^[0-9]+[KMG]?$'; then
      mem_free "$1";
    else
      echo "Parameter must be a size like 512M or 4G.";
    fi
    return;
  fi

  mem_free $DEFAULT_RECLAIM_SIZE;
}

run "$@";
