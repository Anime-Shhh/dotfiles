#!/bin/bash

source "$CONFIG_DIR/colors.sh"

VM_STAT=$(vm_stat)
PAGE_SIZE=$(printf '%s\n' "$VM_STAT" | sed -n '1s/.*page size of \([0-9]*\) bytes.*/\1/p')
TOTAL_BYTES=$(sysctl -n hw.memsize 2>/dev/null)

vm_pages() {
  printf '%s\n' "$VM_STAT" | awk -v key="$1" \
    'index($0, key ":") == 1 { value=$NF; gsub(/\./, "", value); print value }'
}

ACTIVE=$(vm_pages "Pages active")
WIRED=$(vm_pages "Pages wired down")
COMPRESSED=$(vm_pages "Pages occupied by compressor")

if [ -z "$PAGE_SIZE" ] || [ -z "$TOTAL_BYTES" ]; then
  exit 0
fi

ACTIVE=${ACTIVE:-0}
WIRED=${WIRED:-0}
COMPRESSED=${COMPRESSED:-0}
USED_BYTES=$(( (ACTIVE + WIRED + COMPRESSED) * PAGE_SIZE ))
PERCENTAGE=$(( USED_BYTES * 100 / TOTAL_BYTES ))
FRACTION=$(awk -v used="$USED_BYTES" -v total="$TOTAL_BYTES" 'BEGIN { printf "%.3f", used / total }')

COLOR=$LABEL_COLOR
if [ "$PERCENTAGE" -ge 85 ]; then
  COLOR=$RED
elif [ "$PERCENTAGE" -ge 70 ]; then
  COLOR=$ORANGE
elif [ "$PERCENTAGE" -ge 50 ]; then
  COLOR=$YELLOW
fi

sketchybar --push ram.graph "$FRACTION" \
           --set ram.percent label="${PERCENTAGE}%" label.color="$COLOR"
