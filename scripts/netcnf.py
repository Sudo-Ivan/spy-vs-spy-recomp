#!/usr/bin/env python3
"""Write a PlayStation 2 LAN network configuration folder.

The game reads its network settings from the memory card, through the NETCNF
module. The emulated adapter serves that folder from the host instead (the
PS2_NETCNF_DIR variable the runtime reads), so a console browser visit is not
needed. This script produces the folder: BWNETCNF, net000.cnf, and the netcfg
"ifc"/"dev" files, which are stored in the console's small XOR/rotate
obfuscation and not as plain text.

    scripts/netcnf.py --dir games/spyvsspy/netcnf --ip 192.168.80.50

Every file is rewritten, so a folder can be regenerated with new settings.
"""

import argparse
import os
import sys

MAGIC = "# <Sony Computer Entertainment Inc.>"


def key_array(ilink_id=b"\0" * 8):
    """The 26-byte key the console derives from its i.Link id.

    The i.Link id is zero here (the port has no 1394 controller to read), which
    leaves the key with a 1 in every used position.
    """
    key = [0] * 26
    for i in range(8):
        key[i * 3 + 2] = (ilink_id[i] >> 5) + 1
        key[i * 3 + 3] = ((ilink_id[i] >> 2) & 7) + 1
        key[i * 3 + 4] = (ilink_id[i] & 3) + 1
    return key


def rol16(v, n):
    v &= 0xFFFF
    return ((v << n) | (v >> (16 - n))) & 0xFFFF if n % 16 else v


def ror16(v, n):
    v &= 0xFFFF
    return ((v >> n) | (v << (16 - n))) & 0xFFFF if n % 16 else v


def rol8(v, n):
    v &= 0xFF
    for _ in range(n):
        v = ((v << 1) | (v >> 7)) & 0xFF
    return v


def ror8(v, n):
    v &= 0xFF
    for _ in range(n):
        v = ((v >> 1) | (v << 7)) & 0xFF
    return v


def encode(data, ilink_id=b"\0" * 8):
    key = key_array(ilink_id)
    out = bytearray()
    for j in range(len(data) // 2):
        w = data[2 * j] | (data[2 * j + 1] << 8)
        w = rol16(w, key[(j % 24) + 2]) ^ 0xFFFF
        out += bytes((w & 0xFF, w >> 8))
    if len(data) % 2:
        out.append(rol8(data[-1], key[((len(data) // 2) % 24) + 2]) ^ 0xFF)
    return bytes(out)


def decode(data, ilink_id=b"\0" * 8):
    key = key_array(ilink_id)
    out = bytearray()
    for j in range(len(data) // 2):
        w = (data[2 * j] | (data[2 * j + 1] << 8)) ^ 0xFFFF
        w = ror16(w, key[(j % 24) + 2])
        out += bytes((w & 0xFF, w >> 8))
    if len(data) % 2:
        out.append(ror8(data[-1] ^ 0xFF, key[((len(data) // 2) % 24) + 2]))
    return bytes(out)


def write_folder(out_dir, ip, mask, gateway, name, dhcp):
    os.makedirs(out_dir, exist_ok=True)
    listing = (
        "0,1,net000.cnf,Combination1\n"
        f"1,1,ifc000.dat,{name}\n"
        "2,1,dev000.dat,SCE Ethernet (Network Adaptor)\n"
    )
    net = f'{MAGIC}\n\ninterface "{name}" "ifc000.dat" "dev000.dat"\n'
    # "-dhcp" is how the console browser writes a fixed address; leaving the
    # line out lets the network ask for one.
    ifc = f"{MAGIC}\n\ntype nic\n" + ("" if dhcp else "-dhcp\n")
    ifc += f"address {ip}\nnetmask {mask}\ngateway {gateway}\n"
    dev = f'{MAGIC}\n\ntype nic\nvendor "SCE"\nproduct "Ethernet (Network Adaptor)"\nphy_config auto\n'

    with open(os.path.join(out_dir, "BWNETCNF"), "w", newline="\n") as f:
        f.write(listing)
    with open(os.path.join(out_dir, "net000.cnf"), "w", newline="\n") as f:
        f.write(net)
    for fname, text in (("ifc000.dat", ifc), ("dev000.dat", dev)):
        with open(os.path.join(out_dir, fname), "wb") as f:
            f.write(encode(text.encode()))
    return out_dir


def address(text):
    """A dotted-quad IPv4 address, so a typo fails here and not in the game."""
    parts = text.split(".")
    if len(parts) != 4 or any(not p.isdigit() or int(p) > 255 for p in parts):
        raise argparse.ArgumentTypeError(f"not an IPv4 address: {text}")
    return text


def main():
    ap = argparse.ArgumentParser(description="Write a PS2 LAN configuration folder.")
    ap.add_argument("--dir", required=True, help="folder to write (PS2_NETCNF_DIR points here)")
    ap.add_argument("--ip", type=address, default="192.168.80.50", help="this console's address")
    ap.add_argument("--mask", type=address, default="255.255.255.0")
    ap.add_argument("--gateway", type=address, default="192.168.80.1")
    ap.add_argument("--name", default="Spy vs. Spy LAN")
    ap.add_argument("--dhcp", action="store_true", help="ask for an address instead of using --ip")
    ap.add_argument("--show", action="store_true", help="print the files back to check them")
    args = ap.parse_args()

    write_folder(args.dir, args.ip, args.mask, args.gateway, args.name, args.dhcp)
    print(f"wrote {args.dir} ({'dhcp' if args.dhcp else args.ip})")
    if args.show:
        for fname in ("ifc000.dat", "dev000.dat"):
            path = os.path.join(args.dir, fname)
            with open(path, "rb") as f:
                sys.stdout.write(f"--- {fname}\n{decode(f.read()).decode()}")


if __name__ == "__main__":
    main()
