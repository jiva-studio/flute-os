# Waybar source: emit pretty display name for the active workspace on $WAYBAR_OUTPUT_NAME.
# Resolves niri's raw workspace name through the workspaces registry; falls back to
# the raw name when the workspace has no registry entry, and to "Workspace <idx>"
# when niri reports no name at all.
# Only workspace events are handled: window title updates (agent spinners) arrive
# many times per second and would otherwise fork niri+jq on every one.
OUTPUT="$WAYBAR_OUTPUT_NAME"
last=""

"$NIRI" msg --json event-stream | while read -r line; do
  case "$line" in
    '{"WorkspacesChanged"'*|'{"WorkspaceActivated"'*) ;;
    *) continue ;;
  esac

  active=$("$NIRI" msg --json workspaces | \
    "$JQ" -r --arg out "$OUTPUT" '.[] | select(.output == $out and .is_active) | {name: (.name // ""), idx: .idx}')

  name=$(printf '%s' "$active" | "$JQ" -r '.name')
  idx=$(printf '%s' "$active" | "$JQ" -r '.idx')

  if [ -n "$name" ]; then
    pretty=$("$JQ" -r --arg id "$name" '.[$id].displayName // empty' "$REGISTRY")
    [ -n "$pretty" ] && label="$pretty" || label="$name"
    icon=$("$JQ" -r --arg id "$name" '.[$id].icon // empty' "$REGISTRY")
    if [ -n "$icon" ]; then
      prefix="$icon"
    else
      prefix='🖥️'
    fi
    out=$(printf '{"text": "%s %s", "class": "has-name"}' "$prefix" "$label")
  else
    out=$(printf '{"text": "🖥️ Workspace %s", "class": "no-name"}' "$idx")
  fi

  [ "$out" = "$last" ] && continue
  last="$out"
  printf '%s\n' "$out"
done
