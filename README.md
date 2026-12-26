# StrataComander

A dual-pane native file manager written in **pure STRATA** (zero `libc`, zero GTK/Qt/libwayland), rendering via an XRGB8888 software framebuffer directly over **Wayland** (`std.wayland`) with headless PPM export and automated self-tests.

![StrataComander dual-pane view with App Dock and MC command bar](shots/dual-pane.png)

> **Full reference:** Every feature, configuration option, and keybinding is documented in [`docs/MANUAL.md`](docs/MANUAL.md).

## Features & Everyday Controls

- **Quick-View & Native Image Preview (`Alt+F3`, `F3`, `Ctrl+Q`, or `View`):** opens a preview in the opposite pane. Text/code/hex previews auto-focus so `Up`/`Down`/`PgUp`/`PgDn`/`Home`/`End`/`Left`/`Right` and the mouse wheel scroll the file; press `Tab` to return focus to the file panel, `Esc`/`Alt+F3`/`F3` to close.
  - **Zero-libc Image Preview** (`std.image`, `std.png`, `std.jpeg`, `std.gif`): renders **JPEG** (Baseline/Sequential `SOF0`/`SOF1`, grayscale & YCbCr `4:4:4`/`4:2:2`/`4:2:0`/`4:4:0`/`4:1:1`, `DRI`/`RST`), **PNG** (1/2/4/8/16-bit, `PLTE` indexed, `tRNS` transparency, Adam7 interlace), **GIF** (`GIF87a`/`GIF89a`, LZW, transparency, interlace, frame count for animated GIFs), **BMP** (24/32-bit), **PPM**, **PGM**, and **TGA** (24/32-bit) scaled with preserved aspect ratio, alpha checkerboard for transparency, and format/dimension/fit metadata. Progressive JPEG (`SOF2`) reports parsed dimensions; **SVG** previews source lines. `Up`/`Down` stay in the file panel so you can step through images directly.
- **Built-in Editor (`F4` fullscreen / `Alt+F4` opposite pane):** `Alt+F4` opens the editor in the opposite pane (mirroring `Alt+F3` Quick-View); `F4` opens it fullscreen; `Alt+F3` switches from the editor back to Quick-View; `Esc` closes. *(Note: some Wayland/X11 window managers intercept `Alt+F4` to close the window unless rebound in WM settings.)*
- **MC-style Command Line:** always visible directly under the panels — type any shell command (or `cd <path>`, `clear`, `exit`) and press `Enter` (clicking `[cd]` in a panel prefills `cd `). Output appears in the console drawer below (`Ctrl+X` toggles it; `Ctrl+O` opens an external terminal in the active directory).
- **Planned File Operations (`F5`/`F6`/`F8`):** recursive directory copy (preserves executable bits, skips symlinks safely, refuses `".."`, same-path, and copying a directory into itself), move, and delete through a task engine with a progress bar and an `Overwrite / Skip / All / Cancel` conflict dialog.
- **Tabs (`Ctrl+T` / `Ctrl+W` / `Ctrl+Tab`):** up to 8 tabs per panel with a clickable tab strip (`+`/`x`) and per-pane directory history.
- **Sorting, Filtering & Masks:** click `NAME`/`SIZE`/`KIND` headers or press `Ctrl+F3`–`Ctrl+F6`; `Ctrl+S` applies a live quick filter; `Num +` / `Num −` / `Num *` select by mask with selected-size total in the panel footer.
- **Find & Compare:** `Alt+F7` / `Ctrl+F` recursive find (`c:` prefix greps file contents, results are jumpable); `Shift+F2` directory comparison and line diff.
- **Multi-Rename (`Ctrl+M`):** batch rename with `[N] [C] [F] [E] [Y] [M] [D] [T] [L] [U]` tokens and a live preview.
- **Archives as Directories:** `Enter` on `.zip`/`.tar`/`.tar.gz` opens the archive in the panel; `Backspace` walks back up and out; `Enter` on a member extracts it into the opposite panel; `Alt+F9` extracts all; `Alt+F5` creates a stored `.zip`.
- **Remote VFS (`Ctrl+N`):** connect to `ftp://` (native PASV) and `scp://` (SSH/SCP) hosts directly in either panel, browse directories, download/upload, mkdir, and delete.
- **Drive & Mount Switcher (`Ctrl+F1`/`Ctrl+F2`, or `Alt+F1`/`Alt+F2`):** scans mounted filesystems and favorites for the left/right pane.
- **Hotlist (`Ctrl+D`), User Menu (`F9`), External Tools (`Alt+T`), Command Palette (`Ctrl+P`):** all configurable via `strcomander.toml`.
- **Wayland Clipboard:** `Ctrl+Shift+C` copies selected paths and publishes them via `wl_data_device_manager`; `Ctrl+Shift+V` pastes (converting `text/uri-list` back into plain paths).
- **Keymap Profiles:** `[keys] keymap = "hybrid" | "mc" | "tc"` in `strcomander.toml`.

### Screenshots

All screenshots were rendered headlessly directly by `build/strata-comander` via `--dump-ppm`:

| Quick-View Code Preview (`Alt+F3`) | Structured Log Console (`Ctrl+L`) | Keyboard Reference (`F1`) |
| :---: | :---: | :---: |
| ![Quick-View](shots/quick-view.png) | ![Log Console](shots/log-console.png) | ![F1 Help](shots/help-cheatsheet.png) |

## Build & Run

Pre-built `linux-x86_64` binaries and release archives are attached to tagged builds on **GitHub Releases**.

To build from source, clone the companion [`Strata`](https://github.com/psiergiejuk/Strata) toolchain (`build/strata` or `bin/strata`) alongside this repository:

```bash
../Strata/build/strata build src/main.core -o build/strata-comander --release
```

Run interactively on Wayland:

```bash
./build/strata-comander
./build/strata-comander --left ~/projects --right /tmp
```

### Shell Integration

```bash
# mc -P equivalent: writes the active panel's directory to the given file on exit
./build/strata-comander --printwd-file /tmp/pwd && cd "$(cat /tmp/pwd)"
```

## App Dock (Right Edge)

A vertical strip of icon tiles on the right edge launches custom commands via `/bin/sh -c` (double-forked, detached — the UI never blocks). Configuration lives in `strcomander.toml`:

```toml
[apps]
"Terminal"   = "foot"
"Git log"    = "git log --oneline -20"
"Strata dev" = "/home/user/Strata/build/strata dev status"
"Disk usage" = "du -sh *"

[app_icons]
"Terminal"   = "icons/terminal.png"
"Git log"    = "icons/git.png"
"Strata dev" = "icons/strata.png"
"Disk usage" = "icons/disk.png"
```

- **Click a tile** — runs the command (hover shows the label). Supports `%f` (current entry name), `%p` (full path), and `%d` (current directory).
- **`Alt+A`** — hides/shows the dock (reclaiming the 54 px for the file panels).
- **Click `+`** — three-step in-app dialog (*name → command → icon PNG path*) that rewrites only `[apps]`/`[app_icons]` in `strcomander.toml` and reloads immediately.
- **Right-click a tile** — confirms removal (`Enter`/`Y` removes, `Esc`/`N` cancels) and updates `strcomander.toml`.
- **Icons** — PNG files decoded once at load time with the built-in image decoder (nearest-neighbour scaled). Missing/empty icon paths fall back to the first letter of the label on a deterministic color tile.
- **Limits:** 16 entries, 40-char labels, 160-char commands, 256-char icon paths; four sample icons ship in `icons/`.

## Built-in Editor (`F4`)

Zero-heap, zero-libc text viewer/editor (`src/editor.core`) with line numbers, syntax highlighting, `STRATA`/`JSON`/`TOML` badge, live `JSON OK` / `BAD JSON` validation, `Ln / Col` and byte count in the status bar, `[MODIFIED]` indicator, `Ctrl+S` Save, and `Esc` Close.

| Key / Input | Action |
|---|---|
| **`Tab`** | Opens completion list for identifier prefixes (2+ chars); without a prefix inserts a 4-space indent; pressed again steps down the list |
| **`↑` / `↓`** | Moves selection in the completion list |
| **`Enter`** | Accepts the highlighted suggestion; with the list closed breaks the line and preserves indentation (`+4` spaces after `{`) |
| **`Esc`** | Closes the completion list (a second `Esc` closes the editor) |
| **`Home` / `End`** | Start / end of the current line |
| **`Delete`** | Deletes the character under the cursor |
| **`Ctrl+Z` / `Ctrl+Y` / `Ctrl+Shift+Z`** | Undo / redo (both character edits and accepted completions) |
| **`Ctrl+Space`** | Opens completion list explicitly |
| **Left click** | Places the cursor at the clicked line/column, or accepts a clicked completion row |

Completion candidates combine static STRATA keywords/modules (`fn`, `var`, `const`, `buf`, `table`, `import`, `std.*`, etc.) with every identifier already present in the open file. Matching is case-insensitive, filters live as you type, keeps up to 48 candidates (12 visible) in a fixed 4 KB static buffer, and closes on any non-identifier character.

## Mouse Controls

- **Left click** — selects a row in either pane (double-click opens the file in the editor / Quick-View). Tabs, sortable column headers, pills, and the command palette are clickable.
- **Right click on a file row** — selects that row and opens the *File actions* menu (12 items): Open in QuickView, Edit in editor `[F4]`, Copy to other pane `[F5]`, Move to other pane `[F6]`, Rename `[F2]`, Delete `[F8]`, New folder `[F7]`, Find in files `[Ctrl+F]`, Pack to .zip `[Alt+F5]`, Extract archive `[Alt+F9]`, Copy full path, and Properties. `Enter` runs, `Esc` closes. Right-clicking outside a row does nothing.

## Log & Console (`Ctrl+X` / `Ctrl+L` / `Ctrl+K`)

The drawer under the panels has **two views**, toggled with `Ctrl+L`:

- **`OUTPUT`** — raw, multi-line result of the last operation or shell command, anchored to the tail so the newest lines stay visible.
- **`LOG`** (`src/log.core`) — structured static flight recorder: `64` slots × `160 B` (`10,240 B` static RAM; level + relative `ms` + length + `136 B` single-line message). Levels are `0=debug`, `1=info` *(default)*, `2=warn`, `3=error` (`4=off`), with colour-coded `[D]`/`[I]`/`[W]`/`[E]` tags, per-level counters (`D0 I26 W1 E1`), and a `drop N` counter when the ring wraps.

Producers include operation results (`ops._set_out_msg`, copy paths), user notices (`act._act_notice`), startup notices, and Wayland initialization error paths in `src/main.core`.

Controls: `Ctrl+X` toggles the drawer, `Ctrl+L` switches `OUTPUT` ↔ `LOG` (and opens the drawer), `Ctrl+K` clears both, and the mouse wheel scrolls the drawer (header shows `up N` when scrolled back). `Ctrl+O` opens an external terminal in the active panel's directory.

`--log-dump` prints the ring to stdout (oldest record first) for headless inspection:

```bash
# Default level (1 = info): records info/warn/error
$ ./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt --log-dump
self-test-ops: PASS (mkdir + copy + delete)
--- log ring ---
[I] Created directory: new_dir
[I] Copied file: 6 bytes
[I] Deleted selected entry.
--- end of log ---
records: 3
dropped: 0

# Same fixture with a read-only target -> error records (kept by --log-level 3)
[E] mkdir failed (directory may already exist or permission denied)
[E] Copy failed: cannot create destination file (permission denied?).
[E] Delete failed (directories must be empty).

# Comparing --log-level 1 (info+, default) vs --log-level 0 (debug+) on a 100-entry fixture:
# Note: normal file ops currently emit info/error only, so levels 0 and 1 match there;
# --log-fill generates mixed [D]/[I]/[W]/[E] entries to exercise filtering and ring wrap.
$ ./build/strata-comander --left /tmp --right /tmp --log-fill 100 --log-level 1 --log-dump --dump-ppm /tmp/sc.ppm
# skips 33 [D] lines -> 68 recorded (1 startup + 67 fixture): records 64, dropped 4

$ ./build/strata-comander --left /tmp --right /tmp --log-fill 100 --log-level 0 --log-dump --dump-ppm /tmp/sc.ppm
# keeps all [D] lines -> 101 recorded (1 startup + 100 fixture): records 64, dropped 37
```

Console/log CLI flags: `--console`, `--console-log`, `--log-level N` (`0..4`), `--log-dump` (plus render fixtures `--log-fill N`, `--out-fill N`, `--con-scroll N`).

## Headless Rendering & Self-Tests

When `WAYLAND_DISPLAY` is not set, render headlessly to PPM or run the built-in self-test suites:

```bash
# Run all 5 self-test suites in one shot (creates fixtures under /tmp)
./tests/run-self-tests.sh

# Headless PPM screenshot (1280x720 default)
./build/strata-comander --left tests --right tests --dump-ppm /tmp/sc.ppm

# Custom viewport & UI state flags
./build/strata-comander --width 1600 --height 900 --left tests --right tests --palette --dump-ppm /tmp/sc_pal.ppm

# Overlay screenshots for visual review (rename / find / delete / hotlist / usermenu / help / archive)
./build/strata-comander --left /tmp --right ~ --show-overlay rename --dump-ppm /tmp/rename.ppm
./build/strata-comander --left /tmp --right ~ --show-overlay help   --dump-ppm /tmp/help.ppm
./build/strata-comander --left /tmp/az --right /tmp/az/right --select pack.zip \
  --show-overlay archive --dump-ppm /tmp/archive.ppm

# Individual self-test suites:
./build/strata-comander --self-test-r45                                                      # engine (28 checks)
./build/strata-comander --self-test-ui                                                       # end-to-end actions (75 checks)
./build/strata-comander --self-test-mouse --left tests --right tests                         # hit-test & QuickView (1280x720)
./build/strata-comander --self-test-mouse --left tests --right tests --width 1600 --height 900
./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt       # mkdir+copy+delete (empty --right)
./build/strata-comander --self-test-r44 --left /tmp/src --right /tmp/dst --select long.txt   # QuickView scroll, cmdbar, recursive copy
```

Additional CLI flags implemented in `src/main.core`: `--scale`, `--run-action`, `--edit`, `--edit-side`, `--tools`, `--goto`, `--qv-scroll`, `--self-test-img`, `--self-test-proc`, `--proc-start`, `--proc-prev`, `--proc-attach`, `--proc-act`, `--proc-prod`, `--hover`, `--inspector`, `--no-inspector`.

## CI (GitHub Actions)

[`.github/workflows/build.yml`](.github/workflows/build.yml) clones [`psiergiejuk/Strata`](https://github.com/psiergiejuk/Strata), bootstraps the compiler with `make bootstrap` (needs only `sh` + `awk`, no Python, no LLVM), builds the app, runs all 5 self-test suites plus a headless PPM smoke test, and packages artifacts (and publishes a **GitHub Release** on `v*` tags):

| Target | Status (with current toolchain) |
|---|---|
| `linux-x86_64` | **Builds & tested** — statically linked ELF64, zero libc (~903 KB); runs 5 self-test suites + headless PPM render |
| `windows-x86_64` | Blocked in compiler: `windows-x86_64: __sys_time is not implemented on this target` |
| `universal-x86_64` | Blocked by the same error (embeds the Windows slice) |
| `linux-arm64` | Blocked in compiler: `linux-arm64: too many functions (>1024)` — experimental backend limit (this app has >1,600) |

The blocked legs use `continue-on-error` so they report the compiler message in the job summary and will automatically produce artifacts once the toolchain supports the missing lowering. The `package` job always produces a bundle (`strata-comander-<rev>-universal.tar.gz` + `.zip` + `SHA256SUMS`) containing every binary built in that run.

## Project Layout (`src/`, 26 modules, `16,661` lines)

| File | Lines | Responsibility |
| --- | ---: | --- |
| `src/ui_shell.core` | 2,827 | Dual-pane UI, tab strip, sortable headers, overlays (modal/progress/help), hit-testing |
| `src/act.core` | 1,997 | Action layer — every shortcut, click and menu entry ends up here |
| `src/ops.core` | 1,924 | Shell runner, `strcomander.toml` parsing, tools pane, palette items |
| `src/vfs.core` | 1,488 | Directory listing, sorting, filtering, selection, metadata |
| `src/main.core` | 1,153 | CLI parsing, Wayland lifecycle, event loop, self-test hooks |
| `src/uitest.core` | 800 | End-to-end action self-test (75 checks) |
| `src/remote.core` | 794 | Remote VFS: native FTP (PASV) and SSH/SCP |
| `src/editor.core` | 637 | Built-in text viewer/editor |
| `src/task.core` | 608 | Planned file operations, progress, conflict resolution |
| `src/arch.core` | 546 | zip / tar / tar.gz reader, stored-zip writer, extraction |
| `src/apps.core` | 467 | App dock: config, icons, command expansion (`%f`/`%p`/`%d`) |
| `src/img_view.core` | 372 | Native image preview (PNG/JPEG/GIF/BMP/PPM/TGA) |
| `src/mren.core` | 356 | Multi-Rename engine with live preview |
| `src/stest.core` | 356 | Engine self-test (28 checks) |
| `src/drives.core` | 321 | Drive / mount-point scanner for the `Ctrl+F1`/`Ctrl+F2` (`Alt+F1`/`Alt+F2`) switcher |
| `src/find.core` | 295 | Recursive find by name and by content |
| `src/mdl.core` | 272 | Modal engine: prompt / pick-list / confirm |
| `src/nav.core` | 260 | Tabs and per-pane directory history |
| `src/keys.core` | 232 | Keymap profiles (`hybrid`/`mc`/`tc`) and key predicates |
| `src/log.core` | 224 | Structured log: 4 levels, 64-slot ring, per-level counters, console view |
| `src/cmpr.core` | 207 | Directory compare and file diff |
| `src/clip.core` | 169 | Clipboard buffer + Wayland publish/paste |
| `src/fb.core` | 158 | XRGB8888 framebuffer drawing primitives |
| `src/icons.core` | 146 | `.rodata` nibble-packed bitmap icons |
| `src/theme.core` | 41 | Palette and theme colors |
| `src/font8x16.core` | 11 | Embedded 8×16 bitmap font wrapper |

## Historical Notes

See [`MISSING_IN_STRATA.md`](MISSING_IN_STRATA.md) for the archived log of early compiler bugs uncovered while building StrataComander (most have since been fixed in `Strata`).

## License

Licensed under the **Apache License 2.0** — see [`LICENSE`](LICENSE) for details.
