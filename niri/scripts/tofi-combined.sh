#!/usr/bin/env bash
# Combined tofi picker: PATH commands and desktop entries in one plain-tofi list.
# Desktop rows are "Name<TAB>desktop-id"; PATH rows are the bare command name.
# A desktop entry whose Exec basename matches a PATH command claims that name,
# so the command is listed once, as the desktop row. Launching: desktop rows
# use the first available of `gtk-launch <id>`, `gio launch <desktop-file>`,
# or the entry's Exec= line parsed with field codes stripped (wrapped in
# kitty when Terminal=true); the host has no gtk-launch, so the fallback is
# the normal path there. PATH rows are exec'd via bash like the old
# `$(tofi-run)` bind. Test hooks: TOFI_COMBINED_LIST_ONLY=1 prints the list;
# TOFI_COMBINED_SELECTION=<line> skips tofi; TOFI_COMBINED_DRY_RUN=1 prints
# "mechanism: launch command" instead of running it.

declare -A claimed=() seen_cmd=() seen_id=() desktop_exec=() desktop_file=() desktop_term=()
lines=()

# Desktop entries, in XDG precedence order; the first dir wins per desktop id.
data_dirs=("${XDG_DATA_HOME:-$HOME/.local/share}")
IFS=: read -ra _xdg_dirs <<<"${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"
data_dirs+=("${_xdg_dirs[@]}" "/run/current-system/sw/share" "$HOME/.nix-profile/share")

for dir in "${data_dirs[@]}"; do
    for file in "$dir"/applications/*.desktop; do
        [ -f "$file" ] || continue
        id=${file##*/}; id=${id%.desktop}
        [ -z "${seen_id[$id]:-}" ] || continue
        seen_id[$id]=1

        name="" exec_line="" terminal="" skip=0 in_entry=0
        while IFS='=' read -r key value; do
            case "$key" in
                '[Desktop Entry]') in_entry=1 ;;
                '['*) in_entry=0 ;;
                *) [ "$in_entry" = 1 ] || continue ;;
            esac
            case "$key" in
                Name) [ -z "$name" ] && name="$value" ;;
                Exec) exec_line="$value" ;;
                Terminal) terminal="$value" ;;
                NoDisplay|Hidden) [ "$value" = "true" ] && skip=1 ;;
            esac
        done <"$file"
        { [ -n "$name" ] && [ "$skip" = 0 ]; } || continue

        # First Exec token (skipping `env VAR=val` prefixes), for dedupe.
        first="${exec_line%% *}"
        if [ "${first:0:1}" = '"' ]; then
            first="${exec_line#\"}"; first="${first%%\"*}"
        elif [ "${first##*/}" = "env" ]; then
            for tok in $exec_line; do
                case "$tok" in env|*=*) continue ;; *) first="$tok"; break ;; esac
            done
        fi
        [ -n "$first" ] && claimed["${first##*/}"]=1
        claimed["$id"]=1
        desktop_exec["$id"]="$exec_line"
        desktop_file["$id"]="$file"
        desktop_term["$id"]="$terminal"

        lines+=("$(printf '%s\t%s' "$name" "$id")")
    done
done

# PATH commands not claimed by a desktop entry above.
IFS=: read -ra path_dirs <<<"$PATH"
for dir in "${path_dirs[@]}"; do
    [ -n "$dir" ] || continue
    for exe in "$dir"/*; do
        [ -f "$exe" ] && [ -x "$exe" ] || continue
        cmd="${exe##*/}"
        [ -z "${seen_cmd[$cmd]:-}" ] || continue
        seen_cmd[$cmd]=1
        [ -z "${claimed[$cmd]:-}" ] || continue
        lines+=("$cmd")
    done
done

[ "${TOFI_COMBINED_LIST_ONLY:-0}" = 1 ] && { printf '%s\n' "${lines[@]}"; exit 0; }

if [ -n "${TOFI_COMBINED_SELECTION:-}" ]; then
    selection="$TOFI_COMBINED_SELECTION"
else
    selection=$(printf '%s\n' "${lines[@]}" | tofi)
fi
[ -n "$selection" ] || exit 0

# Parse a desktop Exec= value into exec_tokens: honours double quotes and
# backslash escapes, drops field codes (%f %F %u %U %i %c %k), turns %% into %.
# A token left empty by stripping (a bare %f) is dropped; a quoted empty stays.
exec_tokens=()
parse_exec() {
    local raw=$1 char next token="" quoted=0 in_quote=0 has=0 i len=${#1}
    exec_tokens=()
    for ((i = 0; i < len; i++)); do
        char=${raw:i:1}
        case "$char" in
            '\\')
                i=$((i + 1)); [ $i -lt $len ] || break; next=${raw:i:1}
                case "$next" in s) next=' ' ;; n) next=$'\n' ;; t) next=$'\t' ;; r) next=$'\r' ;; esac
                token+="$next"; has=1 ;;
            '"') in_quote=$((1 - in_quote)); has=1; quoted=1 ;;
            '%')
                next=${raw:i+1:1}
                case "$next" in
                    '%') token+='%'; has=1 ;;
                    f|F|u|U|i|c|k) has=1 ;;
                    *) token+='%' ;;
                esac
                i=$((i + 1)) ;;
            ' '|$'\t')
                if [ $in_quote = 1 ]; then token+="$char"; has=1
                elif [ $has = 1 ]; then
                    if [ -n "$token" ] || [ $quoted = 1 ]; then exec_tokens+=("$token"); fi
                    token=""; has=0; quoted=0
                fi ;;
            *) token+="$char"; has=1 ;;
        esac
    done
    if [ $has = 1 ]; then
        if [ -n "$token" ] || [ $quoted = 1 ]; then exec_tokens+=("$token"); fi
    fi
}

case "$selection" in
    *$'\t'*)
        id="${selection#*$'\t'}"
        if command -v gtk-launch >/dev/null 2>&1; then
            mechanism=gtk-launch; launch=(gtk-launch "$id")
        elif command -v gio >/dev/null 2>&1; then
            # gio launch takes a desktop file path; a bare id fails to load.
            mechanism=gio; launch=(gio launch "${desktop_file[$id]:-$id}")
        else
            parse_exec "${desktop_exec[$id]:-}"
            [ "${#exec_tokens[@]}" -gt 0 ] || exit 0
            cmd_str=""
            for tok in "${exec_tokens[@]}"; do printf -v q '%q' "$tok"; cmd_str+=" $q"; done
            if [ "${desktop_term[$id]:-}" = "true" ]; then
                mechanism=exec+kitty; launch=(kitty -e bash -c "${cmd_str# }")
            else
                mechanism=exec; launch=(bash -c "${cmd_str# }")
            fi
        fi ;;
    *)
        mechanism=path; launch=(bash -c "$selection") ;;
esac

if [ "${TOFI_COMBINED_DRY_RUN:-0}" = 1 ]; then
    printf '%s: %s\n' "$mechanism" "${launch[*]}"
else
    exec "${launch[@]}"
fi
