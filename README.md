# StrataComander

A dual-pane native file manager written in **pure STRATA** (zero `libc`, zero GTK/Qt/libwayland), rendering via XRGB8888 software framebuffer directly over **Wayland** (`std.wayland`) with headless PPM export and automated self-tests.

## Layout (`src/`, 9 files, `4,276` lines)

| File | Lines | Responsibility |
| --- | ---: | --- |
| `src/main.core` | 626 | CLI parsing, Wayland lifecycle, event loop, self-tests |
| `src/ui_shell.core` | 1,477 | Dual-pane UI, command palette, quick-view, inspector, mouse hit-testing |
| `src/ops.core` | 1,015 | File operations (mkdir, copy, move, delete) and process view actions |
| `src/vfs.core` | 582 | Directory listing, sorting, metadata, filesystem helpers |
| `src/editor.core` | 220 | Built-in text viewer/editor |
| `src/fb.core` | 158 | XRGB8888 framebuffer drawing primitives (`fb_box`, text, layout) |
| `src/icons.core` | 146 | `.rodata` nibble-packed bitmap icons |
| `src/theme.core` | 41 | Palette and theme colors |
| `src/font8x16.core` | 11 | Embedded 8×16 bitmap font wrapper |

## Build

Requires the companion [`Strata`](../Strata) toolchain (`build/strata` or `bin/strata`):

```bash
../Strata/build/strata build src/main.core -o build/strata-comander --release
```

## Headless Rendering & Self-Tests

When `WAYLAND_DISPLAY` is not set, render headlessly to PPM or run built-in tests:

```bash
# Headless PPM screenshot (1280x720 default)
./build/strata-comander --left tests --right tests --dump-ppm /tmp/sc.ppm

# Optional viewport & UI state flags
./build/strata-comander --width 1600 --height 900 --left tests --right tests --palette --dump-ppm /tmp/sc_pal.ppm

# Built-in mouse hit-test & QuickView verification (1280x720 and 1600x900)
./build/strata-comander --self-test-mouse --left tests --right tests
./build/strata-comander --self-test-mouse --left tests --right tests --width 1600 --height 900

# Built-in file-ops verification (mkdir + copy + delete)
./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt

# Built-in Round 44 verification (Quick-View scroll+auto-focus + MC cmdbar + recursive dir copy + guards)
./build/strata-comander --self-test-r44 --left /tmp/src --right /tmp/dst --select long.txt
```

### Everyday Controls

- **Quick-View / Preview (`F3`, `Ctrl+Q`, `Shift+Enter`, or `View`):** automatically focuses text/code/hex previews so `Up`/`Down`/`PgUp`/`PgDn`/`Home`/`End`/`Left`/`Right` and the mouse wheel scroll the file; press `Tab` to return focus to the file panel, `Esc`/`F3` to close.
- **MC-style Command Line:** always visible directly under the panels — start typing any shell command (or `cd <path>`, `clear`, `exit`) and press `Enter` (clicking `[cd]` in a panel prefills `cd `). Output appears in the console drawer below (`Ctrl+O` toggles it).
- **`F5 Copy`:** copies both regular files and **directories recursively** (preserves executable bits, skips symlinks safely, refuses `".."`, same-path, and copying a directory into itself).

Other flags implemented in `src/main.core`: `--scale`, `--select`, `--run-action`, `--edit`, `--tools`, `--goto`, `--qv-scroll`, `--self-test-proc`, `--proc-start`, `--proc-prev`, `--proc-attach`, `--proc-act`, `--proc-prod`, `--hover`, `--inspector`, `--no-inspector`.

## Historical Notes

See [`MISSING_IN_STRATA.md`](MISSING_IN_STRATA.md) for the archived log of early compiler bugs uncovered while building StrataComander (most have since been fixed in `Strata`).
