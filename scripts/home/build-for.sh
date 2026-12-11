#!/usr/bin/env bash
# build-for: build the system of another PC on this one, to copy it there with apply-from.
usage() {
  cat <<'USAGE'
usage: build-for <host>

Builds the NixOS system of <host> on THIS PC and leaves it in the link ~/<host>-system. Nothing is
applied here. For a PC that cannot build for itself (the hp: 2 GB of RAM).

Steps: git pull --ff-only in ~/repositories/nixos-config, then nix build of the system of <host>.
Then, on <host>, run:   apply-from <this-pc>

When it is done: rm ~/<host>-system, then nix-clean (never nix-collect-garbage -d).
USAGE
}
die() { echo "build-for: $*" >&2; exit 1; }

case ${1-} in
  -h|--help) usage; exit 0 ;;
esac
[ $# -eq 1 ] || { usage >&2; exit 2; }
host=$1
[[ $host =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "not a host name: $host"

repo=${NIXOS_CONFIG_DIR:-$HOME/repositories/nixos-config}
[ -d "$repo/.git" ] || die "no nixos-config clone at $repo"
me=$(hostname)
[ "$host" != "$me" ] || die "$host is this PC: use nixos-rebuild (build-$host) to build for yourself"

# the hosts come from the flake itself
hosts=$(nix eval --json "$repo#nixosConfigurations" --apply builtins.attrNames 2>/dev/null) \
  || die "cannot read the hosts of the flake in $repo"
grep -q "\"$host\"" <<<"$hosts" || die "unknown host: $host. Known: $(tr -d '[]"' <<<"$hosts" | tr ',' ' ')"

mem_kb=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
if [ "${mem_kb:-0}" -lt 3000000 ]; then
  echo "build-for: warning: only $((mem_kb / 1024)) MB of memory available here; a build may fail. Use a stronger PC." >&2
fi
if [ -n "$(git -C "$repo" status --porcelain --untracked-files=no)" ]; then
  echo "build-for: warning: uncommitted changes in $repo are built too" >&2
fi

echo "build-for: git pull in $repo" >&2
git -C "$repo" pull --ff-only || die "git pull failed: fix the clone and run again"

link=$HOME/$host-system
echo "build-for: building $host (this can take a while)..." >&2
nix build "$repo#nixosConfigurations.$host.config.system.build.toplevel" -o "$link" \
  || die "the build failed; nothing was changed on $host"
out=$(readlink -f "$link")
size=$(nix path-info -S "$out" 2>/dev/null | awk '{printf "%.1f GiB", $2 / 1073741824}')

cat <<EOF

Built the system of $host: $out${size:+ (closure $size)}
Link: $link

Now, on $host:
    apply-from $me

Afterwards: rm $link, then nix-clean.
EOF
