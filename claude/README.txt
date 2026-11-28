Claude Code status line

Shows: [HH:MM] ~/cwd : (git branch) : model [effort] ctx N%
  ctx is % of the context window used (green <50, yellow, magenta >=75, red >=90).
  The git branch segment only appears inside a git repo.

Files
  statusline-command.sh     The status line script (needs jq and git).
  settings-statusline.json  The "statusLine" block from ~/.claude/settings.json.
                            refreshInterval keeps the clock current while idle.

Install
  cp claude/statusline-command.sh ~/.claude/ && chmod +x ~/.claude/statusline-command.sh
  Then merge the "statusLine" key into ~/.claude/settings.json, e.g.:
    jq --slurpfile s claude/settings-statusline.json '.statusLine = $s[0].statusLine' \
      ~/.claude/settings.json > /tmp/settings.json && mv /tmp/settings.json ~/.claude/settings.json
  Don't copy the whole settings.json between machines; it has machine-specific hooks.
