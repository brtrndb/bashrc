# Prompt.

function get_git_status() {
  local NB_FILES=0 NB_FILES_UNTRACKED=0 NB_FILES_MODIFIED=0 NB_FILES_ADDED=0;
  local NB_FILES_DELETED=0 NB_FILES_RENAMED=0 NB_FILES_CONFLICT=0;
  local NB_COMMIT_LOCAL=0 NB_COMMIT_REMOTE=0;
  local BRANCH_NAME COMMIT_ID LINE XY;

  # A single git call gives branch, ahead/behind and files. No optional locks, so it never blocks another git command.
  while IFS= read -r LINE; do
    [[ ${LINE} != "#"* ]] && ((++NB_FILES));
    case "${LINE}" in
      "# branch.oid "*) COMMIT_ID=${LINE#"# branch.oid "};;
      "# branch.head "*) BRANCH_NAME=${LINE#"# branch.head "};;
      "# branch.ab "*)
        LINE=${LINE#"# branch.ab +"};
        NB_COMMIT_LOCAL=${LINE% -*};
        NB_COMMIT_REMOTE=${LINE#* -};;
      "? "*) ((++NB_FILES_UNTRACKED));;
      "u "*) ((++NB_FILES_CONFLICT));;
      [12]" "*)
        # XY is the staged then unstaged state; "." means unchanged.
        XY=${LINE:2:2};
        [[ ${XY:0:1} = [AM] ]] && ((++NB_FILES_ADDED));
        [[ ${XY:1:1} = M ]] && ((++NB_FILES_MODIFIED));
        [[ ${XY} = *D* ]] && ((++NB_FILES_DELETED));
        [[ ${LINE:0:1} = 2 ]] && ((++NB_FILES_RENAMED));;
    esac
  done < <(git --no-optional-locks status --porcelain=v2 --branch 2> /dev/null);

  if [[ ${BRANCH_NAME} = "(detached)" ]]; then
    BRANCH_NAME=${COMMIT_ID:0:7};
  fi

  local ICON_OK="✓";
  local ICON_UNTRACKED="?";
  local ICON_MODIFIED="±";
  local ICON_ADDED="☑";
  local ICON_DELETED="☒";
  local ICON_RENAMED="⇋";
  local ICON_CONFLICT="⚠";
  local ICON_LOCAL="↿";
  local ICON_REMOTE="⇂";

  local GIT_STATUS;
  if [[ ${NB_FILES} = 0 ]]; then
    GIT_STATUS+="${GREEN}${ICON_OK}${RESET}";
  fi
  if [[ ${NB_FILES_UNTRACKED} != 0 ]]; then
    GIT_STATUS+="${RED}${ICON_UNTRACKED}${NB_FILES_UNTRACKED}${RESET}";
  fi
  if [[ ${NB_FILES_MODIFIED} != 0 ]]; then
    GIT_STATUS+="${RED}${ICON_MODIFIED}${NB_FILES_MODIFIED}${RESET}";
  fi
  if [[ ${NB_FILES_ADDED} != 0 ]]; then
    GIT_STATUS+="${GREEN}${ICON_ADDED}${NB_FILES_ADDED}${RESET}";
  fi
  if [[ ${NB_FILES_DELETED} != 0 ]]; then
    GIT_STATUS+="${RED}${ICON_DELETED}${NB_FILES_DELETED}${RESET}";
  fi
  if [[ ${NB_FILES_RENAMED} != 0 ]]; then
    GIT_STATUS+="${GREEN}${ICON_RENAMED}${NB_FILES_RENAMED}${RESET}";
  fi
  if [[ ${NB_FILES_CONFLICT} != 0 ]]; then
    GIT_STATUS+="${RED}${ICON_CONFLICT}${NB_FILES_CONFLICT}${RESET}";
  fi
  if [[ ${NB_COMMIT_LOCAL} != 0 ]]; then
    GIT_STATUS+="${GREEN}${ICON_LOCAL}${NB_COMMIT_LOCAL}${RESET}";
  fi
  if [[ ${NB_COMMIT_REMOTE} != 0 ]]; then
    GIT_STATUS+="${YELLOW}${ICON_REMOTE}${NB_COMMIT_REMOTE}${RESET}";
  fi

  local GIT_STATUS_COLORED="${MAGENTA}[${RESET}${BRANCH_NAME}${MAGENTA}|${GIT_STATUS}${MAGENTA}]${RESET}";

  echo "${GIT_STATUS_COLORED}";
}

function my_prompt() {
  # Must come first: any other command resets $?.
  local LAST_CMD_EXIT_CODE="$?";

  # Terminal title.
  local PS_TITLE="\\033]0;${PWD/$HOME/\~}\\007";

  # Chroot.
  local PS_CHROOT="${debian_chroot:+($debian_chroot)|}";

  # Date & time.
  local PS_TIME="\\A${MAGENTA}|${RESET}";

  # Current user.
  local USER_COLOR=$([[ ${LAST_CMD_EXIT_CODE} = 0 ]] && echo "${CYAN}" || echo "${RED}");
  local PS_USER="${USER_COLOR}\\u${MAGENTA}@${USER_COLOR}\\H${MAGENTA}:${RESET}";

  # Current directory & Git information.
  local CURRENT_DIR;
  local PS_CURRENT_LOCATION;
  local GIT_INFO;
  # Fails outside a work tree (including inside .git/).
  if GIT_INFO=$(git rev-parse --show-toplevel --show-prefix --show-superproject-working-tree 2> /dev/null); then
    local GIT_ROOT_PATH GIT_PREFIX GIT_SUPER_PATH;
    { read -r GIT_ROOT_PATH; read -r GIT_PREFIX; read -r GIT_SUPER_PATH; } <<< "${GIT_INFO}";

    # The prefix is relative to the repo root, so it stays right when PWD goes through a symlink.
    CURRENT_DIR="/${GIT_PREFIX%/}";

    local GIT_REPO_NAME="${GIT_ROOT_PATH##*/}";
    if [[ -n "${GIT_SUPER_PATH}" ]]; then
      GIT_REPO_NAME="${GIT_SUPER_PATH##*/}/${GIT_REPO_NAME}";
    fi

    local GIT_STATUS=$(get_git_status);

    PS_TITLE="\\033]0;${GIT_REPO_NAME}${CURRENT_DIR}\\007";
    PS_CURRENT_LOCATION="${BLUE}${GIT_REPO_NAME}${MAGENTA}:${YELLOW}${CURRENT_DIR}${RESET} ${GIT_STATUS}${RESET}";
  else
    local CURRENT_DIR=${PWD/$HOME/\~};

    PS_TITLE="\\033]0;${CURRENT_DIR}\\007";
    PS_CURRENT_LOCATION="${YELLOW}${CURRENT_DIR}${RESET}";
  fi

  # Current privileges.
  local PS_SU="\$ > ";

  # Prompt.
  PS1="\\[${PS_TITLE}\\]${PS_CHROOT}${PS_TIME}${PS_USER}${PS_CURRENT_LOCATION}${PS_SU}";
}

# Export prompt.
# PS1 is fully built by my_prompt: don't expand it again, or a branch or directory named $(cmd) would run cmd.
shopt -u promptvars;
# Keep hooks set by others (VTE, systemd); my_prompt goes first so it reads the real $?.
if [[ " ${PROMPT_COMMAND[*]} " != *" my_prompt "* ]]; then
  PROMPT_COMMAND=(my_prompt "${PROMPT_COMMAND[@]}");
fi
