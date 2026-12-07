#!/usr/bin/env python3
"""Wake a PC with a Wake-on-LAN magic packet.

Usage:
  wol <name>    wake the PC called <name>
  wol -l        list the known names

The names are in ~/.config/wol/hosts (local to each machine, never in git), one PC per line:
  name xx:xx:xx:xx:xx:xx
Lines starting with # are ignored. Use the MAC of the wired card.

At home, with the file, the packet is sent from this machine. Elsewhere, or on a machine without
the file, the relay (RELAY below) is asked to send it (over SSH, with its own copy of the file).

  wol --forced  for the relay's authorized_keys: restrict,command="/usr/local/bin/wol --forced"
                Accepts only "wol -l" and "wol --direct <name>" from the SSH client.
"""
# The same file lives in python-scripts/wake-on-lan/wake_on_lan.py (private repo, used by the relay)
# and nixos-config/scripts/home/wol.py (public repo, the PCs): keep the two identical.
import os
import re
import socket
import subprocess
import sys

HOSTS_FILE = os.path.expanduser("~/.config/wol/hosts")
LAN_PREFIX = "192.168.1."
BROADCAST = LAN_PREFIX + "255"
# The always-on machine at home that sends the packet when we are away: to move the job elsewhere,
# change this line (it needs an SSH alias "<name>-ts", this script as `wol` and its own hosts file).
RELAY = "tools"
# Machines that are always on at home, with the names known_hosts may use for them: their SSH host
# keys tell our LAN apart from any other network that happens to use the same addresses.
HOME_MARKERS = {
    LAN_PREFIX + "10": (LAN_PREFIX + "10", "zimablade"),
    LAN_PREFIX + "11": (LAN_PREFIX + "11", "homelab"),
}
NAME_RE = re.compile(r"[A-Za-z0-9][A-Za-z0-9_-]*")


def fail(message):
    print(f"wol: {message}", file=sys.stderr)
    sys.exit(2)


def load_hosts():
    try:
        with open(HOSTS_FILE) as f:
            lines = f.readlines()
    except FileNotFoundError:
        fail(f"no list of PCs. Create {HOSTS_FILE} with one line per PC:\n"
             "  name xx:xx:xx:xx:xx:xx")
    hosts = {}
    for number, line in enumerate(lines, 1):
        fields = line.split()
        if not fields or fields[0].startswith("#"):
            continue
        mac = fields[1].replace(":", "").replace("-", "") if len(fields) == 2 else ""
        if not NAME_RE.fullmatch(fields[0]) or not re.fullmatch(r"[0-9A-Fa-f]{12}", mac):
            fail(f"{HOSTS_FILE}, line {number}: expected 'name xx:xx:xx:xx:xx:xx'")
        hosts[fields[0]] = bytes.fromhex(mac)
    return hosts


def on_lan():
    """True if this machine has a route to the LAN broadcast from a 192.168.1.x address."""
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
            sock.connect((BROADCAST, 9))
            return sock.getsockname()[0].startswith(LAN_PREFIX)
    except OSError:
        return False


def ed25519_keys(text):
    keys = set()
    for line in text.splitlines():
        fields = line.split()
        if not line.startswith("#") and "ssh-ed25519" in fields[:-1]:
            keys.add(fields[fields.index("ssh-ed25519") + 1])
    return keys


def run_output(command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return ""


def at_home():
    if not on_lan():
        return False
    for address, names in HOME_MARKERS.items():
        known = set()
        for name in names:
            known |= ed25519_keys(run_output(["ssh-keygen", "-F", name]))
        if known and known & ed25519_keys(
                run_output(["ssh-keyscan", "-T", "2", "-t", "ed25519", address])):
            return True
    return False


def send(name):
    hosts = load_hosts()
    if name not in hosts:
        fail(f"'{name}' is not in {HOSTS_FILE} (see: wol -l)")
    packet = b"\xff" * 6 + hosts[name] * 16
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
            for _ in range(3):
                sock.sendto(packet, (BROADCAST, 9))
    except OSError as error:
        fail(f"could not send the packet: {error}")
    print(f"Magic packet for {name} sent from {socket.gethostname()}")


def relay(*args):
    """Run wol on the relay. Returns its exit status (255: not reachable)."""
    try:
        return subprocess.run(["ssh", "-o", "ConnectTimeout=8", RELAY + "-ts",
                               "wol", *args]).returncode
    except OSError:
        return 255


def forced():
    """Forced command of a restricted key: nothing but listing the names or waking one of them."""
    fields = os.environ.get("SSH_ORIGINAL_COMMAND", "").split()
    if fields == ["wol", "-l"]:
        print("\n".join(load_hosts()))
    elif len(fields) == 3 and fields[:2] == ["wol", "--direct"] and NAME_RE.fullmatch(fields[2]):
        send(fields[2])
    else:
        fail("this key can only run 'wol -l' and 'wol --direct <name>'")
    return 0


def main(args):
    if args == ["--forced"]:
        return forced()
    if args in ([], ["-h"], ["--help"]):
        print(__doc__)
        return 0 if args else 1
    is_relay = socket.gethostname() == RELAY
    has_file = os.path.exists(HOSTS_FILE)
    if args == ["-l"]:
        if not has_file and not is_relay:
            status = relay("-l")
            if status != 255:
                return status
        print("\n".join(load_hosts()))
        return 0
    direct = args[0] == "--direct"
    if direct:
        args = args[1:]
    if len(args) != 1 or not NAME_RE.fullmatch(args[0]):
        fail("usage: wol <name> | wol -l")
    name = args[0]
    if direct or is_relay or (has_file and at_home()):
        send(name)
        return 0
    status = relay("--direct", name)
    if status == 255 and on_lan():
        print(f"wol: {RELAY} not reachable, sending on this network", file=sys.stderr)
        send(name)
        return 0
    if status == 255:
        fail(f"{RELAY} not reachable (is Tailscale up?)")
    return status


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
