# Patches to the recompiler

Drop `*.patch` files here and `scripts/setup.sh` applies them to the vendored
recompiler after checking out the pinned commit. This keeps runtime, control
and performance changes as reviewable text instead of a copy of someone else's
source tree.

The network adapter change (DEV9 with the SPEED/SMAP Ethernet chip and the host
relay) lives in `0001-network-adapter.patch`. Regenerate it from a vendor tree
that has the change with:

```
./scripts/export-patches.sh
```

It uses `git diff` inside `vendor/`, including files the change adds, and
writes the patch here. `--check` lists what would go in without writing it.

Two things to keep in mind:

- Patches are applied in name order, so number them.
- Nothing derived from the game's binary may go in a patch. Engine fixes,
  runtime behaviour and window/input changes are fine; translated game code is
  not, and the pre-commit hook blocks the file types that would carry it.
