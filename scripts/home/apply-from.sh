#!/usr/bin/env bash
# apply-from: take the system built for THIS PC by another PC (build-for) and make it the next boot.
usage() {
  cat <<'USAGE'
usage: apply-from [--yes] [--reboot] <builder>

Run on the PC that receives the system, after "build-for <this-pc>" on <builder>. <builder> is its ssh
name (soyo, ...): the home address is tried first, then <builder>-ts (Tailscale).

It reads the built path from <builder>:~/<this-pc>-system, checks that it is the system of THIS PC and that
there is room, copies it (nix copy, as root, because the path is not signed), sets it as the system
profile and prepares the next boot (switch-to-configuration boot). Nothing changes until the reboot.
It asks before copying and before the reboot.

  --yes     do not ask before the copy
  --reboot  reboot at the end without asking
USAGE
}
die() { echo "apply-from: $*" >&2; exit 1; }
ask() { local a; read -r -p "$1 [y/N] " a; [[ $a == [yY]* ]]; }

yes=0 reboot=0 builder=
for a in "$@"; do
  case $a in
    -h|--help) usage; exit 0 ;;
    --yes) yes=1 ;;
    --reboot) reboot=1 ;;
    -*) die "unknown option: $a (see --help)" ;;
    *) [ -z "$builder" ] || die "one builder only"; builder=$a ;;
  esac
done
[ -n "$builder" ] || { usage >&2; exit 2; }
[[ $builder =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "not a host name: $builder"
me=$(hostname)
[ "$builder" != "$me" ] || die "the builder must be another PC"
[ "$(id -u)" -ne 0 ] || die "run it as your normal user (it uses sudo where needed)"

# which name of the builder answers (home first, then Tailscale)
target=
for name in "$builder" "$builder-ts"; do
  [[ $builder == *-ts && $name != "$builder" ]] && continue
  echo "apply-from: trying $name..." >&2
  if path=$(ssh -o ConnectTimeout=4 -o PasswordAuthentication=no -o KbdInteractiveAuthentication=no \
      "$name" "readlink -f \"\$HOME/$me-system\"" 2>/dev/null) && [ -n "$path" ]; then
    target=$name
    break
  fi
done
[ -n "$target" ] || die "cannot read ~/$me-system on $builder. Is it on? Did you run: build-for $me ?"

[[ $path == /nix/store/*-nixos-system-"$me"-* ]] || die "$path is not the system of $me: refusing"

size_b=$(ssh "$target" "nix --extra-experimental-features nix-command path-info -S \"$path\"" 2>/dev/null | awk '{print $2}')
avail_b=$(df -B1 --output=avail /nix/store | tail -1 | tr -d ' ')
echo "apply-from: $path" >&2
if [ -n "$size_b" ]; then
  echo "apply-from: closure $((size_b / 1073741824)) GiB, free here $((avail_b / 1073741824)) GiB (only missing parts are copied)" >&2
fi
[ "$avail_b" -gt 2147483648 ] || die "less than 2 GiB free in /nix/store: run nix-clean first"
if [ -n "$size_b" ] && [ "$avail_b" -lt "$size_b" ]; then
  echo "apply-from: warning: less free space than the whole closure; it may still fit if most of it is here" >&2
fi

[ $yes = 1 ] || ask "Copy it from $target and set it for the next boot?" || { echo "apply-from: stopped, nothing changed"; exit 0; }

# root has no ssh config and no agent: use the ones of this user
export NIX_SSHOPTS="-F $HOME/.ssh/config -i $HOME/.ssh/id_ed25519 -o UserKnownHostsFile=$HOME/.ssh/known_hosts"
# One sudo for all three steps: the copy can take long (and asks for the key passphrase), so a second
# sudo afterwards would find its timestamp expired and stop the script half way.
sudo env NIX_SSHOPTS="$NIX_SSHOPTS" bash -c '
  nix --extra-experimental-features nix-command copy --no-check-sigs --from "ssh://$1" "$2" || exit 10
  nix-env -p /nix/var/nix/profiles/system --set "$2" || exit 11
  "$2/bin/switch-to-configuration" boot || exit 12
' apply-from "$target" "$path"
rc=$?
case $rc in
  0) ;;
  10) die "the copy failed; nothing was changed (run it again to resume)" ;;
  11|12)
    echo "apply-from: the copy is done but a later step failed. To finish by hand:" >&2
    echo "  sudo nix-env -p /nix/var/nix/profiles/system --set $path" >&2
    echo "  sudo $path/bin/switch-to-configuration boot" >&2
    exit 1 ;;
  *) die "sudo or the copy stopped (exit $rc); nothing was changed unless the copy finished (run it again)" ;;
esac

echo "apply-from: done. The new system starts at the next boot."
if [ $reboot = 1 ] || ask "Reboot now?"; then
  exec sudo reboot
fi
echo "apply-from: not rebooted. On $builder: rm ~/$me-system, then nix-clean."
