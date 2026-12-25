# StrataComander

A dual-pane native file manager written in **pure STRATA** (zero `libc`, zero GTK/Qt/libwayland), rendering via XRGB8888 software framebuffer directly over **Wayland** (`std.wayland`) with headless PPM export and automated self-tests.

![StrataComander dual-pane view with App Dock and MC command bar](shots/dual-pane.png)

## Layout (`src/`, 26 modules, `16,595` lines)

| File | Lines | Responsibility |
| --- | ---: | --- |
| `src/ui_shell.core` | 2,827 | Dual-pane UI, tab strip, sortable headers, overlays (modal/progress/help), hit-testing |
| `src/act.core` | 1,997 | Action layer — every shortcut, click and menu entry ends up here |
| `src/ops.core` | 1,894 | Shell runner, `strcomander.toml` parsing, tools pane, palette items |
| `src/vfs.core` | 1,488 | Directory listing, sorting, filtering, selection, metadata |
| `src/main.core` | 1,116 | CLI parsing, Wayland lifecycle, event loop, self-test hooks |
| `src/uitest.core` | 800 | End-to-end action self-test (75 checks) |
| `src/remote.core` | 794 | Remote VFS: native FTP (PASV) and SSH/SCP |
| `src/editor.core` | 637 | Built-in text viewer/editor |
| `src/task.core` | 608 | Planned file operations, progress, conflict resolution |
| `src/arch.core` | 546 | zip / tar / tar.gz reader, stored-zip writer, extraction |
| `src/apps.core` | 467 | App dock: config, icons, command expansion (`%f`/`%p`/`%d`) |
| `src/img_view.core` | 372 | Native image preview (PNG/JPEG/GIF/BMP/PPM/TGA) |
| `src/mren.core` | 356 | Multi-Rename engine with live preview |
| `src/stest.core` | 356 | Engine self-test (28 checks) |
| `src/drives.core` | 321 | Drive / mount-point scanner for the Alt+F1 / Alt+F2 switcher |
| `src/find.core` | 295 | Recursive find by name and by content |
| `src/mdl.core` | 272 | Modal engine: prompt / pick-list / confirm |
| `src/nav.core` | 260 | Tabs and per-pane directory history |
| `src/keys.core` | 233 | Keymap profiles (`hybrid`/`mc`/`tc`) and key predicates |
| `src/log.core` | 224 | Structured log: 4 levels, 64-slot ring, per-level counters, console view |
| `src/cmpr.core` | 207 | Directory compare and file diff |
| `src/clip.core` | 169 | Clipboard buffer + Wayland publish/paste |
| `src/fb.core` | 158 | XRGB8888 framebuffer drawing primitives |
| `src/icons.core` | 146 | `.rodata` nibble-packed bitmap icons |
| `src/theme.core` | 41 | Palette and theme colors |
| `src/font8x16.core` | 11 | Embedded 8×16 bitmap font wrapper |

## Build

Requires the companion [`Strata`](../Strata) toolchain (`build/strata` or `bin/strata`):

```bash
../Strata/build/strata build src/main.core -o build/strata-comander --release
```

## App dock (right edge) — your own apps and commands, with icons

A vertical strip of icon tiles on the right edge. Each tile launches a command through
`/bin/sh -c` (double fork, detached — the UI never blocks). Everything lives in
`strcomander.toml`:

```toml
[apps]
"Terminal"   = "foot"
"Git log"    = "git log --oneline -20"
"Strata dev" = "/home/user/Strata/build/strata dev status"

[app_icons]
"Terminal"   = "icons/terminal.png"
"Git log"    = "icons/git.png"
```

- **Click a tile** — runs the command; hover shows the label next to the dock. The command is
  expanded like the F9 user menu: `%f` current entry name, `%p` full path, `%d` current directory.
- **Alt+A** — hides / shows the dock (the panels get the 54 px back).
- **Click `+`** — three-step dialog in-app: *name → command → icon PNG path*. Empty icon path
  means the fallback tile. The dialog **writes the entry into `strcomander.toml`** itself
  (it rewrites only the `[apps]`/`[app_icons]` sections and leaves the rest of the file
  byte for byte), then reloads — no restart needed.
- **Right click a tile** — asks `Remove from dock?` (Enter/Y removes, Esc/N cancels) and rewrites
  the config the same way.
- **Icons** — PNG files referenced from `[app_icons]`, decoded once at load time with the same
  decoder that drives the image preview, scaled with nearest-neighbour into the tile. A missing
  or unreadable file falls back to the first letter of the label on a colour derived from the
  name — so the dock always looks intentional, even with no icon files at all.
- Limits: 16 entries, 40-char labels, 160-char commands, 256-char icon paths; four sample
  icons ship in `icons/`.

## Editor (F4) — gedit-style, with STRATA completion

The built-in editor is the same zero-heap, zero-libc module (`src/editor.core`): line numbers,
syntax colours, `STRATA`/`JSON`/`TOML` badge, live `JSON OK` / `BAD JSON` check, `Ln / Col` and
byte count in the status bar, `[MODIFIED]` marker, `Ctrl+S Save`, `Esc Close`.

| Key / input | Action |
|---|---|
| **Tab** | completion list for the identifier prefix before the cursor (needs 2+ chars); without a prefix it inserts a 4-space indent; pressed again it walks down the list |
| **↑ / ↓** | move the selection in the open list |
| **Enter** | accept the suggestion; with the list closed it breaks the line *and keeps the indentation* (+4 spaces after `{`) |
| **Esc** | closes the list only (a second Esc closes the editor) |
| **Home / End** | start / end of the current line |
| **Delete** | deletes the character under the cursor |
| **Ctrl+Z / Ctrl+Y / Ctrl+Shift+Z** | undo / redo (single char edits *and* accepted completions) |
| **Ctrl+Space** | same list as Tab (for keyboards where Tab is muscle memory for indenting) |
| **Left click** | places the cursor at the clicked line and column (`ui_ed_cell` maps pixels with the very same constants the renderer uses) |
| click on a list row | accepts that completion |

Candidates are the static STRATA keyword/module list (`fn var const buf table import std if else
loop break continue return match true false no_alloc print i64 u64 u8 f64 usize std.*`) **plus every
identifier already present in the file** — i.e. gedit-style word completion, which is what makes it
useful inside a real module. The prefix match is case-insensitive, up to 48 candidates are kept and
12 are shown; typing filters the list live, any non-identifier character closes it. Nothing is
allocated: candidates are copied into a fixed 4 KB buffer (`_ed_comp[4096]`), offsets live in the
`ed_comp[48]` table.

## Mouse: left & right click

- **Left click** — select a row in either pane (double click opens the file in the editor /
  QuickView, as before). Clicks on tabs, headers, pills and the palette work unchanged.
- **Right click (evdev 273) on a file row** — selects that row and opens the *File actions*
  menu (12 entries): Open in QuickView, Edit in editor [F4], Copy [F5], Move [F6], Rename [F2],
  Delete [F8], New folder [F7], Find in files [Ctrl+F], Pack to .zip [Alt+F5], Extract archive
  [Alt+F9], Copy full path (clipboard), Properties (name / size / kind / path). Every item calls the same action function as its
  keyboard shortcut (one source of truth, no duplicated logic); `Enter` runs, `Esc` closes.
  Right click outside a row (background, header, empty pane) opens nothing.
- Plumbing: `std.wayland.last_button()` already reports the evdev code, so no toolchain change was
  needed; `ui_shell.ui_handle_click_btn(mx, my, now, btn)` takes the button, and the old
  `ui_handle_click(mx, my, now)` stays as an alias with `btn = 272` so every existing self-test
  keeps working.

## CI (GitHub Actions)

`.github/workflows/build.yml` builds the app with the STRATA toolchain cloned straight from
`github.com/psiergiejuk/Strata` (bootstrapped with `make bootstrap`; needs only `sh` + `awk`,
no Python, no LLVM) and publishes artifacts:

| Leg | State (measured with the published toolchain) |
|---|---|
| `linux-x86_64` | **builds** — ELF64, statically linked, zero libc (~882 KB); 5 self-test suites + a headless PPM render run on it |
| `windows-x86_64` | blocked in the compiler: `windows-x86_64: __sys_time is not implemented on this target` |
| `universal-x86_64` | blocked by the same error (the universal image embeds the Windows slice) |
| `linux-arm64` | blocked: `linux-arm64: too many functions (>1024)` — experimental backend limit, this app has >1500 |

The blocked legs are `continue-on-error` on purpose: they print the compiler's own message in the
job summary and will start producing artifacts by themselves the moment the toolchain learns the
missing lowering — without anyone editing the workflow. The `package` job always runs and produces
a **universal bundle** (`strata-comander-<rev>-universal.tar.gz` + `.zip` + `SHA256SUMS`) holding
every binary that the run actually managed to build.

## Log & console (`Ctrl+O` / `Ctrl+L` / `Ctrl+K`)

The drawer under the panels has **two sources**, switched with `Ctrl+L`:

* **OUTPUT** — the raw, multi-line result of the last operation (copy/delete/archive
  summary, command output, error text). Unchanged behaviour, plus a **tail anchor**:
  when the output is longer than the drawer, the newest lines are the visible ones
  (before this change the drawing started at line 1, so the end of a long listing was
  simply cut off).
* **LOG** — `src/log.core`: a structured flight recorder, `64` slots × `160 B`
  (`level` + relative `ms` + length + `136 B` text). Levels `0=debug 1=info 2=warn
  3=error` (`4=off`), per-level counters in the header (`D0 I26 W1 E1`), and a `drop N`
  counter so a full ring is visible instead of silent. One record = one console line
  (a message is cut at its first newline), `[D]/[I]/[W]/[E]` tags are colour-coded.

Producers: `ops._set_out_msg` (every operation result — `rc != 0` becomes `error`,
otherwise `info`), `act._act_notice` (every user-visible notice), the five Wayland
startup failure paths in `main.core`, plus a startup line. Nothing else in the app
printed to stdout, which is why the ring — not the terminal — is the sink.

Controls: `Ctrl+L` switches OUTPUT ↔ LOG (and opens the drawer), `Ctrl+K` clears both,
mouse wheel over the drawer scrolls (the header shows `up N` when scrolled back),
`Ctrl+O` / `Ctrl+X` still toggles the whole drawer.

Measured cost of this round:

| Metric | Before | After |
| --- | ---: | ---: |
| Binary on `origin/main` (`c75bc5c`) | 901,716 B | **923,953 B** (+22,237 B, +2.47 %) |
| Functions (`strata check`) | 1,605 | **1,660** (+55) |
| Static RAM for the ring | — | 10,240 B (`64 × 160`) |
| `--self-test-ui` checks | 62 | **75** (+13: ring wrap, level/view filters, tail anchor, scrolling) |

Per-frame cost of the panel was measured as a wash: the OUTPUT line count is cached
in `ops.ops_out_lines()` and recomputed only when the buffer length changes, so a
frame does no scanning at all; the whole-process render measurement (start + frame +
2.7 MB PPM write) differs by ≤ 2 ms between a 30-line and a full 16 KiB drawer, i.e.
inside the noise of that measurement.

`--log-dump` prints the whole ring to stdout, oldest record first, so a headless run is
inspectable without a display:

```bash
$ ./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt --log-dump
self-test-ops: PASS (mkdir + copy + delete)
--- log ring ---
[I] Created directory: new_dir
[I] Copied file: 6 bytes
[I] Deleted selected entry.
--- end of log ---
records: 3
dropped: 0

# same fixture, read-only target -> failure path
[E] mkdir failed (directory may already exist or permission denied)
[E] Copy failed: cannot create destination file (permission denied?).
[E] Delete failed (directories must be empty).

# --log-level 3 keeps errors only; --log-fill 100 --log-level 0 wraps the ring
records: 64
dropped: 37
```

CLI flags added for scripted/visual checks: `--console`, `--console-log`,
`--log-level N` (0..4), `--log-dump`. The render fixtures `--log-fill N`,
`--out-fill N` and `--con-scroll N` exist only to produce deterministic screenshots.

Note: the copy paths (`_ops_set_copy_ok_msg`, `_ops_set_copy_dir_ok_msg`) write the
OUTPUT buffer directly with `fmt`, so they bypassed the log at first; they now emit an
`info` record too — that is why a plain mkdir/copy/delete run shows three records.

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

# Built-in file-ops verification (mkdir + copy + delete) — needs an EMPTY --right dir
./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt

# Built-in Round 44 verification (Quick-View scroll+auto-focus + MC cmdbar + recursive dir copy + guards)
# fixtures: --left needs a 100+ line long.txt and a copy_src/ directory, --right must be empty
./build/strata-comander --self-test-r44 --left /tmp/src --right /tmp/dst --select long.txt

# Engine self-test: tabs, sorting, filters, masks, rename, mren, compare, diff, find,
# copy/delete tasks, zip+tar round trips, hotlist, keymap profiles, modals (28 checks)
./build/strata-comander --self-test-r45

# End-to-end action self-test: drives the real action layer and verifies the files
# on disk (tabs, sort, hidden, swap, sync, filter, rename, mkdir, delete, copy, insert)
./build/strata-comander --self-test-ui
```

### One-shot test run

```bash
./tests/run-self-tests.sh          # builds fixtures, runs r45 + ui + mouse + ops + r44
```

### Screenshots

All renders below were generated headlessly directly by `build/strata-comander` via `--dump-ppm`:

| Dual-Pane + App Dock + MC Command Bar | Quick-View Code Preview (`Alt+F3`) |
| --- | --- |
| ![Dual-Pane](shots/dual-pane.png) | ![Quick-View](shots/quick-view.png) |

| Structured Log Console (`Ctrl+L`) | Keyboard Reference (`F1`) |
| --- | --- |
| ![Log Console](shots/log-console.png) | ![F1 Help](shots/help-cheatsheet.png) |

### Overlay screenshots for visual review

```bash
# rename prompt / find dialog / delete confirmation / hotlist / user menu / F1 cheat sheet
./build/strata-comander --left /tmp --right ~ --show-overlay rename --dump-ppm /tmp/rename.ppm
./build/strata-comander --left /tmp --right ~ --show-overlay help   --dump-ppm /tmp/help.ppm
./build/strata-comander --left /tmp/az --right /tmp/az/right --select pack.zip \
  --show-overlay archive --dump-ppm /tmp/archive.ppm   # archive browsing
```

### Shell integration

```bash
# mc -P equivalent: the active panel's directory is written to the given file
./build/strata-comander --printwd-file /tmp/pwd && cd "$(cat /tmp/pwd)"
```

**Full documentation of every feature and keybinding lives in [`docs/MANUAL.md`](docs/MANUAL.md).**

### Everyday Controls

- **Quick-View / Image Preview (`Alt+F3`, `F3`, `Ctrl+Q`, or `View`):** opens the preview in the opposite pane (replacing the old `Shift+Enter` toggle). Text/code/hex previews auto-focus so `Up`/`Down`/`PgUp`/`PgDn`/`Home`/`End`/`Left`/`Right` and the mouse wheel scroll the file; press `Tab` to return focus to the file panel, `Esc`/`Alt+F3`/`F3` to close.
  - **Native Image Preview** (zero-libc via `std.image` + `std.png` + `std.jpeg` + `std.gif`): renders **JPEG** (Baseline/Sequential `SOF0`/`SOF1`, grayscale & YCbCr `4:4:4`/`4:2:2`/`4:2:0`/`4:4:0`/`4:1:1`, `DRI`/`RST`), **PNG** (1/2/4/8/16-bit, `PLTE` indexed, `tRNS` transparency, Adam7 interlace), **GIF** (`GIF87a`/`GIF89a`, LZW, transparency, interlace, frame count for animated GIFs), **BMP** (24/32-bit), **PPM**, **PGM**, and **TGA** (24/32-bit) scaled with preserved aspect ratio, alpha checkerboard for transparency, and format/dimension/fit metadata. Progressive JPEG (`SOF2`) reports parsed dimensions clearly; **SVG** previews source lines. `Up`/`Down` stay in the file panel so you can step through images directly.
- **Editor in Opposite Pane (`Alt+F4`) / Fullscreen (`F4`):** `Alt+F4` opens the built-in editor in the opposite pane (mirroring `Alt+F3` Quick-View); `F4` opens it fullscreen; `Alt+F3` switches directly from the editor back to Quick-View; `Esc` closes. *(Note: some Wayland/X11 window managers intercept `Alt+F4` to close the window unless rebound in WM settings.)*
- **MC-style Command Line:** always visible directly under the panels — start typing any shell command (or `cd <path>`, `clear`, `exit`) and press `Enter` (clicking `[cd]` in a panel prefills `cd `). Output appears in the console drawer below (`Ctrl+O` toggles it).
- **`F5 Copy`:** copies both regular files and **directories recursively** (preserves executable bits, skips symlinks safely, refuses `".."`, same-path, and copying a directory into itself).

### What else is in here

- **Tabs** — `Ctrl+T` new, `Ctrl+W` close, `Ctrl+Tab` cycle, clickable tab strip with `+`/`x` (8 tabs per panel).
- **Sorting** — click `NAME`/`SIZE`/`KIND` headers or `Ctrl+F3..Ctrl+F6`, direction arrow on the active column.
- **Quick filter** — `Ctrl+S`, applied live while you type; footer shows `filter: …`.
- **Masks** — `Num +` / `Num −` / `Num *`, plus selected-size sum in the panel footer.
- **Planned operations** — `F5`/`F6`/`F8` run through a task engine with a progress bar and an `Overwrite / Skip / All / Cancel` conflict dialog.
- **Find files** — `Alt+F7`, `c:` prefix greps file contents; results are jumpable.
- **Compare** — `Shift+F2` directory comparison and line diff.
- **Multi-Rename** — `Ctrl+M` with `[N] [C] [F] [E] [Y] [M] [D] [T] [L] [U]` tokens and a live preview.
- **Archives as directories** — `Enter` on a `.zip`/`.tar`/`.tar.gz` turns the panel into the
  archive: descend into member folders, `Backspace` walks back up (and out), `Enter` on a
  member extracts it into the opposite panel, `Alt+F9` extracts everything, `Alt+F5` creates
  a stored zip.
- **Hotlist (`Ctrl+D`)**, **user menu (`F9`)**, **external tools (`Alt+T`)**, **command palette (`Ctrl+P`)** — all configurable via `strcomander.toml`.
- **Clipboard** — `Ctrl+Shift+C` copies the selected paths and publishes them to the desktop
  clipboard through `wl_data_device_manager` (works from other applications too);
  `Ctrl+Shift+V` pastes, converting `text/uri-list` selections back into plain paths.
- **Keymap profiles** — `[keys] keymap = "hybrid" | "mc" | "tc"`.

Other flags implemented in `src/main.core`: `--scale`, `--select`, `--run-action`, `--edit`, `--edit-side`, `--tools`, `--goto`, `--qv-scroll`, `--printwd-file`, `--show-overlay`, `--self-test-r45`, `--self-test-ui`, `--self-test-img`, `--self-test-proc`, `--proc-start`, `--proc-prev`, `--proc-attach`, `--proc-act`, `--proc-prod`, `--hover`, `--inspector`, `--no-inspector`.

## Historical Notes

See [`MISSING_IN_STRATA.md`](MISSING_IN_STRATA.md) for the archived log of early compiler bugs uncovered while building StrataComander (most have since been fixed in `Strata`).
