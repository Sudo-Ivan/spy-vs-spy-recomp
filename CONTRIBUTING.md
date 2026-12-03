# Contributing

This repository holds the build and launch scripts, not the game.

- Never commit game data. That includes disc images, extracted executables,
  memory cards, save states, screenshots, logs and translated code. The
  pre-commit hook blocks the usual file types, but do not rely on it alone.
- Runtime or recompiler changes belong upstream. If a fix has to be carried
  here before it lands, put it in `patches/upstream/` as a text patch.
- Keep shell scripts POSIX-friendly where practical and run `bash -n` on them.
- Reports about a broken port need the disc serial, the build name, the steps
  and the log. Logs live in `games/<name>/logs`; they are ignored by git and
  may contain game data, so paste only the relevant lines.

The port is tested against the PAL release `SLES-53078` only. Other regions and
the Xbox version are out of scope.
