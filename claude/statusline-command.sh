#!/bin/bash
# Claude Code status line, derived from the PS1 found in ~/.bashrc:
#   export PS1="\n[\A] \u@\h : \e[0;34m\w\e[m :\e[1;34m\$(__git_ps1)\e[m \n \e[1;31m>>\e[m "
# Dropped from the original PS1: the "\n >>" prompt marker (trailing ">" chars
# aren't meaningful in a status line) and \u@\h (user@host is redundant here).
# Model, reasoning effort and context usage are appended from the status line's
# stdin JSON:
#   .model.display_name / .model.id
#   .effort.level                     (conditionally present)
#   .context_window.used_percentage   (conditionally present)

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  printf '[%s] (jq not found — status line needs jq)' "$(date +%H:%M)"
  exit 0
fi

# One jq pass for every field we need, joined with \x1f (unit separator).
# \x1f rather than tab on purpose: tab is IFS *whitespace*, so consecutive tabs
# collapse into one delimiter and an empty field would shift later values left.
# Context percentage is rounded here, and left empty unless it really came
# through as a number.
IFS=$'\x1f' read -r cwd model effort ctx <<<"$(printf '%s' "$input" | jq -r '
  [ (.workspace.current_dir // .cwd // ""),
    (.model.display_name // .model.id // ""),
    (.effort.level // ""),
    ( (.context_window.used_percentage? // null) as $p
      | if ($p | type) == "number" then ($p | round | tostring) else "" end )
  ] | join("\u001f")')"

time=$(date +%H:%M)

# Abbreviate $HOME to ~, like \w in PS1.
case "$cwd" in
  "$HOME"|"$HOME"/*) display_cwd="~${cwd#"$HOME"}" ;;
  *)                 display_cwd="$cwd" ;;
esac

# git branch, mirroring __git_ps1 " (branch)"; short SHA when detached.
git_branch=""
if [ -n "$cwd" ] && git -C "$cwd" --no-optional-locks rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$cwd" --no-optional-locks symbolic-ref --quiet --short HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$cwd" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  fi
  [ -n "$branch" ] && git_branch=" ($branch)"
fi

# Effort colored by intensity: low green, medium yellow, high cyan,
# xhigh magenta, max/ultracode red.
case "$effort" in
  low)              effort_color='32' ;;
  medium)           effort_color='33' ;;
  high)             effort_color='36' ;;
  xhigh)            effort_color='35' ;;
  max|ultracode)    effort_color='31' ;;
  *)                effort_color='37' ;;
esac

# Context usage colored by pressure: green under half, then yellow, magenta, red.
if   [ -z "$ctx" ];        then ctx_color=''
elif [ "$ctx" -ge 90 ];    then ctx_color='1;31'
elif [ "$ctx" -ge 75 ];    then ctx_color='35'
elif [ "$ctx" -ge 50 ];    then ctx_color='33'
else                            ctx_color='32'
fi

printf '[%s] \033[34m%s\033[0m' "$time" "$display_cwd"
# Branch segment only inside a git repo, so no dangling " :" elsewhere.
[ -n "$git_branch" ] && printf ' :\033[1;34m%s\033[0m' "$git_branch"

[ -n "$model" ]  && printf ' : \033[1;35m%s\033[0m' "$model"
[ -n "$effort" ] && printf ' \033[%sm[%s]\033[0m' "$effort_color" "$effort"
[ -n "$ctx" ]    && printf ' \033[%smctx %s%%\033[0m' "$ctx_color" "$ctx"

exit 0
