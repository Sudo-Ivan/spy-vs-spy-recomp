#!/usr/bin/env python3
"""Check that a disc image is the PAL PS2 release of Spy vs. Spy.

Reads SYSTEM.CNF straight out of the ISO9660 filesystem, so nothing is
extracted and nothing large is read. Accepts a plain .iso or a .zip holding
one. Exits 0 when the serial matches, 3 when it is a different game, 2 when
the file cannot be read. Prints one line for scripts and one for humans.

This check is what makes "bring your own disc" real: the repo contains no
image, and the build refuses to run without a matching one.
"""

import re
import sys
import zipfile

WANTED = "SLES_530.78"
SECTOR = 2048


class SectorReader:
    """Read 2048-byte sectors from a file or from a member of a zip."""

    def __init__(self, fh):
        self.fh = fh

    def sector(self, lba, count=1):
        self.fh.seek(lba * SECTOR)
        data = self.fh.read(SECTOR * count)
        if len(data) < SECTOR * count:
            raise ValueError("image ends at sector %d, short read" % lba)
        return data


def open_image(path):
    lower = path.lower()
    if lower.endswith(".zip"):
        zf = zipfile.ZipFile(path)
        members = [m for m in zf.namelist() if m.lower().endswith(".iso")]
        if not members:
            raise ValueError("the zip holds no .iso")
        return zf.open(members[0])
    return open(path, "rb")


def find_root(reader):
    # Volume descriptors start at sector 16; the primary one has type 1.
    for lba in range(16, 32):
        vd = reader.sector(lba)
        if vd[1:6] != b"CD001":
            continue
        if vd[0] == 1:
            rec = vd[156:156 + 34]
            extent = int.from_bytes(rec[2:6], "little")
            size = int.from_bytes(rec[10:14], "little")
            return extent, size
        if vd[0] == 255:
            break
    raise ValueError("no ISO9660 primary volume descriptor, not a PS2 disc image")


def read_dir(reader, extent, size):
    entries = {}
    data = reader.sector(extent, (size + SECTOR - 1) // SECTOR)
    pos = 0
    while pos < size:
        length = data[pos]
        if length == 0:
            pos = (pos // SECTOR + 1) * SECTOR
            continue
        rec = data[pos:pos + length]
        name_len = rec[32]
        name = rec[33:33 + name_len].decode("latin-1")
        name = name.split(";")[0].upper()
        if name not in ("\x00", "\x01"):
            entries[name] = (
                int.from_bytes(rec[2:6], "little"),
                int.from_bytes(rec[10:14], "little"),
            )
        pos += length
    return entries


def read_file(reader, entry):
    extent, size = entry
    return reader.sector(extent, (size + SECTOR - 1) // SECTOR)[:size]


def main():
    if len(sys.argv) != 2:
        print("usage: verify-disc.py <disc.iso | disc.zip>", file=sys.stderr)
        return 2
    path = sys.argv[1]
    try:
        fh = open_image(path)
    except OSError as e:
        print("cannot open %s: %s" % (path, e), file=sys.stderr)
        return 2
    try:
        reader = SectorReader(fh)
        root = find_root(reader)
        entries = read_dir(reader, *root)
        if "SYSTEM.CNF" not in entries:
            print("%s is not a PS2 disc image: no SYSTEM.CNF" % path, file=sys.stderr)
            return 3
        cnf = read_file(reader, entries["SYSTEM.CNF"]).decode("latin-1", "replace")
    except (ValueError, zipfile.BadZipFile) as e:
        print("%s: %s" % (path, e), file=sys.stderr)
        return 2
    finally:
        fh.close()

    match = re.search(r"BOOT2\s*=\s*cdrom0:\\([^;\s]+)", cnf, re.I)
    if not match:
        print("%s has no BOOT2 line in SYSTEM.CNF" % path, file=sys.stderr)
        return 3
    serial = match.group(1).upper()
    if serial != WANTED:
        print(
            "wrong disc: this is %s, the port is for %s (PAL Spy vs. Spy)."
            % (serial, WANTED),
            file=sys.stderr,
        )
        return 3
    print("disc ok: %s" % WANTED)
    return 0


if __name__ == "__main__":
    sys.exit(main())
