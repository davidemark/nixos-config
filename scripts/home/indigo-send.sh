#!/bin/bash
# Sends a PDF or an image (PNG, JPEG) to DavideMark through the Indigo bot.
#
# Usage: indigo-send [-s session] file.pdf|file.png|file.jpg
#
# The file is not sent at once: the bot tells DavideMark that there is a request, and he must write in the bot the PHRASE
# printed by this command. The phrase must be given to DavideMark in the reply of the Claude session: this is what
# proves that the request comes from the session he is talking to. The request expires after 10 minutes.
#
# The type is recognised from the content, not from the extension. It arrives as a document, without Telegram compression.
# The file travels by SSH to the user "indigo-send" of indigo, whose key can only run "indigo receive".
# Targets tried in order (SSH aliases): indigo-send (LAN), indigo-send-ts (from outside the home, goes through homelab).
# They can be changed with INDIGO_SEND_TARGETS="alias1 alias2".
set -euo pipefail

words=(tigre lago nove luna sole mare ponte fiume monte prato stella vento nuvola pietra bosco campo
       carta penna libro tavolo sedia porta finestra strada piazza torre nave treno ruota chiave
       campana farfalla gatto cane cavallo volpe lupo aquila delfino pesce rosa quercia pino
       mela pera limone arancia pane latte miele sale fuoco neve pioggia alba tramonto ombra
       specchio lampada orologio violino tamburo fiore seme radice isola)

usage() {
    echo "Usage: indigo-send [-s session] file.pdf|file.png|file.jpg" >&2
    exit 2
}

session=""
while getopts "s:h" opt; do
    case $opt in
        s) session=$OPTARG ;;
        *) usage ;;
    esac
done
shift $((OPTIND - 1))
[ $# -eq 1 ] || usage
file=$1

[ -f "$file" ] || { echo "error: $file does not exist" >&2; exit 1; }
magic=$(head -c8 "$file" | od -An -tx1 | tr -d ' \n')
case $magic in
    255044462d*|89504e470d0a1a0a|ffd8ff*) ;;
    *) echo "error: $file is not a PDF, PNG or JPEG" >&2; exit 1 ;;
esac

if [ -z "$session" ]; then
    if [ -n "${TMUX:-}" ]; then
        session=$(tmux display-message -p '#S')
    else
        session=$(hostname)
    fi
fi

# Safe characters for the JSON: the server cleans them anyway.
clean() { printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_'; }

phrase=""
for _ in 1 2 3; do
    i=$(( $(od -An -N2 -tu2 /dev/urandom) % ${#words[@]} ))
    phrase+="${phrase:+-}${words[$i]}"
done

header=$(printf '{"session":"%s","filename":"%s","phrase":"%s"}' \
    "$(clean "$session")" "$(clean "$(basename "$file")")" "$phrase")

rc=255
out=""
for target in ${INDIGO_SEND_TARGETS:-indigo-send indigo-send-ts}; do
    set +e
    out=$({ printf '%s\n' "$header"; cat "$file"; } | ssh -T -o BatchMode=yes -o ConnectTimeout=5 "$target" 2>&1)
    rc=$?
    set -e
    # 255 = connection failed: try the next target; any other result is an answer from indigo.
    [ "$rc" -ne 255 ] && break
done

if [ "$rc" -ne 0 ]; then
    echo "error: sending failed: $out" >&2
    exit 1
fi

cat <<EOF
Request sent (session: $session, file: $(basename "$file")).
PHRASE: $phrase
DavideMark must write this phrase in the Telegram bot within 10 minutes to receive the file.
Write it now in your reply to DavideMark: the bot does not show it.
EOF
