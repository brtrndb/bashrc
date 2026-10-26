#!/bin/sh
# Bertrand B.

usage() {
  echo "Fetch every Git repository in a directory and pull the ones on their default branch.";
  echo "";
  echo "Usage: $(basename "$0") [OPTIONS] [DIRECTORY]";
  echo "  DIRECTORY: Directory containing the repositories (default: current directory).";
  echo "  -h, --help: Display usage.";
}

fetch_all_git() {
  for git_dir in "$1"/*/.git; do
    [ -e "$git_dir" ] || continue;
    repo="${git_dir%/.git}";
    repo_name="${repo##*/}";

    if [ -z "$(git -C "$repo" remote)" ]; then
      echo "[${repo_name}] Skipping: no remote.";
      continue;
    fi

    echo "[${repo_name}] Getting latest changes.";
    git -C "$repo" fetch -v --all --tags --prune;

    default_branch=$(git -C "$repo" rev-parse --abbrev-ref origin/HEAD 2>/dev/null);
    if [ -n "$default_branch" ] && [ "$(git -C "$repo" branch --show-current)" = "${default_branch#origin/}" ]; then
      echo "[${repo_name}] Pulling latest changes from branch '${default_branch#origin/}'.";
      git -C "$repo" pull --ff-only;
    fi
  done;
}

run() {
  if [ $# -ge 2 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    usage;
    return;
  fi

  if [ $# -eq 1 ]; then
    if [ -d "$1" ]; then
      fetch_all_git "$1";
    else
      echo "Parameter must be an existing directory.";
    fi
    return;
  fi

  fetch_all_git ".";
}

run "$@";
