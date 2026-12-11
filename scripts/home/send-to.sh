#!/usr/bin/env bash
# send-to: copy a file or a folder to another PC with rsync, over the home LAN or Tailscale.
usage() {
  cat <<'USAGE'
usage: send-to <host> <file-or-folder> [destination-folder]

Copies to the other PC with rsync. A folder is copied whole (a trailing / changes nothing).
An interrupted copy resumes: run the same command again.

  destination-folder  in the remote home (or an absolute path); default: download; created if missing
  <host>              ssh name, e.g. soyo, t480: the home address is tried first, then <host>-ts (Tailscale)

example: send-to soyo ~/games/some-game games
USAGE
}
die() { echo "send-to: $*" >&2; exit 1; }

case ${1-} in
  -h|--help) usage; exit 0 ;;
esac
[ $# -ge 2 ] && [ $# -le 3 ] || { usage >&2; exit 2; }

host=$1
src=$2
dest=${3:-download}

[[ $host != -* && $host != *[:/\ ]* ]] || die "not a host name: $host"
[ -e "$src" ] || die "no such file or folder: $src"
# absolute path without the trailing slash, so a folder is copied whole (also for "." and links to folders)
src=$(realpath -- "$src") || die "cannot read: $2"
[ "$src" != / ] || die "refusing to copy /"
while [[ $dest == */ && $dest != / ]]; do dest=${dest%/}; done

names=("$host")
[[ $host == *-ts ]] || names+=("$host-ts")

target=
errors=
for name in "${names[@]}"; do
  echo "send-to: trying $name..." >&2
  # no password login: only keys (the passphrase of the key may still be asked)
  if err=$(ssh -o ConnectTimeout=4 -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
      "$name" command -v rsync 2>&1 >/dev/null); then
    target=$name
    break
  fi
  errors+="  $name: ${err:-rsync not found on that PC}"$'\n'
done
[ -n "$target" ] || die "cannot reach $host. Is it on? Is Tailscale up?"$'\n'"${errors%$'\n'}"

echo "send-to: $src -> $target:$dest/" >&2
if ! rsync -avP --mkpath -e ssh -- "$src" "$target:$dest/"; then
  die "copy not finished: run the same command again to resume it"
fi
echo "send-to: done" >&2
