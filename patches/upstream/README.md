# Patches to the recompiler

Drop `*.patch` files here and `scripts/setup.sh` applies them to the vendored
recompiler after checking out the pinned commit. This keeps control, graphics
and performance changes as reviewable text instead of a copy of someone else's
source tree.

Make one from a changed vendor tree with:

```
cd vendor/ps2-native-recomp
git diff > ../../patches/upstream/01-my-change.patch
```

Two things to keep in mind:

- Patches are applied in name order, so number them.
- Nothing derived from the game's binary may go in a patch. Engine fixes,
  runtime behaviour and window/input changes are fine; translated game code is
  not, and the pre-commit hook blocks the file types that would carry it.
