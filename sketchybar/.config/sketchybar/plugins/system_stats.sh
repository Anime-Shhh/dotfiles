#!/bin/bash

clean_process_name() {
  local process_name=${1##*/}
  process_name=${process_name#com.apple.}
  printf '%s' "$process_name"
}

case "$NAME" in
  cpu.percent)
    read -r PID USAGE COMMAND <<< "$(ps -Aceo pid=,pcpu=,comm= -r | awk 'NR == 1 { print $1, $2, $3 }')"
    PROCESS=$(clean_process_name "$COMMAND")
    LABEL="Top CPU: ${PROCESS:-unknown} — ${USAGE:-0}% (PID ${PID:-?})"
    POPUP_ITEM=cpu.top_process
    ;;
  ram.percent)
    read -r PID RSS COMMAND <<< "$(ps -Aceo pid=,rss=,comm= | sort -k2 -nr | awk 'NR == 1 { print $1, $2, $3 }')"
    PROCESS=$(clean_process_name "$COMMAND")
    MEMORY=$(awk -v kb="${RSS:-0}" 'BEGIN {
      if (kb >= 1048576) printf "%.1f GiB", kb / 1048576;
      else printf "%.0f MiB", kb / 1024;
    }')
    LABEL="Top RAM: ${PROCESS:-unknown} — $MEMORY (PID ${PID:-?})"
    POPUP_ITEM=ram.top_process
    ;;
  *)
    exit 0
    ;;
esac

sketchybar --set "$POPUP_ITEM" label="$LABEL" \
           --set "$NAME" popup.drawing=toggle
