# Final Audit Report — BUILD 9 (QA & Verification)

**Project**: CCP Warehouse Stock & Reorder Analysis System  
**Target File**: [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm) (1078 lines, 18 procedures)  
**Environment**: Intel 8086 / EMU8086 (`.COM` format, `ORG 100H`)

---

## 1. Static Verification Checklist (Completed)

| # | Audit Item | Result | Findings / Notes |
| :-: | :--- | :--- | :--- |
| 1 | Complete source inspection | **PASS** | Inspected all 1,078 lines of [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm). |
| 2 | All 18 procedures & calling conventions | **PASS** | All 18 `PROC`/`ENDP` pairs match (`MAIN`, `DISPLAY_MENU`, `PRINT_NEWLINE`, `EXIT_PROGRAM`, `INPUT_NUMBER`, `DISPLAY_NUMBER`, `INPUT_STOCK`, `VALIDATE_OPENING`, `VALIDATE_RECEIVED`, `VALIDATE_DISPATCH`, `CALCULATE_STOCK`, `CHECK_REORDER`, `GENERATE_SUMMARY`, `PRINT_SPACES`, `PRINT_PADDED_NUM`, `DISPLAY_PRODUCT_REPORT`, `DISPLAY_REORDER_REPORT`, `DISPLAY_SUMMARY`). |
| 3 | Register preservation & stack balance | **PASS** | Every procedure pushes callee-saved registers on entry and pops in reverse LIFO order before `RET`. No unbalanced stack paths exist. |
| 4 | Array indexing & word offsets | **PASS** | `OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING` are declared as `DW 5 DUP(0)`. All accesses compute `SI = DI * 2` via `SHL SI, 1`. |
| 5 | Decimal input, backspace & overflow | **PASS** | `INPUT_NUMBER` accepts `'0'..'9'`, handles `08H` (Backspace) and `0DH` (Enter), rejects empty/non-digit/negative input, and guards against 16-bit overflow before `MUL`/`ADD`. |
| 6 | Decimal output up to 750 | **PASS** | `DISPLAY_NUMBER` clears `DX` (`XOR DX, DX`) before `DIV BX` (`BX = 10`) and handles `0` through `65535` cleanly. |
| 7 | Validation boundaries | **PASS** | `VALIDATE_OPENING` (`<= 100`), `VALIDATE_RECEIVED` (`<= 50`), `VALIDATE_DISPATCH` (`<= 150`). |
| 8 | Dispatch validation before subtraction | **PASS** | `INPUT_STOCK` computes `BX = OPENING[SI] + RECEIVED[SI]` and `VALIDATE_DISPATCH` enforces `AX <= BX` before `CALCULATE_STOCK` runs `SUB`. |
| 9 | Reorder condition strictly below 10 | **PASS** | `CHECK_REORDER`, `GENERATE_SUMMARY`, `DISPLAY_PRODUCT_REPORT`, and `DISPLAY_REORDER_REPORT` all use `CMP AX, 10` + `JAE` / `JB` (`10` does not trigger reorder). |
| 10 | Minimum-stock tie handling | **PASS** | `GENERATE_SUMMARY` initializes `MIN_STOCK = CLOSING[0]`, `MIN_PROD_NUM = 1`, and uses `CMP AX, MIN_STOCK` + `JAE GEN_SUM_NOT_MIN` so equal values do not overwrite the earliest product number. |
| 11 | Integer average calculation | **PASS** | `GENERATE_SUMMARY` divides `TOTAL_STOCK` by `5` (`XOR DX, DX`, `MOV BX, 5`, `DIV BX`), storing the quotient in `AVG_STOCK` and discarding remainder `DX`. |
| 12 | Menu navigation & repeated reports | **PASS** | `MAIN_LOOP` returns cleanly after each report; `GENERATE_SUMMARY` resets `TOTAL_STOCK` and `REORDER_COUNT` to `0` on every call, making repeated calls idempotent. |
| 13 | Register clobbering between procedures | **PASS** | `AX` preservation in `DISPLAY_PRODUCT_REPORT` across `PRINT_PADDED_NUM` was verified; `DI`/`SI` are preserved across all helper calls. |
| 14 | Unreachable code, jumps & memory | **PASS** | Removed unused `MSG_STUB` data string from Build 1. Trampolines (`IN_NUM_CHK_BS`, `IN_STOCK_DONE`, `DPR_DONE`, `DRR_AFTER_LOOP`) ensure all conditional jumps are within 8086 `[-128, +127]` byte range. |

---

## 2. Bugs Found & Fixed During Audit

1. **Unused Data Removal**: Removed leftover `MSG_STUB` string from Build 1 in `warehouse.asm` (no longer referenced after Build 7).
2. **Jump Range Hardening (completed prior to Build 9 sign-off)**: Verified trampolines for `IN_NUM_ENTER` and `DRR_LOOP` so no conditional jump exceeds the 8086 short-jump range.

---

## 3. Runtime Verification Status

- **Tooling Checked**: `C:\emu8086\emu8086.exe` is installed on the host, but it is a **Windows GUI-only** application with no headless command-line assembler or automated console runner.
- **Result**: Interactive EMU8086 runtime execution was **not** performed in this headless environment; therefore, runtime test cases in [TEST_CASES.md](file:///e:/assembly%20ccp/TEST_CASES.md) are honestly marked **Pending Manual EMU8086 Run** rather than fabricating runtime output.

---

## 4. Remaining Limitations

1. **Manual EMU8086 GUI Run Required**: Final interactive assembly and execution of `TEST 1`–`TEST 9` must be performed inside the EMU8086 GUI following the steps in [TEST_CASES.md](file:///e:/assembly%20ccp/TEST_CASES.md).
2. **Backspace on Empty Input (`CL == 0`)**: Because `INPUT_NUMBER` uses `INT 21H / AH = 01H` (echo enabled), pressing Backspace when `0` digits have been entered moves the console cursor one column left into the prompt's trailing space (purely cosmetic; does not affect the parsed value).
3. **Fixed Product Count**: Designed specifically for `PRODUCT_COUNT EQU 5` as required by the specification.
