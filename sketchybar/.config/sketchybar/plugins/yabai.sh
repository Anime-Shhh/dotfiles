#!/bin/bash

windows_on_spaces () {
  CURRENT_SPACES="$(yabai -m query --displays | jq -r '.[].spaces | @sh')"

  args=()
  while read -r line
  do
    for space in $line
    do
      icon_strip=" "
      # `is-visible` is false for every window on an inactive space, so filter
      # only states that make the window unavailable when visiting that space.
      apps=$(yabai -m query --windows --space "$space" \
        | jq -r '.[] | select(."is-minimized" == false and ."is-hidden" == false) | .app')
      if [ "$apps" != "" ]; then
        while IFS= read -r app; do
          icon_strip+=" $($CONFIG_DIR/plugins/icon_map.sh "$app")"
        done <<< "$apps"
      fi
      args+=(--set space.$space label="$icon_strip" label.drawing=on)
    done
  done <<< "$CURRENT_SPACES"

  sketchybar -m "${args[@]}"
}

case "$SENDER" in
  # `--update` runs this after a SketchyBar restart. Repopulate labels then;
  # otherwise they remain blank until the next window is created or destroyed.
  "forced") windows_on_spaces
  ;;
  "windows_on_spaces") windows_on_spaces
  ;;
esac
