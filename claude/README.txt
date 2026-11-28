Claude Code status line

Shows: [HH:MM] session-name ~/cwd : (git branch) : model [effort] ctx N% : 5h N% 7d N%
  ctx, 5h and 7d are % used (green <50, yellow, magenta >=75, red >=90).
  5h/7d are plan rate limits (subscribers only); session-name only when set via --name or /rename.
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
