#!/bin/bash

ram_top=(
  label.font="$FONT:Semibold:7"
  label=RAM
  icon.drawing=off
  width=0
  padding_right=15
  y_offset=6
)

ram_percent=(
  script="$PLUGIN_DIR/ram.sh"
  label.font="$FONT:Heavy:12"
  label="--%"
  y_offset=-4
  padding_right=15
  width=55
  icon.drawing=off
  update_freq=5
  updates=on
  click_script="$PLUGIN_DIR/system_stats.sh"
  popup.align=right
)

ram_top_process=(
  icon.drawing=off
  label="Collecting RAM data..."
  label.font="$FONT:Semibold:12.0"
  label.padding_left=10
  label.padding_right=10
  padding_left=6
  padding_right=6
)

ram_graph=(
  graph.color=$MAGENTA
  graph.fill_color=$MAGENTA
  label.drawing=off
  icon.drawing=off
  background.height=30
  background.drawing=on
  background.color=$TRANSPARENT
)

sketchybar --add item ram.top right                  \
           --set ram.top "${ram_top[@]}"             \
                                                     \
           --add item ram.percent right              \
           --set ram.percent "${ram_percent[@]}"     \
                                                     \
           --add item ram.top_process popup.ram.percent \
           --set ram.top_process "${ram_top_process[@]}" \
                                                     \
           --add graph ram.graph right 75            \
           --set ram.graph "${ram_graph[@]}"
