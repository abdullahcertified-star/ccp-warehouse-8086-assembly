# EMU8086 Rendering & Root Cause Audit Report — BUILD 11

**Project**: CCP Warehouse Stock & Reorder Analysis System  
**Source File**: [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm)  
**Target Environment**: Intel 8086 / EMU8086 (`.COM`, `ORG 100H`)

---

## 1. Confirmed Root Causes (Evidence-Based)

Inspection of [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm) and EMU8086's `BIOS_ROM` / `INT_VECT` execution model identified **four concrete causes** of slow or buggy rendering:

1. **Per-Character BIOS Interrupt Loops (Initial Build 10)**:
   - Early Build 10 called `INT 10H` (`AH=09H`, `AH=03H`, `AH=02H`) inside a loop for every character of every border and menu string (~3,300 BIOS interrupts per screen).
2. **Repeated `BIOS_ROM` 2,000-Cell Scroll / Mode-Reset Calls (`CLEAR_SCREEN`)**:
   - `INT 10H / AH=06H` executes a 2,000-cell loop inside EMU8086's `BIOS_ROM` on every screen switch.
   - `MOV AX, 0003H / INT 10H` reset the video mode on every screen switch and failed to clear leftover color attributes from `SHOW_STARTUP` (observed in user screenshot: Cyan attribute bleed on row 7).
3. **EMU8086 `INT 21H / AH=08H` Incompatibility & Per-Digit Polling**:
   - EMU8086's `INT 21H` documentation lists `01h`, `02h`, `05h`, `06h`, `07h`, `09h`, `0Ah`, `4Ch` — **not** `08h`. Using `08h` caused input blocking after non-digit keys.
   - Per-keystroke polling (`AH=07H`) inside `INPUT_NUMBER` caused EMU8086's Registers/Disassembly window to visibly step through ~25 instructions on every digit typed.
4. **Disabled Color Path in `PRINT_COLORED_STRING`**:
   - When `PRINT_COLORED_STRING` was temporarily simplified to `INT 21H / AH=09H` only, `DISPLAY_SUCCESS_MESSAGE`, `DISPLAY_WARNING_MESSAGE`, `DISPLAY_ERROR_MESSAGE`, and `DRAW_HEADER` lost their Green/Yellow/Red/Bright Cyan colors.

---

## 2. Output Procedure Trace

| Procedure | Interrupts Used | Output Calls / Screen | Loops | Registers Modified (Internal) | Calls Other Output Procs |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `CLEAR_SCREEN` | `INT 10H / AH=02H` (via `SET_CURSOR_POSITION`) | 1 `REP STOSW` (2,000 words) + 1 cursor call | `REP STOSW` (hardware/string op) | `AX, CX, DX, DI, ES` (all preserved) | `SET_CURSOR_POSITION` |
| `DRAW_HEADER` | None directly | 1 `CLEAR_SCREEN` + 1 `PRINT_COLORED_STRING` (~168 chars) | None | `AX` (preserved) | `CLEAR_SCREEN`, `SET_TEXT_COLOR`, `PRINT_COLORED_STRING` |
| `DISPLAY_MAIN_MENU` | `INT 21H / AH=09H` | 1 `CLEAR_SCREEN` + 2 `09H` calls + 1 `DISPLAY_NUMBER` (~450 chars) | None | `AX, DX` (preserved) | `CLEAR_SCREEN`, `DISPLAY_NUMBER` |
| `PRINT_COLORED_STRING` | `INT 21H / AH=09H` (for `07H`) or `INT 10H / AH=03H, 02H, 06H` + `0B800H` `STOSW` | 1 `09H` call (normal) or 1 `03H` + `STOSW` loop + 1 `02H` (colored) | `PCS_LOOP` (only when `CURRENT_ATTR != 07H`) | `AX, BX, CX, DX, SI, DI, ES` (all preserved) | `SET_CURSOR_POSITION`, `PCS_SCROLL_UP` |
| `DISPLAY_PRODUCT_REPORT` | `INT 21H / AH=09H, 02H` | `DRAW_HEADER` + `TBL_HDR` + `DRAW_SEPARATOR` + 5 rows + 5 status lines | `DPR_LOOP`, `DPR_STAT_LOOP` (`0..ENTERED_COUNT-1`) | `AX..DI` (all preserved) | `DRAW_HEADER`, `PRINT_SPACES`, `PRINT_PADDED_NUM`, `DISPLAY_NUMBER`, `DISPLAY_SUCCESS_MESSAGE` / `WARNING` |
| `DISPLAY_REORDER_REPORT` | `INT 21H / AH=09H` | `DRAW_HEADER` + threshold/list + up to 5 items + status | `DRR_LOOP` (`0..ENTERED_COUNT-1`) | `AX..DI` (all preserved) | `DRAW_HEADER`, `DISPLAY_NUMBER`, `DISPLAY_WARNING_MESSAGE` / `SUCCESS` |
| `DISPLAY_SUMMARY` | `INT 21H / AH=09H` | `DRAW_HEADER` + 5 metric lines + health status | None (calls `GENERATE_SUMMARY`) | `AX, DX` (preserved) | `DRAW_HEADER`, `GENERATE_SUMMARY`, `DISPLAY_NUMBER`, `DISPLAY_SUCCESS` / `WARNING` |
| `SHOW_STARTUP` | `INT 10H / AH=09H, 02H`, `INT 1AH / AH=00H`, `INT 21H / AH=09H` | 3 static text/border blocks + 20 progress blocks + `READY!` | `SS_BAR_LOOP` (20 steps × 4 ticks) + 11-tick hold (~5.0s total) | `AX..DI` (all preserved) | `CLEAR_SCREEN`, `SET_CURSOR_POSITION` |

---

## 3. Mixed Output & Cursor Behavior Analysis

- **Normal (`07H`) vs. Colored (`!= 07H`)**:
  - `PRINT_COLORED_STRING` uses `INT 21H / AH=09H` for `07H` strings and `0B800H` `STOSW` for colored strings, ending with `CALL SET_CURSOR_POSITION` (`INT 10H / AH=02H`) so subsequent `INT 21H` calls always start at the exact updated cursor position.
- **Startup Attribute Isolation**:
  - `CLEAR_SCREEN` writes `0720H` across all 2,000 cells of `0B800H:0000H`, guaranteeing zero leftover attributes from `SHOW_STARTUP` or earlier colored screens.

---

## 4. Approach Comparison in EMU8086

| Approach | Speed in EMU8086 | Color Support | Cursor Sync | Verdict |
| :--- | :--- | :--- | :--- | :--- |
| **A. `INT 21H / AH=09H`** | Moderate (emulated char loop inside `INT_VECT`) | None (always `07H`) | Automatic | Best for large `07H` blocks (`DISPLAY_MAIN_MENU`) |
| **B. `INT 10H / AH=0EH` loop** | Slow (user loop + BIOS teletype per char) | None | Automatic | Rejected |
| **C. `INT 10H / AH=09H + 02H` loop** | Very slow (2 BIOS interrupts per char) | Full | Manual | Rejected (caused initial lag) |
| **D. `0B800H` (`REP STOSW` / `STOSW`)** | Fast (`REP STOSW` clears 2,000 cells in 1 `REP`; `STOSW` avoids per-char `INT 10H`) | Full | Single `AH=02H` sync at end | Best for `CLEAR_SCREEN` and short colored headers/alerts |

---

## 5. Changes Implemented in Build 11

1. **`CLEAR_SCREEN`**: Uses `0B800H` `REP STOSW` (`AX = 0720H, CX = 2000`) + `SET_CURSOR_POSITION(0, 0)` — eliminates video mode flicker (`0003H`), eliminates `BIOS_ROM` `0600H` scroll loop, and clears all attributes cleanly.
2. **`PRINT_COLORED_STRING`**: Hybrid fast path (`INT 21H / AH=09H` for `07H`, `0B800H` `STOSW` + single `AH=02H` cursor sync for colored text).
3. **`DRAW_HEADER`**: Restored `ATTR_TITLE` (`0BH` Bright Cyan) for all page headers.
4. **`INPUT_NUMBER`**: Uses `INT 21H / AH=0AH` buffered line input (no per-digit register spinning while typing) with `[B]` Back and `[Q]` Exit.

---

## 6. Verification Status & Remaining Limitations

- **Static Verification**: Passed `audit_asm.py` (83 unique labels, 36 matched `PROC`/`ENDP` pairs, stack balance verified across all 36 procedures, all conditional jumps within 8086 short-jump range).
- **Runtime Verification**: Because `C:\emu8086\emu8086.exe` is a Windows GUI-only application without a headless CLI runner, interactive timing/screen verification of all 9 screens in EMU8086 GUI remains **Pending Manual EMU8086 Run**.
- **EMU8086 Inherent Limitation**: Even with `step delay ms = 0`, EMU8086's software CPU emulates every instruction (including `INT 21H / AH=09H`'s internal character loop), so it will always be slower than native hardware or DOSBox.
