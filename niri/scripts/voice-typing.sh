#!/bin/sh
# Voice typing toggle: tap once to start recording, again to stop,
# transcribe with whisper.cpp, and paste the text into the focused app.
# The model lives outside the repo; override with VOICE_TYPING_MODEL.
# Test mode: voice-typing.sh --file <wav> transcribes a file, no recording.

MODEL="${VOICE_TYPING_MODEL:-$HOME/.local/share/voice-typing/models/ggml-base.en-q5_1.bin}"
RUNTIME="${XDG_RUNTIME_DIR:-/tmp}"
PIDFILE="$RUNTIME/voice-typing.pid"
WAV="$RUNTIME/voice-typing.wav"

# Transcribe a wav file with whitespace runs collapsed to single spaces.
transcribe() {
    whisper-cli -m "$MODEL" -f "$1" -t 4 -nt -np 2>/dev/null \
        | tr '\n' ' ' \
        | sed -e 's/[[:space:]][[:space:]]*/ /g' -e 's/^ //' -e 's/ $//'
}

# Put text on the clipboard, then paste it with a simulated Ctrl+V if wtype is present.
deliver() {
    printf %s "$1" | wl-copy 2>/dev/null || return 1
    sleep 0.1
    command -v wtype >/dev/null && wtype -M ctrl -k v -m ctrl 2>/dev/null
    return 0
}

# Test mode: transcribe the given file and print the result.
if [ "${1:-}" = "--file" ]; then
    [ -n "${2:-}" ] || { echo "usage: $0 --file <wav>" >&2; exit 2; }
    [ -f "$MODEL" ] || { echo "model not found: $MODEL" >&2; exit 1; }
    text=$(transcribe "$2")
    printf '%s\n' "$text"
    deliver "$text"
    exit 0
fi

# Second tap: stop recording, transcribe, and deliver the text.
pid=""
[ -f "$PIDFILE" ] && pid=$(cat "$PIDFILE")
if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    kill -INT "$pid" 2>/dev/null
    for _ in $(seq 1 20); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 0.1
    done
    rm -f "$PIDFILE"
    notify-send --expire-time=1000 "Voice typing" "Recording stopped"
    [ -f "$MODEL" ] || { notify-send --expire-time=3000 "Voice typing" "Model not found"; exit 1; }
    text=$(transcribe "$WAV")
    [ -n "$text" ] || { notify-send --expire-time=2000 "Voice typing" "No speech recognized"; exit 1; }
    deliver "$text" || exit 1
    notify-send --expire-time=2000 "Voice typing" "$text"
else
    # First tap: start recording in the background and remember its pid.
    rm -f "$PIDFILE" "$WAV"
    pw-record "$WAV" &
    echo $! >"$PIDFILE"
    notify-send --expire-time=1000 "Voice typing" "Recording started"
fi
