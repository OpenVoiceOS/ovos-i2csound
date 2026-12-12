#!/bin/bash
# Runs ovos-i2csound against a fake root and fake tools. Usage: tests/test_dkms.sh [script]
# Needs only bash and coreutils. Exit status 0 means that every case passed.
SCRIPT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/${1:-ovos-i2csound}"
[[ -n "$1" && -f "$1" ]] && SCRIPT="$(realpath "$1")"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
failures=0

mkdir -p "$WORK/bin"
for tool in dtoverlay amixer sleep; do
    printf '#!/bin/bash\necho "%s $*" >> "$CALLS"\n' "$tool" > "$WORK/bin/$tool"
done
# i2cdetect prints a row that holds the address when it is in $I2C_PRESENT ("1a" or "1a:UU")
cat > "$WORK/bin/i2cdetect" <<'STUB'
#!/bin/bash
addr=${@: -1}; addr=${addr#0x}
row=$(printf "%02x" $((16#$addr & 0xf0)))
for entry in $I2C_PRESENT; do
    [[ "${entry%%:*}" == "$addr" ]] || continue
    [[ "$entry" == *:UU ]] && echo "$row:  UU " || echo "$row:  $addr "
    exit 0
done
echo "$row: -- "
STUB
chmod +x "$WORK/bin/"*

# run_case <present addresses> <fake files and dirs...>: sets CALLS_OUT and PLATFORM
run_case() {
    local present="$1"; shift
    local root="$WORK/root"
    rm -rf "$root"
    mkdir -p "$root/proc/device-tree" "$root/proc/asound" "$root/sys/module" "$root/etc/OpenVoiceOS"
    printf 'Raspberry Pi 4 Model B\0' > "$root/proc/device-tree/model"
    : > "$root/proc/asound/cards"
    local item
    for item in "$@"; do
        case "$item" in
            card:*) printf ' 0 [%-15s]: fake - fake\n' "${item#card:}" >> "$root/proc/asound/cards" ;;
            *) mkdir -p "$root/$item" ;;
        esac
    done
    export CALLS="$WORK/calls"; : > "$CALLS"
    I2CSOUND_ROOT="$root" I2C_PRESENT="$present" PATH="$WORK/bin:$PATH" bash "$SCRIPT" > "$WORK/out" 2>&1
    CALLS_OUT=$(cat "$CALLS")
    PLATFORM=$(cat "$root/etc/OpenVoiceOS/i2c_platform" 2>/dev/null)
}

check() { # check <name> <condition result> 
    if [[ "$2" == ok ]]; then echo "ok   $1"; else echo "FAIL $1"; failures=$((failures + 1)); fi
}
has() { [[ "$CALLS_OUT" == *"$1"* ]] && echo ok; }
lacks() { [[ "$CALLS_OUT" != *"$1"* ]] && echo ok; }
is() { [[ "$PLATFORM" == "$1" ]] && echo ok; }
logged() { grep -q "$1" "$WORK/out" && echo ok; }

# Without a DKMS driver the setup is unchanged
run_case "1a"
check "wm8960 without dkms: overlay" "$(has 'dtoverlay wm8960-soundcard')"
check "wm8960 without dkms: platform" "$(is WM8960)"
run_case "2f 04"
check "sj201 without dkms: overlay" "$(has 'dtoverlay sj201')"
check "sj201 without dkms: platform" "$(is SJ201V6)"
run_case "52"
check "aiy without dkms: overlay" "$(has 'dtoverlay aiy-voicebonnet')"

# A DKMS driver owns the board: no overlay, no mixer, same platform name, a log line
run_case "1a" sys/bus/serial/drivers/mark1-faceplate
check "mark1 faceplate driver: no overlay" "$(lacks dtoverlay)"
check "mark1 faceplate driver: no mixer" "$(lacks amixer)"
check "mark1 faceplate driver: platform" "$(is MARK1)"
check "mark1 faceplate driver: log" "$(logged 'set up by DKMS')"
run_case "1a" sys/module/mark1_audio card:sndrpiproto
check "mark1 audio module: no overlay" "$(lacks dtoverlay)"
check "mark1 audio module: platform" "$(is MARK1)"
run_case "1a" sys/module/respeaker_2mic_audio card:wm8960soundcard
check "respeaker module: no overlay" "$(lacks dtoverlay)"
check "respeaker module: no mixer" "$(lacks amixer)"
check "respeaker module: platform" "$(is WM8960)"
run_case "2f 04:UU" sys/module/snd_soc_sj201
check "sj201 module: no overlay" "$(lacks dtoverlay)"
check "sj201 module: platform rev 6" "$(is SJ201V6)"
run_case "2f" sys/module/leds_sj201
# an LED-only install (sj201-dkms before 0.2.0) leaves the audio to this script
check "sj201 leds-only module: audio set up" "$(has dtoverlay)"
run_case "2f" card:sj201
check "sj201 card: no overlay" "$(lacks dtoverlay)"
run_case "52" sys/module/aiy_patterns
# aiy-bonnet-dkms drives the Vision Bonnet, which has no codec: the Voice Bonnet setup still runs
check "aiy vision module: voice bonnet overlay" "$(has 'dtoverlay aiy-voicebonnet')"
check "aiy vision module: platform" "$(is AIYVOICEBONNET)"

# The module of one board does not stop another board
run_case "1a" sys/module/snd_soc_sj201
check "other board dkms: wm8960 still set up" "$(has 'dtoverlay wm8960-soundcard')"

echo "failures: $failures"
[[ $failures -eq 0 ]]
