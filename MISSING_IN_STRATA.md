# Braki i poprawki znalezione w STRATA podczas budowy StrataComander

> **Status: dokument historyczny (archiwalny).** Poniższe notatki pochodzą z wczesnego dogfoodingu wobec `Strata@7f18115` (gdy kompilator mieszkał w `compiler/stratac.core`, przed podziałem do `compiler/src/*.core` w R42 oraz przed usunięciem Python Stage 0 do tagu `legacy-python-stage0`).

Lista aktualizowana na bieżąco podczas prawdziwego dogfoodingu natywnego GUI w czystej STRATA (wobec `Strata@7f18115`).

## P0 — krytyczne bugi kompilatora / blokujące projekty spoza repo `Strata`

0. **`[NAPRAWIONE w patchu P0]` `compiler/stratac.core` — `import std.*` szuka wyłącznie w `cwd` i MILCZĄCO pomija brakujące moduły**
   - Naprawione: `exe_dir` z `os.argv(0)` używane jako fallback (`use_dir == 2`, poziomy `0..2`), a brak modułu zgłasza `stratac: cannot find imported module '...'` i `rc=1`.
   - Nadal do dopisania później: fallback przez `readlink("/proc/self/exe")`, gdy `stratac` jest wołany z `PATH` bez `/`.

1. **`[CZĘŚCIOWO NAPRAWIONE w patchu P0]` `compiler/stratac.core` + `src/strata/frontend/parser.py` — brak `mod.table.col[i]` i `mod.var` oraz SIGSEGV na tym wzorcu**
   - Naprawione w P0: `find_svar_idx` `< 0` nie czyta już `svars.sid[-1]` (OOB/SIGSEGV), tylko zwraca czysty błąd (`unsupported member access` / `unsupported member store`, `rc=1`).
   - Nadal brakuje w języku: faktycznego wsparcia dla składni `mod.table.col[i]` i `mod.g_var` w Stage 0 + Stage 2 (żeby nie pisać getterów/setterów).
   - Dodatkowo: `build/strata build ... -o build/foo` teraz poprawnie zwraca `stratac: failed to open output file` (`rc=3`), gdy katalog wyjściowy nie istnieje.

2. **`[NAPRAWIONE w patchu P0]` `compiler/stratac.core` — za małe stałe limity tablic kompilatora**
   - Limity podniesione: `fns[1024]`, `bufs[256]`, `tbls[256]`, `tcols[1024]`, `vars[1024]`, `gvars[1024]`, `mods[256]`, `tok[131072]`, `relocs[16384]`, `call_relocs[16384]`, `consts[512]`, `structs[256]`, `sfields[1024]`, `svars[1024]`, `defers[512]`, `mocks[256]`, `slicevars[512]`, `enums[512]`, `src[524288]`, `code[1048576]`, `rodata[131072]`, `rwdata[16384]`, `elf[2097152]`, `modbuf[262144]` (sprawdzone testem z 320 funkcjami).
   - Nadal do rozważenia: deduplikacja pośrednich `import` (żeby `std.atomic`, `std.sys`, `std.arena` nie powielały wpisów).

3. **Stage 2: przekazywanie wyniku funkcji `-> []u8` lub `os.argv(i)` bezpośrednio jako argumentu do innej funkcji**
   - `fb.fb_draw_str(x, y, _kind_tag(knd), col, sc)` rysował puste napisy (widoczne w `s1..s4.png` v1); `_parse_int_arg(os.argv(ai))` powodował SIGSEGV.
   - Bezpieczne obejście: przypisać do lokalnej zmiennej lub rysować bezpośrednio (`_draw_kind_tag`).

4. **Stage 2: `sys.slice_ptr(param)` na parametrach `[]u8` / `os.argv(...)` / literałach**
   - Działa niezawodnie wyłącznie dla lokalnego slice'a z `buf` (`sl = mybuf[0..N]`). Przekazanie parametru `[]u8` lub `os.argv` daje niepoprawny wskaźnik lub SIGSEGV.

5. **Stage 0 vs Stage 2 parity: ponowne przypisanie literału `lbl = "..."`**
   - W `src/strata/passes/core3_to_core2.py:455` rzuca `ValueError: Unsupported Core 3 expression node: StrLit` (Stage 2 obsługuje poprawnie).

## P1 — brakujące funkcje w `std/wayland.core` i `std/ui.core`

6. **`std/wayland.core` — brak zdarzeń potrzebnych do nowoczesnego desktop GUI**
   - `xdg_toplevel(10).configure(width, height, states)` (opcode 0) — brak dynamicznego resize'u okna i fullscreen/maximize.
   - `wl_pointer(13).axis(time, axis, value)` (opcode 4) — brak kółka myszy.
   - `wl_pointer(13).button` — obsługuje tylko lewy przycisk; brak prawego/środkowego/double-click.
   - `wl_keyboard(14).key` + `modifiers` (opcode 4) — brak Ctrl/Alt/Super i dedykowanych stałych dla `F1..F12`, `Home/End/PgUp/PgDn`.
   - `wl_shm_pool.destroy` + `wl_buffer.destroy` — potrzebne do przebudowy bufora przy resize bez wycieku shm.
   - `wl_data_device_manager` — brak schowka systemowego (Ctrl+C/V).

7. **`std/ui.core` — limity `800x600` i brak rozszerzalnego canvasu/fontu**
   - `buf _ui_xrgb[1920000]` ogranicza okno do `800x600` (brak 1080p/1440p/4K i HiDPI 2x).
   - `table _ui_w[64]` i `table _ui_list_items[64]` — maksymalnie 64 widgety/wiersze.
   - `_glyph_bits` zamienia `a-z` na `A-Z` — nie nadaje się do nazw plików Linux ani edytora kodu/JSON.
   - Brak prymitywu `canvas` / bezpośredniego bufora `XRGB8888`, czcionki `8x16` oraz `save_ppm(path)` do testów headless.

## P2 — brakujące syscalle, procesy, wygoda języka

8. **`std/sys.core` / `std/fs.core` — brakujące operacje systemowe**
   - `readlink` (89), `chmod` (90), `statfs` (137 — wolne miejsce na dysku), `copy_file_range` (326), `poll` (7).
   - W `std/fs.core`: brak `stat_mtime(path_ptr)`, `copy_file(src, dst)` i `datetime` Unix -> `YYYY-MM-DD HH:MM`.

9. **`std/process.core` — brak `spawn_detached` i `run_capture`**
   - Uruchamianie zewnętrznych aplikacji z `strcomander.toml` wymaga `fork` + `setsid` + `execve` bez blokowania pętli GUI.
   - Akcje `strata check/test/build/run/xray` wymagają przechwycenia `stdout/stderr` przez `pipe` do wbudowanego panelu logów.

10. **`std/wayland.core` duplikuje syscalle z `std/sys.core`**
    - Import obu zużywa dodatkowe sloty w `fns[256]`.

11. **Brak stałych tablic bajtów/słów (`const FONT: [u8; 1520]`)**
    - Wymaga pakowania fontu `8x16` jako hex-stringu dekodowanego przy starcie do `buf _f8_bits[1520]`.

12. **Brak standardowego wzorca testów headless GUI w `strata test`**
    - Przydałby się wbudowany sposób na render `XRGB8888` -> PPM/PNG bez `WAYLAND_DISPLAY`.

13. **`[NAPRAWIONE]` P1 — Stage 2 (`stratac.core`) cicho zamyka funkcję po `}\nelse {` (nowa linia przed `else`)**
    - Naprawione w `parse_if()` przez `saved_if_i = g_tok_i; skip_newlines()` przed sprawdzeniem `"else"` (z przywróceniem `saved_if_i`, gdy brak `else`). Test: `tests/unit/test_stratac_else_and_table_commas.py`.

14. **`[NAPRAWIONE]` P1 — Stage 2 (`stratac.core`) błędny odczyt/zapis `table[256] { x, y, w, h, act, arg }` z wieloma kolumnami**
    - Przyczyna: `parse_table_decl()` po `g_tok_i = cidx + 3` nie zjadało przecinka `,` (`eat(15)`). Naprawione jedną linijką w `compiler/stratac.core`. Test: `tests/unit/test_stratac_else_and_table_commas.py`.
