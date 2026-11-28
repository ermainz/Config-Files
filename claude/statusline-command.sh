#!/bin/bash
# Claude Code status line, derived from the PS1 found in ~/.bashrc:
#   export PS1="\n[\A] \u@\h : \e[0;34m\w\e[m :\e[1;34m\$(__git_ps1)\e[m \n \e[1;31m>>\e[m "
# Dropped from the original PS1: the "\n >>" prompt marker (trailing ">" chars
# aren't meaningful in a status line) and \u@\h (user@host is redundant here).
# Session name, model, reasoning effort, context usage and plan rate limits come
# from the status line's stdin JSON:
#   .session_name                       (only when set via --name or /rename)
#   .model.display_name / .model.id
#   .effort.level                       (conditionally present)
#   .context_window.used_percentage     (may be null early in a session)
#   .rate_limits.five_hour / .seven_day (subscribers only, after first response)

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  printf '[%s] (jq not found — status line needs jq)' "$(date +%H:%M)"
  exit 0
fi

# One jq pass for every field we need, joined with \x1f (unit separator).
# \x1f rather than tab on purpose: tab is IFS *whitespace*, so consecutive tabs
# collapse into one delimiter and an empty field would shift later values left.
# Percentages are rounded here, and left empty unless they really came through
# as numbers. The session name is user text, so newlines/separators are flattened.
IFS=$'\x1f' read -r cwd session model effort ctx rl5 rl7 <<<"$(printf '%s' "$input" | jq -r '
  def pct: if type == "number" then (round | tostring) else "" end;
  [ (.workspace.current_dir // .cwd // ""),
    ((.session_name // "") | tostring | gsub("[\n\r\u001f]"; " ")),
    (.model.display_name // .model.id // ""),
    (.effort.level // ""),
    (.context_window.used_percentage? | pct),
    (.rate_limits.five_hour.used_percentage? | pct),
    (.rate_limits.seven_day.used_percentage? | pct)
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

# Usage percentages (context, rate limits) colored by pressure:
# green under half, then yellow, magenta, red.
pct_color() {
  if   [ "$1" -ge 90 ]; then echo '1;31'
  elif [ "$1" -ge 75 ]; then echo '35'
  elif [ "$1" -ge 50 ]; then echo '33'
  else                       echo '32'
  fi
}

printf '[%s]' "$time"
[ -n "$session" ] && printf ' \033[1m%s\033[0m' "$session"
printf ' \033[34m%s\033[0m' "$display_cwd"
# Branch segment only inside a git repo, so no dangling " :" elsewhere.
[ -n "$git_branch" ] && printf ' :\033[1;34m%s\033[0m' "$git_branch"

# Second row: model [effort] ctx N% : 5h N% 7d N%. Built up as segments so it
# never starts with a stray separator, and skipped entirely when empty.
ESC=$'\033'
line2=""
add() { line2="${line2:+$line2 }$1"; }

[ -n "$model" ]  && add "${ESC}[1;35m${model}${ESC}[0m"
[ -n "$effort" ] && add "${ESC}[${effort_color}m[${effort}]${ESC}[0m"
[ -n "$ctx" ]    && add "${ESC}[$(pct_color "$ctx")mctx ${ctx}%${ESC}[0m"

# Plan rate limits; each window only when reported.
[ -n "$line2" ] && [ -n "$rl5$rl7" ] && add ":"
[ -n "$rl5" ] && add "${ESC}[$(pct_color "$rl5")m5h ${rl5}%${ESC}[0m"
[ -n "$rl7" ] && add "${ESC}[$(pct_color "$rl7")m7d ${rl7}%${ESC}[0m"

[ -n "$line2" ] && printf '\n%s' "$line2"

exit 0
