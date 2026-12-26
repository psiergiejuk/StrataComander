# StrataComander — User Manual

Version 0.1.0 · pure-STRATA native file manager · zero `libc`, zero heap, zero GUI toolkit.

This manual documents **every** feature and keybinding of StrataComander. It is the
companion document to [`README.md`](../README.md) (build & quick start) and
[`MISSING_IN_STRATA.md`](../MISSING_IN_STRATA.md) (compiler-bug archaeology).

---

## Mouse

- **Left click** — select the row under the cursor; double click opens the file (editor / QuickView).
- **Right click** on a file row — *File actions* menu: Open in QuickView, Edit [F4], Copy [F5],
  Move [F6], Rename [F2], Delete [F8], New folder [F7], Find in files [Ctrl+F]. `Enter` runs,
  `Esc` closes; right click outside a row does nothing.

## Table of contents

1. [Design in one paragraph](#1-design-in-one-paragraph)
2. [Building and running](#2-building-and-running)
3. [Command-line reference](#3-command-line-reference)
4. [Screen layout](#4-screen-layout)
5. [Panes and tabs](#5-panes-and-tabs)
6. [Navigation](#6-navigation)
7. [Sorting, filtering, hidden files](#7-sorting-filtering-hidden-files)
8. [Selection and masks](#8-selection-and-masks)
9. [File operations (copy / move / delete / mkdir / rename)](#9-file-operations)
10. [Archives](#10-archives)
11. [Find files](#11-find-files)
12. [Compare directories / diff files](#12-compare-directories--diff-files)
13. [Multi-Rename tool](#13-multi-rename-tool)
14. [Quick View, image preview, editor](#14-quick-view-image-preview-editor)
15. [Command line and clipboard](#15-command-line-and-clipboard)
16. [User menu and external tools](#16-user-menu-and-external-tools)
17. [Keymap profiles](#17-keymap-profiles)
18. [Configuration file reference](#18-configuration-file-reference)
19. [Self-tests](#19-self-tests)
20. [Architecture and module map](#20-architecture-and-module-map)
21. [Limits, known limitations, troubleshooting](#21-limits-known-limitations-troubleshooting)
22. [Appendix A — complete keybinding table](#appendix-a--complete-keybinding-table)
23. [Appendix B — action ids (`act_run`)](#appendix-b--action-ids)
24. [Appendix C — task/operation error codes](#appendix-c--task-error-codes)

---

## 1. Design in one paragraph

StrataComander is a two-panel ("orthodox") file manager in the Norton/Midnight/Far
Commander tradition, written entirely in STRATA. It draws with a software XRGB8888
framebuffer directly over Wayland (`std.wayland`), reads directories with raw
`getdents64`/`lstat` syscalls, and touches the filesystem only through `std.sys`/`std.fs`.
There is no `libc`, no `libwayland`, no GTK/Qt, no memory allocator: all buffers are
statically sized module-level `buf` declarations, and "allocation" is bounds-checked
index arithmetic. Every keyboard shortcut, panel click, toolbar button and context-menu
entry funnels into one action layer (`src/act.core`), so behaviour cannot drift between
input paths.

---

## 2. Building and running

StrataComander needs the companion [Strata](../Strata) toolchain (`build/strata`):

```bash
cd StrataComander
../Strata/build/strata build src/main.core -o build/strata-comander
./build/strata-comander
```

The binary opens a Wayland window (975 × 640 by default, resizeable). When
`WAYLAND_DISPLAY` is not set — or when a `--dump-ppm`/`--self-test-*` flag is used — the
program stays fully headless, which is how CI exercises it.

Current build: **~690 KB**, **11 779 lines** of STRATA across 22 modules.

---

## 3. Command-line reference

| Flag | Effect |
| --- | --- |
| `--left DIR` / `--right DIR` | Initial directory of the left / right panel |
| `--width W` `--height H` `--scale S` | Framebuffer size and UI scale (1 = 100 %, 2 = 200 %) |
| `--select NAME` | Put the cursor on `NAME` in the left panel |
| `--dump-ppm FILE` | Render one frame headlessly and write it as a binary PPM, then exit |
| `--printwd-file FILE` | Write the active panel's directory into `FILE` (mc `-P` equivalent; written at start-up and on exit) |
| `--self-test-r45` | 28-check engine self-test (tabs, sort, filter, masks, rename, mren, compare, diff, find, copy/delete tasks, zip/tar, hotlist, keymap, modals, du) |
| `--self-test-ui` | 75-check end-to-end action test (drives `act_run` / `act_modal_key`, the right-click menu and the editor, and verifies the resulting files) |
| `--self-test-ops` | mkdir + copy + delete regression (`--left`/`--right`/`--select` required) |
| `--self-test-mouse` | Mouse hit-testing, double-click edit, palette, quick-view, quit |
| `--self-test-r44` | Quick-View scroll + command bar + recursive directory copy + guards |
| `--self-test-img` | Native image decoder check |
| `--self-test-proc` | Process-view / inspector check |
| `--proc-start`, `--proc-prev`, `--proc-attach`, `--proc-act`, `--proc-prod` | Process-view driving hooks for tests |
| `--run-action NAME` | Run a STRATA toolchain action at start-up (`check`, `test`, `build`, `run`, `xray`, `dev`) |
| `--palette`, `--inspector`, `--no-inspector`, `--edit`, `--edit-side`, `--tools`, `--goto` | Start with an overlay already open |
| `--hover X Y`, `--qv-scroll N` | Force hover position / Quick-View scroll offset (used for visual regression) |
| `--show-overlay NAME` | Open an overlay before dumping: `help`, `rename`, `find`, `filter`, `confirm`, `hotlist`, `usermenu`, `archive` (enters the selected archive) |

Examples:

```bash
# screenshot of the normal dual-pane view
./build/strata-comander --left /tmp --right ~ --dump-ppm /tmp/sc.ppm

# screenshot with the F1 cheat sheet open
./build/strata-comander --left /tmp --right ~ --show-overlay help --dump-ppm /tmp/help.ppm

# shell-wrapper integration: strcomander changes directory, shell picks it up
./build/strata-comander --printwd-file /tmp/pwd && cd "$(cat /tmp/pwd)"
```

---

## App dock (right edge)

The dock is driven by two sections of `strcomander.toml`: `[apps]` (label = command for
`/bin/sh -c`) and `[app_icons]` (label = path to a PNG icon). Click a tile to launch, hover to
see the label, click `+` for the in-app three-step wizard (name → command → icon path) which
saves straight into the config, right-click a tile to remove it (config rewritten, other
sections untouched). Icons are decoded once per load; a missing file falls back to a letter tile.
Up to 16 entries. Commands support the same `%f` (entry name), `%p` (full path) and `%d` (current
directory) expansion as the F9 user menu, and `Alt+A` hides/shows the dock.

## Editor (F4) — keys

`Tab` (or `Ctrl+Space`) completes — static STRATA words plus every identifier from the current
file; `Up/Down` move the selection, `Enter` accepts or breaks the line with auto-indent (keeps the
indent, +4 spaces after `{`), `Esc` closes the list first and the editor second, `Home/End` jump
within the line, `Delete` removes the character under the cursor, **`Ctrl+Z` / `Ctrl+Y`** undo and
redo (also for accepted completions), and a **left click places the cursor** at the clicked line
and column. `Ctrl+S` saves, the header shows `[MODIFIED]` and the status bar shows `Ln / Col` and
the byte count.


## 4. Screen layout

```
┌ top bar ────────────────────────────────────────────────────────────────┐
│ logo  STRATA COMMANDER   [Proc] [Tools]                    [Palette] ... │
├ left panel ───────────────────────┬ right panel ────────────────────────┤
│ tab strip:  [l] [+]                │ tab strip:  [r] [+]                 │
│ /tmp/l                        [cd] │ /home/user                     [cd] │
│ NAME ^        SIZE      KIND       │ NAME ^        SIZE     KIND         │
│ ..            <DIR>     DIR        │ ..            <DIR>    DIR          │
│ sub           <DIR>     DIR        │ docs          <DIR>    DIR          │
│ demo.txt      6 B       TXT        │                                    │
│ 1 dirs  2 files  20 B              │ 1 dirs  0 files  0 B                │
├ command line ───────────────────────────────────────────────────────────┤
│ /tmp/l$ type command or cd <path>…                                      │
├ console drawer (toggle Ctrl+X) ─────────────────────────────────────────┤
├ bottom bar ─────────────────────────────────────────────────────────────┤
│ [Alt+F3 View] [Alt+F4 Edit] [F5 Copy] [F6 Move] [F7 Mkdir] [F8 Del]      │
│ [Tab Pane] [F10 Quit] [F1 Help]                       zero-libc | zero-heap│
└─────────────────────────────────────────────────────────────────────────┘
```

* **Top bar** — mode buttons (`Proc`, `Tools`), `Palette`, `View`, and the window
  buttons (minimise, maximise, close).
* **Panel** — in order from the top: tab strip, current path (with a `[cd]` button that
  prefills the command line with `cd `), sortable column headers (`NAME`, `SIZE`,
  `KIND`), the file list, and a footer with `N dirs  M files  TOTAL` plus status badges.
* **Command line** — always visible (MC style). Typing goes here; `Enter` runs the
  command; `cd <path>` changes the active panel.
* **Console drawer** — command output, operation notices and error messages. `Ctrl+X`
  toggles it (`Ctrl+O` opens an external terminal in the active directory). The drawer has two sources switched with `Ctrl+L`:
  `OUTPUT` (raw result of the last operation) and `LOG` (structured ring of the last
  64 events, one per line, tagged `[D]`/`[I]`/`[W]`/`[E]`). Both views are
  tail-anchored, the mouse wheel scrolls them, and `Ctrl+K` clears both.
* **Bottom bar** — clickable pills for the function keys; `F1 Help` opens the cheat
  sheet. The right end shows the `zero-libc | zero-heap` badge.

### Footer badges

| Badge | Meaning |
| --- | --- |
| `12 dirs  48 files  1.2 MB` | Counts and total size of the visible entries |
| `[.]` | Hidden (dot) files are currently shown |
| `filter: <text>` | A quick filter is active (max 10 characters shown) |
| `3 marked  812 B` | Selection count and the summed size of the selected files |

---

## 5. Panes and tabs

Each panel is an independent "pane" with its own directory, tabs, sort mode, filter,
cursor and selection.

| Action | Keys | Notes |
| --- | --- | --- |
| Switch active panel | `Tab` | Also `Ctrl+U` swaps the two panels' contents |
| New tab | `Ctrl+T` | Opens a tab on the current directory (max **8** tabs per pane) |
| Close tab | `Ctrl+W` | Closes the active tab; the last tab cannot be closed |
| Next / previous tab | `Ctrl+Tab` / `Ctrl+Shift+Tab` | Cycles inside the active pane |
| Go to tab *n* | click the tab | Every tab is a hit target; the `+` button creates one, `x` closes the active one |
| Active tab indicator | — | Accent underline plus highlighted background |

The tab strip is drawn per panel; a tab's label is the last path component of the
directory it points at. Each tab remembers the directory it was created with, and the
cursor position is restored when you switch back.

---

## 6. Navigation

| Action | Keys |
| --- | --- |
| Move cursor | `Up` / `Down` |
| Page | `PgUp` / `PgDn` |
| First / last entry | `Home` / `End` |
| Enter directory / open file / run command | `Enter` |
| Parent directory | `Backspace` |
| Go to path (was `F2` before the MC-standard remap) | `Ctrl+G` |
| History back / forward | `Alt+Left` / `Alt+Right` (32 entries per pane) |
| Re-read panel | `Ctrl+R` |
| Show / hide dot-files | `Ctrl+H` |
| Hotlist | `Ctrl+D` |
| Add current directory to the hotlist | `Ctrl+\` |
| Synchronise the opposite panel to this directory | `Ctrl+Left` / `Ctrl+Right` |

Entering a **`.zip`**, **`.tar`**, **`.tar.gz`** or **`.tgz`** file browses it as if it
were a directory (see [Archives](#10-archives)). Entering `..` goes up; the `..` entry is
never selectable and never counted as a file.

---

## 7. Sorting, filtering, hidden files

Sorting is per panel and toggles direction when you re-apply the same key:

| Sort by | Key | Click |
| --- | --- | --- |
| Name | `Ctrl+F3` | `NAME` header |
| Extension / kind | `Ctrl+F4` | `KIND` header |
| Size | `Ctrl+F5` | `SIZE` header |
| Modification date | `Ctrl+F6` | — |
| Reset to default | `Ctrl+F7` | — |

The active column shows `^` (ascending) or `v` (descending) next to its title; the whole
header strip is clickable (`NAME/SIZE/KIND` each sort by that column).

**Quick filter** — `Ctrl+S` opens a prompt; every keystroke is applied live, narrowing the
list to names matching the typed text. The footer shows `filter: <text>`. Pressing
`Ctrl+S` again with a filter active clears it; `Esc` closes the prompt.

**Hidden files** — dot-files are hidden by default. `Ctrl+H` toggles visibility for the
active panel and the footer shows a `[.]` badge while they are visible.

---

## 8. Selection and masks

| Action | Keys |
| --- | --- |
| Toggle selection of the cursor entry | `Space` or `Insert` |
| Select by mask (e.g. `*.txt *.md`) | `Num +` |
| Unselect by mask | `Num -` |
| Invert selection | `Num *` |
| Select all visible entries | palette / `A_SELALL` action (73) |
| Clear selection | palette / `A_SELNONE` action (74) |

Masks accept several space-separated patterns and the usual `*` / `?` wildcards;
matching is case-insensitive. The footer shows how many entries are marked and the total
size of the selected files (`vfs.v_sel_sz`), and operations always prefer the selection
over the cursor entry.

---

## 9. File operations

All destructive or long-running work is *planned first, then executed step by step* by
the task engine (`src/task.core`), which is what makes the progress bar and the conflict
dialog possible without blocking the UI.

| Operation | Key | What happens |
| --- | --- | --- |
| Copy | `F5` | Plans the copy (recursive for directories, max depth 24) and starts it |
| Move | `F6` | Same, then removes the source; cross-filesystem moves are reported instead of silently failing |
| Create directory | `F7` | Prompt with a `new_dir` seed |
| Delete | `F8` | Confirmation dialog listing every affected entry; `Y`/`Enter` deletes, `N`/`Esc` cancels |
| Rename | `F2` or `Shift+F6` | Inline prompt seeded with the current name |
| Multi-Rename | `Ctrl+M` | See [section 13](#13-multi-rename-tool) |

### Progress bar

While a task is running, a bar appears above the command line with the operation label,
`step n/total`, the byte counter and a percentage gauge. The planner caps a single
operation at **512 planned items** (`TK_MAX`) and reports `-9` when the limit is hit
instead of failing halfway.

### Conflict dialog

If a destination file already exists the task pauses and a dialog appears:

```
+--------------------------------------------------------------+
| File exists: report.txt                                      |
| [O Overwrite] [S Skip] [A All] [Esc Cancel]                  |
+--------------------------------------------------------------+
```

`O` overwrites this file, `S` skips this file, `A` overwrites everything from now on, and
`Esc` cancels the whole operation (`task_resolve` codes 0/1/2/3). Because the task engine
is a state machine, the dialog can be answered at any time without losing progress.

### Notices

Every operation ends with a console notice: `Operation finished.`,
`Operation finished with errors.`, `Operation cancelled by user.`, or a specific message
(e.g. *"Directory moved across filesystems is not supported (copy + rename instead)."*).

---

## 10. Archives

StrataComander reads archives with its own parser (`src/arch.core`) — no external `unzip`
or `tar` is needed at run time.

| Format | Browse | Extract | Create |
| --- | --- | --- | --- |
| `.zip` (stored + deflate) | yes | yes | yes (stored, method 0) |
| `.tar` (ustar) | yes | yes | — |
| `.tar.gz` / `.tgz` | yes | yes | — |
| `.gz` | detected | — | — |

* **Browse** — press `Enter` on an archive and the panel *becomes* the archive: the member
  list replaces the file list, the tab and path row show the archive file, and the footer
  gains an `[archive]` badge. It behaves like a directory:
  * `Enter` on a member directory descends into it (the path grows, e.g.
    `/tmp/az/pack.zip/docs`), `Enter` on `..` or `Backspace` goes back up one level,
    and going up from the archive root returns to the real directory the panel came from.
  * Only one archive is open at a time — opening one in the other panel leaves the first.
  * `Ctrl+R` re-reads the member list, and the quick filter (`Ctrl+F`), masks
    (`Num +`), sorting and hidden-file toggle all work inside the archive.
* **Extract one member** — `Enter` on a member file extracts it to the opposite panel
  (which is then refreshed and the new file selected).
* **Extract everything** — `Alt+F9` extracts the cursor archive (or all members of the open
  archive) into the opposite panel, creating intermediate directories as needed.
* **Create** — `Alt+F5` packs the selection (or the cursor entry) into `<name>.zip` in the
  opposite panel. Entries are stored, never compressed — a deliberate zero-dependency
  trade-off.
* Extraction writes into another filesystem path only; it never overwrites silently
  (the write path is also bounds-checked against the archive buffer).

Limits: 512 members per archive, and single members are limited by the 4 MiB archive
buffers.

---

## 11. Find files

`Alt+F7` opens the finder.

* Type a **mask or substring** (`*.core`, `deep`, `*.txt`) — matching is case-insensitive
  and supports `*`/`?` wildcards.
* Prefix the pattern with **`c:`** to search *file contents* instead of names:
  `c:delta` finds every file containing the text `delta`. In content mode the name filter
  is bypassed unless you also set a mask; you can combine both with
  `find_set_mask("*.txt")` from the action layer.
* `Enter` runs the search from the active panel's directory, recursively.
* Results are listed in a modal; `Enter` jumps the panel to the file, `Esc` closes the
  list. The footer reports `n entries` and the number of scanned entries
  (`set_list_hint_count`).

Limits: **256** results (`FIND_MAX`), **60 000** scanned entries, recursion depth **16**.
Result paths are capped at 512 bytes.

---

## 12. Compare directories / diff files

`Shift+F2` on a directory compares it with the opposite panel:

```
Directory compare: 3 only left, 1 only right, 2 differ, 14 identical
```

The comparison lists entries that exist on one side only and pairs that differ by size,
kind or modification time (`cm_dirs`). When both panels point at the same file name, the
diff engine (`cm_files`) produces a unified-style listing of the differing lines, and at
least two lines of context for every difference.

---

## 13. Multi-Rename tool

`Ctrl+M` opens the batch renamer with a live preview of the first entries.

| Token | Expands to |
| --- | --- |
| `[N]` | Running counter (1, 2, 3 …) |
| `[C]` | Base name without extension |
| `[F]` | Full original name |
| `[E]` | Extension (without the dot) |
| `[Y]` `[M]` `[D]` | 4-digit year, 2-digit month, 2-digit day from the mtime |
| `[T]` | `HHMM` from the mtime |
| `[L]` / `[U]` | Lower-cased / upper-cased original name |

Example: pattern `[Y]-[M]-[D]_[C].[E]` turns `notes.txt` (mtime 2026-12-20) into
`2026-12-20_notes.txt`. Applying renames one entry at a time means a single failure does
not abort the batch; the result reports how many succeeded (`mren_ok`) and the first
error (`mren_err`). Up to **256** entries per batch.

---

## 14. Quick View, image preview, editor

* **Quick View / image preview** — `F3`, `Alt+F3`, `Ctrl+Q` or the `View` button opens the
  preview in the opposite panel. Text/code/hex previews grab the keyboard so
  `Up/Down/PgUp/PgDn/Home/End/Left/Right` and the wheel scroll the file; `Tab` returns to
  the panel; `Esc` closes.
* **Image preview** — natively decodes JPEG (baseline/sequential, grey & YCbCr 4:4:4 /
  4:2:2 / 4:2:0 / 4:4:0 / 4:1:1, DRI/RST), PNG (1–16 bit, palette, `tRNS`, Adam7), GIF
  (87a/89a, LZW, transparency, interlace, frame count), BMP, PPM/PGM and TGA, scaled with
  the aspect ratio preserved and a checkerboard for transparency. Progressive JPEG
  reports its dimensions; SVG shows the source.
* **Editor** — `F4` fullscreen, `Alt+F4` in the opposite panel; `Esc` closes,
  `Ctrl+S` saves, `Alt+F3` jumps back to Quick View.

---

## 15. Command line and clipboard

The command line under the panels runs any shell command through `/bin/sh -c` with the
active panel's directory as the working directory (`ops_run_shell`).

| Action | Keys |
| --- | --- |
| Insert cursor name at the caret | `Alt+Enter` |
| Insert full quoted path | `Ctrl+Enter` |
| Copy the selected path(s) to the clipboard | `Ctrl+Shift+C` |
| Paste the clipboard into the command line / editor | `Ctrl+Shift+V` |

The clipboard is shared with the rest of the desktop. `Ctrl+Shift+C` puts the shell-quoted
paths into StrataComander's buffer *and* publishes it as `text/plain;charset=utf-8` through
`wl_data_device_manager` (the server side of `wl_data_source.send` is served from the
Wayland event loop, so other applications really do receive the text). `Ctrl+Shift+V`
prefers a foreign selection when one is on offer: `text/plain` payloads are pasted as typed,
`text/uri-list` payloads (copied files in a file manager) are converted back to plain paths
with `%XX` escapes decoded, `file://` stripped, entries joined by a space and CR stripped.
Without a compositor that exposes the data-device manager the buffer stays in-app only, and
the status line says which of the two happened.
| Command history | `Up` / `Down` while the command line has focus |
| Clear the command line | `Esc` |
| Open external terminal in active dir | `Ctrl+O` |
| Toggle the console drawer | `Ctrl+X` |
| Switch drawer source OUTPUT ↔ LOG | `Ctrl+L` |
| Clear OUTPUT drawer + log ring | `Ctrl+K` |
| Scroll the drawer | mouse wheel (header shows `up N`) |

Special commands understood by the built-in shell helper: `cd <path>` (changes the active
panel), `clear` (clears the console), `exit` (quits).

---

## 16. User menu and external tools

* **User menu — `F9`** (also `Alt+F2`): a configurable command menu. Entries expand
  `%f` (cursor name), `%p` (full path) and `%d` (current directory). The
  `[usermenu_ext]` section restricts an entry to a set of extensions, so "Edit with
  nano" only shows up for text files.
* **External tools — `Alt+T`** (`Ctrl+T` is now *new tab*): opens the tools pane built
  from the `[tools]` section of `strcomander.toml` (editor, terminal, git log, disk
  usage, hex view, STRATA dev-status …). `Up`/`Down` selects, `Enter` launches detached,
  `Esc` returns.
* **Command palette — `Ctrl+P`**: fuzzy list of every action.

---

## 17. Keymap profiles

`strcomander.toml`:

```toml
[keys]
keymap = "hybrid"   # hybrid | mc | tc
```

| Profile | Behaviour |
| --- | --- |
| `hybrid` (default) | MC bindings plus the modern additions (`Ctrl+T` tabs, `Ctrl+F3..F6` sorting) |
| `mc` | Midnight Commander: `F2`-family and `Ctrl+\` hotlist behaviour kept strictly MC-like |
| `tc` | Total Commander: `Ctrl+F3..F6` sorting, `Ctrl+\\` hotlist, `Num +`/`Num -` masks |

The profile only *adds or removes* bindings; every action id stays reachable from the
palette, so nothing becomes unreachable in the stricter profiles.

---

## 18. Configuration file reference

`strcomander.toml` is read from the current working directory at start-up (and re-read
when the user menu opens). Unknown sections are ignored.

```toml
[strata]
bin = "/home/user/Strata/build/strata"   # STRATA toolchain path

[tools]                                   # Alt+T entries, max 8
editor    = "nano"
terminal  = "foot"
git_log   = "git log --oneline -20"
disk_usage = "du -sh *"
hex_view  = "od -tx1 -tc"
dev_status = "/home/user/Strata/build/strata dev status"

[hotlist]                                 # Ctrl+D, max 32
home   = "/home/user"
tmp    = "/tmp"
strata = "/home/user/Strata"

[usermenu]                                # F9, max 16
"Edit file with nano"  = "nano %p"
"Disk usage here"      = "du -sh * | sort -h"
"grep cursor name here" = "grep -rn %f . | head -40"

[usermenu_ext]                            # contextual filter per user-menu entry
"Edit file with nano" = ".txt .md .core .toml"

[keys]
keymap = "hybrid"
```

Keys may be quoted (needed for names containing spaces); values are always quoted. A
missing file is fine — built-in defaults are used, and the hotlist seeds one entry for
`$HOME`.

---

## 19. Self-tests

Every capability has a headless test; all of them run without a display.

```bash
# note: --self-test-ops and --self-test-r44 copy into the --right directory and
# therefore need it to be empty (they abort with FAIL if the target exists)
./build/strata-comander --self-test-r45        # 28 engine checks
./build/strata-comander --self-test-ui         # 81 end-to-end action checks
./build/strata-comander --self-test-mouse --left tests --right tests
./build/strata-comander --self-test-ops --left /tmp/l --right /tmp/r --select demo.txt
./build/strata-comander --self-test-r44 --left /tmp/src --right /tmp/dst --select long.txt
./build/strata-comander --self-test-img
```

Expected output:

```
self-test-r45: PASS (tabs + sort + filter + masks + rename + mren + compare + diff + find
                    + copy/delete tasks + zip/tar + hotlist + keymap + modals + du)
self-test-ui:  PASS (tabs + sort + hidden + swap + sync + filter + rename + mkdir
                    + delete + copy + insert + archive-vfs + find + compare + mask
                    + nested + clipboard + right-pane + context-menu + editor-completion
                    + apps-dock + menu-extras + undo-redo + dock-expand + log-ring
                    + console-scroll + output-tail)
```

The one-shot runner `tests/run-self-tests.sh` creates the fixtures
(a 150-line `long.txt` and a `copy_src/` tree for `--self-test-r44`, scratch
directories for the others) and runs all five suites.

`--self-test-ui` performs **81** checks (the summary line lists the areas) — including
entering a zip with `Enter`, extracting a member with `Enter`, walking up with `Backspace`,
descending into a member folder, decoding both `text/uri-list` and CRLF clipboard
payloads, recursive directory deletion, `Ctrl+F1`/`Ctrl+F2` drives+favorites, the right-click
*File actions* menu (8 entries, rename prompt, QuickView return, no menu outside a row),
the editor (Tab completion over identifiers from the file, accepting a suggestion,
auto-indent, pixel→line/column mapping for clicks) and the log/console layer (level filter,
ring wrap with a drop counter, view filter, tail anchor and scroll clamping for both
drawer sources, plus `--log-dump` on real mkdir/copy/delete runs).
`--self-test-r45` (src/stest.core) works on module APIs and fake filesystems under
`/tmp/sc_r45`; `--self-test-ui` (src/uitest.core) starts with a clean `/tmp/sc_ui`, then
drives the real action layer — opening tabs, clicking sort, renaming through the modal,
confirming a delete, copying through the task engine — and asserts the resulting files on
disk.

---

## 20. Architecture and module map

```
src/main.core      1116  CLI, Wayland loop, key/click routing, self-test hooks
src/ui_shell.core  2827  layout, panels, tab strip, headers, overlays, hit-testing, console
src/act.core       1997  action layer: every shortcut/click -> one code path
src/ops.core       1894  shell runner, config parsing, tools, palette items, OUTPUT buffer
src/vfs.core       1488  directory listing, sorting, selection, metadata
src/remote.core     794  remote VFS: native FTP (PASV) + SSH/SCP
src/task.core        608  planned file operations, conflict resolution, progress
src/drives.core     321  drive / mount-point scanner (Alt+F1 / Alt+F2)
src/arch.core        546  zip/tar/gzip reader, zip writer, extraction
src/mren.core        356  multi-rename engine and preview
src/stest.core       356  engine self-test (28 checks)
src/find.core        295  recursive find (name + content)
src/nav.core         260  tabs and directory history
src/uitest.core      800  end-to-end action self-test (81 checks)
src/mdl.core         272  modal engine (prompt / list / confirm)
src/log.core         224  structured log: levels, 64-slot ring, console view (leaf module)
src/keys.core        233  keymap profiles and per-action key predicates
src/editor.core      637  text editor
src/apps.core        467  app dock, icons, command expansion (%f/%p/%d)
src/img_view.core    372  native image preview (PNG/JPEG/GIF/BMP/PPM/TGA)
src/cmpr.core        207  directory compare and file diff
src/clip.core        169  clipboard buffer + Wayland publish/paste
src/fb.core          158  XRGB8888 drawing primitives
src/icons.core       146  packed bitmap icons
src/theme.core         41  palette
src/font8x16.core      11  font wrapper
```

Data flow for a keystroke:

```
Wayland key event
   → main.core            (mode switch, editor/goto/palette exceptions)
   → act.act_modal_active()? ── yes → act.act_modal_key()  → mdl / task / vfs
                             └ no   → act.act_key()        → vfs / nav / task / mdl
   → handled? ── no → legacy bindings in main.core (pane ops, quick view, editor)
   → dirty flag → ui_shell.render_frame() (panels, badges, overlays, tabs_sync)
   → act.act_task_pump() advances one task step per frame, conflict dialog as needed
```

Panel clicks follow the mirror-image route: `ui_shell.ui_handle_click` emits
`ui_request(action, arg)`, which `main.core` drains once per frame through
`act.act_run(action, arg)`.

---

## 21. Limits, known limitations, troubleshooting

**Fixed limits** (chosen so nothing ever allocates):

| Limit | Value |
| --- | --- |
| Tabs per pane | 8 |
| History entries per pane | 32 |
| Entries per directory listing | 1024 |
| Planned items per operation | 512 |
| Find results / scanned entries / depth | 256 / 60 000 / 16 |
| Archive members / buffer | 512 / 4 MiB |
| Modal list items | 256 |
| Multi-rename batch | 256 |
| Hotlist / user menu entries | 32 / 16 |
| External tools | 8 |
| Prompt input | 1024 bytes (search, rename, mkdir, pack) |

**Known limitations**

* Zip creation is *stored* only (no deflate writer); reading deflate archives works.
* `.tar`/`.tar.gz` are read and extracted but not created.
* Cross-filesystem *move* is refused with a clear message — copy + delete instead.
* Symlinks are listed and matched by their own `lstat` type; they are never followed
  during recursive copy.
* Progressive JPEG (SOF2) shows dimensions but no pixels.
* One archive is open at a time; a member list is capped at 512 entries and members larger
  than the 4 MiB buffer cannot be extracted.
* The desktop clipboard needs a compositor exposing `wl_data_device_manager`; without one
  `Ctrl+Shift+C`/`Ctrl+Shift+V` stay in-app. Pasting waits up to 300 ms for the owner to
  answer, then falls back to the in-app buffer.
* The window manager may intercept `Alt+F4`; rebind it in the WM if you want the
  in-app editor shortcut.

**Troubleshooting**

| Symptom | Cause / fix |
| --- | --- |
| Nothing happens on a shortcut | Another overlay owns the keyboard (press `Esc`), or the keymap profile removed that binding — use `Ctrl+P` (palette) |
| Panel looks empty | A quick filter is still active — the footer shows `filter: …`; press `Ctrl+S` to clear |
| `Operation finished with errors` | Check the console drawer (`Ctrl+X`); the task engine reports the first failing step |
| Archive extraction refuses | Member larger than the 4 MiB buffer, or a path escaping the destination |
| `cd` does not change the panel | The command line must start with `cd ` and the path must exist |

## 22. Log (`src/log.core`)

Every user-visible event also lands in a structured ring, so a transient notice can
be re-read after the OUTPUT drawer has been overwritten by the next operation.

| Property | Value |
| --- | --- |
| Levels | `0=debug 1=info 2=warn 3=error`, `4=off` (`--log-level N`) |
| Ring | 64 slots × 160 B = 10,240 B static (`level` + relative `ms` + length + ≤136 B text) |
| One record | one console line — the message is cut at its first newline |
| Counters | `D/I/W/E` per level in the drawer header, plus `drop N` once the ring wraps |
| View filter | `log_set_view(0..3)` hides quieter records without deleting them |
| Producers | `ops` (every operation result: `rc != 0` → error, else info), `act._act_notice`, the five Wayland startup failures, one startup line |
| Sink | the drawer (`Ctrl+L`) and `--log-dump` (stdout, headless); nothing else in the app writes to stdout except the Wayland error lines and the self-test reporters |
| Dump format | `[D]/[I]/[W]/[E] <text>` plus a trailer `records: N` / `dropped: N` |

`--dump-ppm` fixtures for visual review: `--console-log`, `--log-fill N`,
`--out-fill N`, `--con-scroll N`.

---

## Appendix A — complete keybinding table

### Panels and tabs

| Key | Action |
| --- | --- |
| `Tab` | Switch active panel |
| `Ctrl+U` | Swap panels |
| `Ctrl+T` / `Ctrl+W` | New tab / close tab |
| `Ctrl+Tab` / `Ctrl+Shift+Tab` | Next / previous tab |
| `Ctrl+Left` / `Ctrl+Right` | Synchronise opposite panel |
| `Alt+Left` / `Alt+Right` | History back / forward |
| `Ctrl+R` | Re-read panel |
| `Ctrl+H` | Toggle dot-files |
| `Ctrl+G` | Go to path |
| `Ctrl+\` | Add current directory to hotlist |
| `Ctrl+D` | Hotlist |
| `Enter` / `Backspace` | Enter / parent directory |
| `Up` `Down` `PgUp` `PgDn` `Home` `End` | Move cursor |

### View and files

| Key | Action |
| --- | --- |
| `F1` | Help cheat sheet |
| `F2` / `Shift+F6` | Rename |
| `F3` / `Alt+F3` / `Ctrl+Q` | Quick view / image preview |
| `F4` / `Alt+F4` | Editor fullscreen / opposite pane |
| `F5` / `F6` | Copy / move (planned, with progress) |
| `F7` / `F8` | Create directory / delete |
| `F9` / `Alt+F2` | User menu |
| `F10` | Quit |
| `Ctrl+M` | Multi-Rename |
| `Shift+F2` | Compare directories / diff files |
| `Alt+F5` / `Alt+F9` | Create zip / extract archive |

### Selection, sorting, search

| Key | Action |
| --- | --- |
| `Space` / `Insert` | Toggle selection |
| `Num +` / `Num -` / `Num *` | Select mask / unselect mask / invert |
| `Ctrl+F3` … `Ctrl+F6` | Sort by name / kind / size / date |
| `Ctrl+F7` | Reset sorting |
| click header | Sort by that column |
| `Ctrl+S` | Quick filter (live; `Esc` closes) |
| `Alt+F7` | Find files (`c:` prefix = content search) |

### Command line, clipboard, misc

| Key | Action |
| --- | --- |
| `Alt+Enter` | Insert cursor name |
| `Ctrl+Enter` | Insert full path |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copy path(s) / paste |
| `Ctrl+O` | Open external terminal in active directory |
| `Ctrl+X` | Toggle console drawer |
| `Ctrl+L` | Drawer source: OUTPUT ↔ LOG |
| `Ctrl+K` | Clear drawer + log |
| `Ctrl+P` | Command palette |
| `Alt+T` | External tools |
| `Ctrl+I` | Inspector |
| `Ctrl+Shift+P` | Palette toggle (legacy binding) |
| `Esc` | Close overlay / cancel |

---

## Appendix B — action ids

`act.act_run(id, arg)` is the single entry point used by clicks, the palette and the
keyboard. The ids are stable because `ui_shell` embeds them in hit-test data.

| Id | Action | Id | Action |
| ---: | --- | ---: | --- |
| 1 | new tab | 40 | toggle dot-files |
| 2 | close tab | 41 | swap panels |
| 3 / 4 | next / previous tab | 42 | sync opposite panel |
| 5 | go to tab (*arg*) | 43 / 44 | history back / forward |
| 10 | rename | 45 | refresh |
| 11 | delete | 50 / 51 | hotlist / add to hotlist |
| 12 / 13 | copy / move | 52 | user menu |
| 14 | mkdir | 53 | external tools |
| 15 / 16 | quick view / edit | 54 | console drawer |
| 20 | find | 55 | palette |
| 22 | quick filter | 60 / 61 | clipboard copy / paste |
| 23 | compare | 62 / 63 | insert name / full path |
| 24 | multi-rename | 70 / 71 | select mask / unselect mask |
| 30–33 | sort name / size / kind / date | 72 | invert selection |
| 34 | reset sort | 73 / 74 | select all / none |
| 80 / 81 | pack / unpack | 90 | quit |
| 91 | go to path | 92 | browse archive |

`ui_request(id, arg)` uses its own numbering for click hits (`110+i` tab *i*,
`118` new tab, `119` close tab, `120/121/122` sort by name/size/kind, `130..149` modal
rows, `150` OK, `151` cancel, `152..155` conflict answers, `160/161` help).

---

## Appendix C — task error codes

| Code | Meaning |
| ---: | --- |
| `0` | success |
| `-2`, `-3`, `-4`, `-5` | open / read / write / close failure |
| `-8` | no target (nothing selected and the cursor is `..`) |
| `-9` | plan full (more than 512 items) |
| `-10` | recursion deeper than 24 levels |
| `-11` | cross-filesystem move |
| `-12` | cancelled by the user |

---

*StrataComander — built with STRATA, tested headlessly, no runtime dependencies beyond
the kernel.*
