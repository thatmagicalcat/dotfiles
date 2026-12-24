#!/usr/bin/env bash
# Audio output/input switcher, launched by Mod+Shift+A (see niri/src/binds.kdl).
# Depends on: wpctl (WirePlumber), tofi, notify-send.
# One menu in, one `wpctl set-default` out. No config, no daemon.
# Cancelling any menu exits 0 quietly.

# Print "<id>\t<1|0>\t<status text>" for nodes in the wanted wpctl status
# section ("Sinks" or "Sources"); the middle field marks the current default.
status_nodes() {
    local want="$1" line sec="" star id text
    while IFS= read -r line; do
        case "$line" in
            *Sinks:*) sec=Sink; continue ;;
            *Sources:*) sec=Source; continue ;;
            *"─"*) [[ "$line" == *":"* ]] && sec="" ;;
        esac
        [ "$sec" = "$want" ] || continue
        if [[ "$line" =~ (\*[[:space:]]+)?([0-9]+)\.[[:space:]](.*) ]]; then
            star=0; [ -n "${BASH_REMATCH[1]:-}" ] && star=1
            id="${BASH_REMATCH[2]}"
            text="${BASH_REMATCH[3]}"
            text="${text%% [*}"
            printf '%s\t%s\t%s\n' "$id" "$star" "$text"
        fi
    done
}

# pick_node <Sink|Source>: list that section's nodes in tofi (current default
# marked " [default]") and print "<id>\t<label>" for the chosen node.
# Returns 1 on cancel, 2 when the list was empty. Display lines map back to
# ids via parallel arrays, like pick_device in bluetooth.sh, so names with
# spaces are fine.
PICK_LABEL=""
pick_node() {
    local want="$1" prompt="$2" class="Audio/$1"
    local -a ids=() displays=() labels=()
    local id is_default text info name label choice i
    while IFS=$'\t' read -r id is_default text; do
        [ -n "$id" ] || continue
        info=$(wpctl inspect "$id" 2>/dev/null) || continue
        grep -q "media.class = \"$class\"" <<<"$info" || continue
        label=$(sed -n 's/.*node\.description = "\(.*\)"/\1/p' <<<"$info" | head -n 1)
        [ -n "$label" ] || label=$(sed -n 's/.*node\.name = "\(.*\)"/\1/p' <<<"$info" | head -n 1)
        [ -n "$label" ] || label="$text"
        labels+=("$label")
        [ "$is_default" = 1 ] && label="$label [default]"
        ids+=("$id")
        displays+=("$label")
    done < <(wpctl status 2>/dev/null | status_nodes "$want")
    [ "${#ids[@]}" -gt 0 ] || return 2
    choice=$(printf '%s\n' "${displays[@]}" | tofi --prompt-text "$prompt") || return 1
    [ -n "$choice" ] || return 1
    for i in "${!displays[@]}"; do
        if [ "${displays[$i]}" = "$choice" ]; then
            printf '%s\t%s\n' "${ids[$i]}" "${labels[$i]}"
            return 0
        fi
    done
    return 1
}

choice=$(printf 'Output\nInput\n' | tofi --prompt-text 'Audio: ') || exit 0
[ -n "$choice" ] || exit 0

case "$choice" in
    Output)
        picked=$(pick_node Sink 'Output: '); rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Audio" "No outputs found"; exit 0; }
        IFS=$'\t' read -r id PICK_LABEL <<<"$picked"
        wpctl set-default "$id"
        notify-send "Audio" "Output: $PICK_LABEL"
        ;;
    Input)
        picked=$(pick_node Source 'Input: '); rc=$?
        [ "$rc" = 0 ] || { [ "$rc" = 2 ] && notify-send "Audio" "No inputs found"; exit 0; }
        IFS=$'\t' read -r id PICK_LABEL <<<"$picked"
        wpctl set-default "$id"
        notify-send "Audio" "Input: $PICK_LABEL"
        ;;
esac
