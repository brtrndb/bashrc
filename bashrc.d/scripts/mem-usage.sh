#!/bin/sh
# Bertrand B.

DEFAULT_COUNT=10;

usage() {
  echo "Show the processes using the most memory (resident set size).";
  echo "";
  echo "Usage: $(basename "$0") [OPTIONS] [COUNT]";
  echo "  COUNT: Number of processes to display (default: ${DEFAULT_COUNT}).";
  echo "  -h, --help: Display usage.";
}

mem_usage() {
  # RSS is in KiB; +1 line for the header. Keep only the program name from the command line.
  ps -eo rss,pid,user,args --sort=-rss | head -n "$(($1 + 1))" \
    | numfmt --header --from-unit=1024 --to=iec --field=1 \
    | awk '{ n = split($4, path, "/"); print $1, $2, $3, path[n] }' | column -t;
}

run() {
  if [ $# -ge 2 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage;
    return;
  fi

  if [ $# -eq 1 ]; then
    if echo "$1" | grep -Eq '^[1-9][0-9]*$'; then
      mem_usage "$1";
    else
      echo "Parameter must be a positive number.";
    fi
    return;
  fi

  mem_usage $DEFAULT_COUNT;
}

run "$@";
