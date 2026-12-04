# Final Audit Report — CCP Warehouse Stock & Reorder Analysis System

## 1. Executive Summary
This audit evaluates the source code, functional logic, user interface, EMU8086 compatibility, and verification status of `src/warehouse.asm` (1,715 lines, 36 procedures). Static verification is complete; interactive EMU8086 runtime execution remains pending manual screenshot capture.

## 2. Project Overview
The application is a `.COM` (`ORG 100H`) 8086 assembly warehouse management terminal supporting 5 products, input validation, underflow prevention, staging-based cancellation, reorder alerts (`< 10`), and summary analytics.

## 3. Source Code Audit
- **Program Structure**: `ORG 100H`, `JMP MAIN`, data segment, and 36 `NEAR` `PROC`/`ENDP` procedures.
- **Data Declarations & Arrays**: `OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING` (`DW 5 DUP(0)`), `ENTERED_COUNT`, `PROD_VALID`, `REENTER_MODE`, `TEMP_*`, `IN_BUF`.
- **Register Usage & Indexing**: `DI` holds 0-based product index (`0..4`); `MOV SI, DI` + `SHL SI, 1` computes `OFFSET = INDEX * 2`.
- **Input / Output**: `INPUT_NUMBER` uses `INT 21H / AH = 0AH` (`IN_BUF[SI+2]`); `DISPLAY_NUMBER` uses `DIV BX` (`10`) + stack pop; strings use `INT 21H / AH = 09H`.
- **Arithmetic & Jumps**: Unsigned `MUL`, `DIV`, `ADD`, `SUB`, `CMP` + `JA`/`JB`/`JAE`. Trampolines keep all conditional jumps within `[-128, +127]` bytes.
- **Interrupts**: `INT 21H` (`01H`, `02H`, `07H`, `09H`, `0AH`, `4CH`), `INT 10H` (`0003H`, `02H`, `06H`, `09H`), `INT 1AH` (`00H`).

## 4. Functional Audit
- Opening (`0–100`), Received (`0–50`), Dispatched (`0–150` and `<= OPENING + RECEIVED`) validated before subtraction (`CALCULATE_STOCK`).
- Reorder warning triggers strictly below `10` (`CMP AX, 10 / JAE`).
- `GENERATE_SUMMARY` computes Total, Reorder Count, Lowest Stock (earliest preserved on ties via `JAE`), and Integer Average (`TOTAL_STOCK / ENTERED_COUNT`, remainder discarded).

## 5. User Interface Audit
- Startup splash (`SHOW_STARTUP`), Main Dashboard (`DISPLAY_MAIN_MENU`), `[0]` Back / `[9]` Exit on all sub-screens (`HANDLE_NAVIGATION`), `[B]`/`[Q]` during `INPUT_NUMBER`, `DISPLAY_EMPTY_STATE`, and `CONFIRM_EXIT` are implemented.

## 6. EMU8086 Compatibility Audit
- Verified genuine 8086 instructions only (no `PUSHA`, `POPA`, `PUSH imm`, or `SHL reg, >1`).
- `audit_asm.py`: 84 unique labels, 36 matched `PROC`/`ENDP` pairs, balanced `PUSH`/`POP` on all paths.

## 7. Testing and Verification

| Test ID | Test Description | Input Values | Expected Result | Actual Result | Status | Remarks |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **TEST 1** | Normal stock | `40, 20, 15` | Closing = `45`, no warning | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 2** | Zero opening & `= 10` | `0, 20, 10` | Closing = `10`, no warning | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 3** | Reorder warning | `10, 5, 7` | Closing = `8`, warning shown | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 4** | Excessive dispatch | `10, 5, 20` | Rejected, re-prompted | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 5** | Invalid opening | `101` | Rejected, re-prompted | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 6** | Invalid received | `51` | Rejected, re-prompted | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 7** | Max values & zero closing | `100, 50, 150` | Closing = `0`, warning shown | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 8** | Lowest stock tie | `[20, 5, 15, 5, 30]` | Min = `5`, Product `02` | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 9** | Integer average | Total = `77` | Average = `15` | Not executed | **NOT TESTED** | Pending EMU8086 run |
| **TEST 10** | Exit confirmation | `0` -> `1` | Exits cleanly to DOS | Not executed | **NOT TESTED** | Pending EMU8086 run |

## 8. Known Issues and Limitations
1. `PRINT_COLORED_STRING` uses `INT 21H / AH = 09H` (`07H`) for EMU8086 speed, so `DISPLAY_SUCCESS_MESSAGE` / `WARNING` / `ERROR` render in standard Light Gray (`07H`) rather than distinct colors.
2. `SHOW_STARTUP` `INT 1AH` low-word `DX` wrap-around (~once per 60 minutes) shortens a single splash step without hanging.
3. Fixed 5-product capacity in RAM.

## 9. Final Assessment
Static code structure, 8086 instruction compliance, stack balance, and data-integrity logic (`REENTER_MODE` + `TEMP_*` staging) are verified. Final runtime sign-off requires executing TEST 1–10 in EMU8086 and capturing the 10 screenshots below.

## 10. Runtime Verification — Screenshot Evidence

### Screenshot 1: Main Application Dashboard
- **Purpose of Test**: Verify startup splash completion and Main Dashboard layout.
- **Expected Behavior**: Centered header, `WAREHOUSE OVERVIEW`, and menu `[1]`–`[5]`, `[0]`.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/01-dashboard.png ]`
- **Caption**: *Main Application Dashboard in EMU8086.*

### Screenshot 2: Successful Product Stock Entry
- **Purpose of Test**: Verify valid Opening, Received, and Dispatched entry and Closing Stock calculation.
- **Expected Behavior**: Displays Available Stock, Closing Stock, and `[OK] Product record saved.`
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/02-stock-entry.png ]`
- **Caption**: *Successful Product Stock Entry for Product 01.*

### Screenshot 3: Invalid Opening Stock Validation
- **Purpose of Test**: Verify rejection of Opening Stock `101`.
- **Expected Behavior**: Displays `[ERROR] Opening stock must be between 0 and 100.` and Retry/Cancel/Exit prompt.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/03-input-validation.png ]`
- **Caption**: *Invalid Opening Stock rejection.*

### Screenshot 4: Invalid Received Quantity Validation
- **Purpose of Test**: Verify rejection of Received Quantity `51`.
- **Expected Behavior**: Displays `[ERROR] Received quantity must be between 0 and 50.`
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/03-input-validation.png ]`
- **Caption**: *Invalid Received Quantity rejection.*

### Screenshot 5: Excessive Dispatch Rejection
- **Purpose of Test**: Verify underflow prevention when `DISPATCHED > OPENING + RECEIVED`.
- **Expected Behavior**: Displays `[ERROR] Dispatch cannot exceed available stock.` and retains Opening/Received.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/04-dispatch-rejection.png ]`
- **Caption**: *Excessive Dispatch rejection preventing stock underflow.*

### Screenshot 6: Inventory Report
- **Purpose of Test**: Verify aligned table and `NORMAL` / `REORDER REQUIRED` status output.
- **Expected Behavior**: Displays all committed products (`01..ENTERED_COUNT`).
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/05-inventory-report.png ]`
- **Caption**: *Aligned Inventory Report and per-product status.*

### Screenshot 7: Reorder Management Report
- **Purpose of Test**: Verify filtering of products with closing stock `< 10`.
- **Expected Behavior**: Lists only products `< 10` (does not list `= 10`).
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/06-reorder-management.png ]`
- **Caption**: *Reorder Management Report.*

### Screenshot 8: Warehouse Analytics
- **Purpose of Test**: Verify Total, Reorder Count, Lowest Stock, Earliest Product, and Integer Average.
- **Expected Behavior**: Displays accurate calculated metrics and Warehouse Health status.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/07-warehouse-analytics.png ]`
- **Caption**: *Warehouse Analytics dashboard.*

### Screenshot 9: Lowest Stock Tie Handling
- **Purpose of Test**: Verify earliest product number is preserved when two products share the minimum stock.
- **Expected Behavior**: Reports the first (lowest-numbered) tied product.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/08-lowest-stock-tie.png ]`
- **Caption**: *Lowest Stock Tie Handling verification.*

### Screenshot 10: Exit Confirmation
- **Purpose of Test**: Verify `[0]` Exit confirmation before `INT 21H / AH = 4CH`.
- **Expected Behavior**: Prompts `[1] Yes, Exit` / `[0] No, Return to Main Menu`.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/10-exit-confirmation.png ]`
- **Caption**: *Exit Confirmation screen.*
