# Completion: source every script in bash_completion.d/

for f in "$BASH_FOLDER"/bash_completion.d/*.sh; do
  [ -f "$f" ] && . "$f"
done
unset f
