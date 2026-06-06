#!/bin/bash

WIDTH=100

set_volume_icon() {
  source "$CONFIG_DIR/icons.sh"
  case $1 in
    [6-9][0-9]|100) ICON=$VOLUME_100
    ;;
    [3-5][0-9]) ICON=$VOLUME_66
    ;;
    [1-2][0-9]) ICON=$VOLUME_33
    ;;
    [1-9]) ICON=$VOLUME_10
    ;;
    0) ICON=$VOLUME_0
    ;;
    *) ICON=$VOLUME_100
  esac

  sketchybar --set volume_icon icon=$ICON
}

volume_change() {
  set_volume_icon "$INFO"

  sketchybar --set $NAME slider.percentage=$INFO \
             --set volume_icon label="$INFO%" \
             --animate tanh 30 --set $NAME slider.width=$WIDTH 

  sleep 2

  # Check whether the volume was changed another time while sleeping
  FINAL_PERCENTAGE=$(sketchybar --query $NAME | jq -r ".slider.percentage")
  if [ "$FINAL_PERCENTAGE" -eq "$INFO" ]; then
    sketchybar --animate tanh 30 --set $NAME slider.width=0
  fi
}

mouse_clicked() {
  osascript -e "set volume output volume $PERCENTAGE"
}

mouse_entered() {
  sketchybar --set $NAME slider.knob.drawing=on
}

mouse_exited() {
  sketchybar --set $NAME slider.knob.drawing=off
}

case "$SENDER" in
  "volume_change") volume_change
  ;;
  "forced"|"routine")
    CURRENT_VOLUME=$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)
    if [ -n "$CURRENT_VOLUME" ]; then
      set_volume_icon "$CURRENT_VOLUME"
      sketchybar --set "$NAME" slider.percentage="$CURRENT_VOLUME" \
                 --set volume_icon label="$CURRENT_VOLUME%"
    fi
  ;;
  "mouse.clicked") mouse_clicked
  ;;
  "mouse.entered") mouse_entered
  ;;
  "mouse.exited") mouse_exited
  ;;
esac
