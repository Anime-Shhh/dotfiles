#!/bin/bash

space_watcher=(
  script="$PLUGIN_DIR/yabai.sh"
  drawing=off
  updates=on
  width=0
  icon.drawing=off
  label.drawing=off
)

# Keep the space app strip in sync when an existing window becomes invisible
# or visible without being created or destroyed, or when an app launches or quits.
for signal_label in sketchybar_window_minimized \
                    sketchybar_window_deminimized \
                    sketchybar_application_hidden \
                    sketchybar_application_visible \
                    sketchybar_application_launched \
                    sketchybar_application_terminated; do
  yabai -m signal --remove "$signal_label" >/dev/null 2>&1
done

yabai -m signal --add label=sketchybar_window_minimized \
  event=window_minimized action='sketchybar --trigger windows_on_spaces'
yabai -m signal --add label=sketchybar_window_deminimized \
  event=window_deminimized action='sketchybar --trigger windows_on_spaces'
yabai -m signal --add label=sketchybar_application_hidden \
  event=application_hidden action='sketchybar --trigger windows_on_spaces'
yabai -m signal --add label=sketchybar_application_visible \
  event=application_visible action='sketchybar --trigger windows_on_spaces'
# Quitting an app does not always emit window_destroyed for its windows.
yabai -m signal --add label=sketchybar_application_launched \
  event=application_launched action='sketchybar --trigger windows_on_spaces'
yabai -m signal --add label=sketchybar_application_terminated \
  event=application_terminated action='sketchybar --trigger windows_on_spaces'

sketchybar --add event windows_on_spaces       \
           --add item space_watcher left       \
           --set space_watcher "${space_watcher[@]}" \
           --subscribe space_watcher windows_on_spaces

