#!/bin/bash
#
# spotify_color.sh — Event-driven sketchybar color sync
#
# Triggered by:
#   spotify_change  — com.spotify.client.PlaybackStateChanged
#   system_woke     — macOS woke from sleep
#   forced          — initial sketchybar --update
#
# Behavior:
#   Spotify playing  → extract 2 distinct colors from album art
#   Otherwise        → extract 2 distinct colors from current wallpaper
#
# Colors are cached by track ID so they are never recomputed for the
# same song, and the script exits immediately if nothing changed.

CACHE_DIR="$HOME/.cache/sketchybar"
LAST_TRACK_FILE="$CACHE_DIR/last_track_id"
LAST_STATE_FILE="$CACHE_DIR/last_state"
LAST_WALLPAPER_FILE="$CACHE_DIR/last_wallpaper_key"
ALBUM_CACHE="$CACHE_DIR/album_art.jpg"
WALLPAPER_CACHE="$CACHE_DIR/wallpaper.jpg"
COLOR_EXTRACTOR="$CONFIG_DIR/scripts/color_extractor.py"

mkdir -p "$CACHE_DIR"

with_alpha() {
    local alpha="$1"
    local color="$2"
    printf '0x%s%s\n' "$alpha" "${color:4}"
}

# -------------------------------------------------------------------
# Apply extracted colors to every sketchybar item
# -------------------------------------------------------------------
apply_colors() {
    local dominant="$1"
    local background="$2"

    [ -z "$dominant" ] && return
    [ -z "$background" ] && return

    # Persist current colors so other scripts (space.sh) can stay in sync
    echo "$dominant"   > "$CACHE_DIR/dominant_color"
    echo "$background" > "$CACHE_DIR/background_color"

    local bar_color surface_color border_color popup_color
    bar_color=$(with_alpha "a0" "$background")
    surface_color=$(with_alpha "90" "$background")
    border_color=$(with_alpha "c0" "$background")
    popup_color=$(with_alpha "f0" "$background")

    # Build one batched sketchybar call for all items
    local args=(
        --bar color="$bar_color"
        --default icon.color="$dominant" label.color="$dominant" popup.background.color="$popup_color" popup.background.border_color="$dominant"
        --set spaces background.color="$surface_color" background.border_color="$border_color"
        --set status background.color="$surface_color" background.border_color="$border_color"
        --set separator icon.color="$dominant"
        --set apple.logo icon.color="$dominant"
        --set front_app label.color="$dominant"
        --set yabai label.color="$dominant"
        --set spotify.anchor icon.color="$dominant"
        --set spotify.controls background.color="$dominant"
        --set spotify.play background.border_color="$dominant"
        --set calendar icon.color="$dominant" label.color="$dominant"
        --set brew label.color="$dominant"
        --set github.bell label.highlight_color="$dominant"
        --set volume slider.highlight_color="$dominant" slider.background.color="$surface_color"
        --set volume_icon icon.color="$dominant" label.color="$dominant"
        --set battery label.color="$dominant"
        --set cpu.top label.color="$dominant"
        --set cpu.percent label.color="$dominant"
    )

    for sid in $(seq 1 15); do
        args+=(
            --set "space.$sid" icon.color="$dominant" label.color="$dominant" label.background.color="$surface_color"
        )
    done

    sketchybar "${args[@]}"
}

# -------------------------------------------------------------------
# Wallpaper color fallback
# -------------------------------------------------------------------
use_wallpaper_colors() {
    # Get current desktop wallpaper path (Fast AppleScript)
    local wallpaper_path
    wallpaper_path=$(osascript -e 'tell application "System Events" to tell current desktop to get picture' 2>/dev/null)

    if [ -z "$wallpaper_path" ] || [ ! -f "$wallpaper_path" ]; then
        return
    fi

    local wallpaper_mtime wallpaper_key last_wallpaper_key last_state
    wallpaper_mtime=$(stat -f '%m' "$wallpaper_path" 2>/dev/null)
    wallpaper_key="${wallpaper_path}:${wallpaper_mtime}"
    last_wallpaper_key=$(cat "$LAST_WALLPAPER_FILE" 2>/dev/null)
    last_state=$(cat "$LAST_STATE_FILE" 2>/dev/null)

    if [[ "$last_state" == "wallpaper" && "$wallpaper_key" == "$last_wallpaper_key" && "$SENDER" != "system_woke" && "$SENDER" != "forced" ]]; then
        return
    fi

    # Convert to JPEG if the format is not natively supported (HEIC, etc.)
    local ext="${wallpaper_path##*.}"
    ext=$(echo "$ext" | tr '[:upper:]' '[:lower:]')
    local img_path="$wallpaper_path"

    if [[ "$ext" != "jpg" && "$ext" != "jpeg" && "$ext" != "png" ]]; then
        sips -s format jpeg "$wallpaper_path" --out "$WALLPAPER_CACHE" >/dev/null 2>&1
        img_path="$WALLPAPER_CACHE"
    fi

    local color_output
    color_output=$(python3 "$COLOR_EXTRACTOR" "$img_path" 2>/dev/null)

    local dominant background
    dominant=$(echo "$color_output" | grep "^DOMINANT=" | cut -d= -f2)
    background=$(echo "$color_output" | grep "^BACKGROUND=" | cut -d= -f2)

    apply_colors "$dominant" "$background"

    echo "wallpaper" > "$LAST_STATE_FILE"
    echo "$wallpaper_key" > "$LAST_WALLPAPER_FILE"
    rm -f "$LAST_TRACK_FILE"
}

# -------------------------------------------------------------------
# Main logic
# -------------------------------------------------------------------

# On system wake, clear caches so we re-evaluate from scratch
if [[ "$SENDER" == "system_woke" ]]; then
    rm -f "$LAST_TRACK_FILE" "$LAST_STATE_FILE" "$LAST_WALLPAPER_FILE"
fi

# Small delay to let Spotify settle after a state change
sleep 0.3

# Is Spotify even running?
if ! pgrep -q -x "Spotify"; then
    use_wallpaper_colors
    exit 0
fi

# What is Spotify doing? We can parse $INFO if it came from spotify_change!
if [ "$SENDER" = "spotify_change" ]; then
    PLAYER_STATE="$(echo "$INFO" | jq -r '.["Player State"]')"
else
    PLAYER_STATE=$(osascript -e 'tell application "Spotify" to player state as string' 2>/dev/null)
fi

if [[ "$PLAYER_STATE" != "Playing" && "$PLAYER_STATE" != "playing" ]]; then
    use_wallpaper_colors
    exit 0
fi

# --- Spotify is playing ---------------------------------------------------

if [ "$SENDER" = "spotify_change" ]; then
    TRACK_ID="$(echo "$INFO" | jq -r '.["Track ID"]')"
else
    TRACK_ID=$(osascript -e 'tell application "Spotify" to get id of current track' 2>/dev/null)
fi

LAST_TRACK=$(cat "$LAST_TRACK_FILE" 2>/dev/null)

# Same track — nothing to do
if [[ "$TRACK_ID" == "$LAST_TRACK" ]]; then
    exit 0
fi

# Record new track
echo "$TRACK_ID" > "$LAST_TRACK_FILE"
echo "spotify"   > "$LAST_STATE_FILE"
rm -f "$LAST_WALLPAPER_FILE"

# Download album art
ARTWORK_URL=$(osascript -e 'tell application "Spotify" to get artwork url of current track' 2>/dev/null)

if [ -z "$ARTWORK_URL" ]; then
    exit 0
fi

curl -s "$ARTWORK_URL" -o "$ALBUM_CACHE"

if [ ! -s "$ALBUM_CACHE" ]; then
    exit 0
fi

# Extract and apply
COLOR_OUTPUT=$(python3 "$COLOR_EXTRACTOR" "$ALBUM_CACHE" 2>/dev/null)

DOMINANT=$(echo "$COLOR_OUTPUT"  | grep "^DOMINANT="   | cut -d= -f2)
BACKGROUND=$(echo "$COLOR_OUTPUT" | grep "^BACKGROUND=" | cut -d= -f2)

apply_colors "$DOMINANT" "$BACKGROUND"
