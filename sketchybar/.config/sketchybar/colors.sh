#!/bin/bash

CACHE_DIR="$HOME/.cache/sketchybar"
DOMINANT_FILE="$CACHE_DIR/dominant_color"
BACKGROUND_FILE="$CACHE_DIR/background_color"

DEFAULT_FOREGROUND=0xffcad3f5
DEFAULT_BACKGROUND=0xff3c3e4f

THEME_FOREGROUND=$(cat "$DOMINANT_FILE" 2>/dev/null)
THEME_BACKGROUND=$(cat "$BACKGROUND_FILE" 2>/dev/null)

if [ -z "$THEME_FOREGROUND" ]; then
  THEME_FOREGROUND="$DEFAULT_FOREGROUND"
fi

if [ -z "$THEME_BACKGROUND" ]; then
  THEME_BACKGROUND="$DEFAULT_BACKGROUND"
fi

theme_rgb="${THEME_BACKGROUND:4}"

# Color Palette
export BLACK=0xff181926
export WHITE="$THEME_FOREGROUND"
export RED=0xffed8796
export GREEN=0xffa6da95
export BLUE=0xff8aadf4
export YELLOW=0xffeed49f
export ORANGE=0xfff5a97f
export MAGENTA=0xffc6a0f6
export GREY=0xff939ab7
export TRANSPARENT=0x00000000

# Theme colors used throughout the ported config
export BAR_COLOR="0xa0${theme_rgb}"
export ICON_COLOR="$THEME_FOREGROUND"
export LABEL_COLOR="$THEME_FOREGROUND"
export BACKGROUND_1="0x90${theme_rgb}"
export BACKGROUND_2="0xc0${theme_rgb}"
export POPUP_BACKGROUND_COLOR="0xf0${theme_rgb}"
export POPUP_BORDER_COLOR="$THEME_FOREGROUND"

export THEME_FOREGROUND
export THEME_BACKGROUND
export ITEM_BG_COLOR="$BACKGROUND_1"
export ACCENT_COLOR="$THEME_FOREGROUND"
export SHADOW_COLOR=$BLACK
