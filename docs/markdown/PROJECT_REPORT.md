# CCP WAREHOUSE STOCK & REORDER ANALYSIS SYSTEM

---

## Cover Page

| Field | Details |
| :--- | :--- |
| **University Name** | `[Insert University Name]` |
| **Department** | `[Insert Department]` |
| **Course** | Computer Organization and Assembly Language (CCP) |
| **Project Title** | CCP Warehouse Stock & Reorder Analysis System (8086 Assembly / EMU8086) |
| **Student Name** | `[Insert Student Name]` |
| **Registration / Roll No.** | `[Insert Registration / Roll Number]` |
| **Submitted To** | `[Insert Instructor Name]` |
| **Submission Date** | `[Insert Submission Date]` |

---

## 1. Introduction
The **CCP Warehouse Stock & Reorder Analysis System** is a menu-driven console inventory application written in genuine **Intel 8086 Assembly Language** for the **EMU8086** emulator. Compiled as a DOS `.COM` executable (`ORG 100H`), the system manages five warehouse products, validates stock movements, prevents arithmetic underflow and overflow, issues reorder alerts, and generates structured inventory and analytics reports.

## 2. Problem Statement
Manual warehouse stock tracking is prone to calculation errors, negative stock balances when dispatches exceed available inventory, and missed reorder alerts when stock falls below safe thresholds. This project addresses these problems at the hardware-instruction level using 8086 registers, 16-bit word arrays, and MS-DOS `INT 21H` / BIOS `INT 10H` services.

## 3. Project Objectives
- Implement a complete 5-product warehouse stock management terminal in genuine 8086 assembly.
- Enforce strict unsigned range validation on Opening (`0–100`), Received (`0–50`), and Dispatched (`0–150`) quantities.
- Prevent stock underflow by validating `DISPATCHED <= OPENING + RECEIVED` before subtraction.
- Store all product records in 16-bit word arrays using `OFFSET = PRODUCT_INDEX * 2` (`SHL SI, 1`).
- Generate total closing stock, reorder count (`< 10`), lowest closing stock (preserving earliest product on ties), and integer average stock.

## 4. Scope of the Project
The system manages up to `PRODUCT_COUNT EQU 5` products with a fixed reorder threshold `REORDER_LIMIT EQU 10`. It operates in an 80x25 DOS text console within EMU8086 and persists data in memory for the duration of the session.

## 5. Hardware and Software Requirements
- **Processor**: Intel 8086 (or x86 PC running EMU8086)
- **Assembler / Emulator**: EMU8086 (`emu8086.exe`)
- **Executable Format**: DOS `.COM` (`ORG 100H`)
- **Operating System**: Windows (running EMU8086 virtual DOS environment)

## 6. Development Environment
- **Assembler Syntax**: EMU8086-compatible 8086 assembly (`ORG 100H`, `PROC`/`ENDP`, `DW 5 DUP(0)`).
- **Source File**: `src/warehouse.asm` (36 procedures, 1,715 lines).

## 7. System Overview
At launch, `SHOW_STARTUP` displays a 5-second progress splash timed via BIOS `INT 1AH / AH = 00H`. Control then enters `MAIN_LOOP`, presenting `DISPLAY_MAIN_MENU` with options `[1]` Enter Product Stock, `[2]` View Inventory Report, `[3]` Reorder Management, `[4]` Warehouse Analytics, `[5]` About This System, and `[0]` Exit Application.

## 8. System Architecture
Code, data, and stack share a single 64 KB segment (`CS = DS = SS`). Execution begins at `ORG 100H` with `JMP MAIN`, skipping the data segment. All logic is modularized into 36 `NEAR` procedures using `CALL`/`RET` and stack-based register preservation (`PUSH`/`POP`).

## 9. Program Structure
Key procedure groups in `src/warehouse.asm`:
- **Core Control**: `MAIN`, `DISPLAY_MAIN_MENU`, `SHOW_STARTUP`, `DISPLAY_ABOUT`, `CONFIRM_EXIT`, `EXIT_PROGRAM`
- **Screen & UI**: `CLEAR_SCREEN`, `SET_CURSOR_POSITION`, `SET_TEXT_COLOR`, `PRINT_CHAR_ATTR`, `PRINT_COLORED_STRING`, `PRINT_NEWLINE`, `DRAW_BORDER`, `DRAW_SEPARATOR`, `DRAW_HEADER`, `DISPLAY_SUCCESS_MESSAGE`, `DISPLAY_WARNING_MESSAGE`, `DISPLAY_ERROR_MESSAGE`, `WAIT_FOR_KEY`, `HANDLE_NAVIGATION`, `DISPLAY_EMPTY_STATE`
- **I/O & Validation**: `INPUT_NUMBER`, `DISPLAY_NUMBER`, `PROMPT_RETRY_CANCEL`, `INPUT_STOCK`, `VALIDATE_OPENING`, `VALIDATE_RECEIVED`, `VALIDATE_DISPATCH`
- **Calculations & Reports**: `CALCULATE_STOCK`, `CHECK_REORDER`, `GENERATE_SUMMARY`, `PRINT_SPACES`, `PRINT_PADDED_NUM`, `DISPLAY_PRODUCT_REPORT`, `DISPLAY_REORDER_REPORT`, `DISPLAY_SUMMARY`

## 10. Data Segment and Memory Organization
| Symbol | Directive | Size | Purpose |
| :--- | :--- | :--- | :--- |
| `OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING` | `DW 5 DUP(0)` | 10 bytes each | 16-bit stock arrays |
| `ENTERED_COUNT` | `DW 0` | 2 bytes | Committed product count (`0..5`) |
| `PROD_VALID` | `DB 5 DUP(0)` | 5 bytes | Per-product completion flags |
| `REENTER_MODE` | `DB 0` | 1 byte | Preserves `ENTERED_COUNT` until Product 1 commits |
| `TEMP_OPEN`, `TEMP_RECV`, `TEMP_DISP`, `TEMP_AVAIL`, `TEMP_CLOSING` | `DW 0` | 2 bytes each | Staging variables before commit |
| `TOTAL_STOCK`, `REORDER_COUNT`, `MIN_STOCK`, `MIN_PROD_NUM`, `AVG_STOCK` | `DW 0` | 2 bytes each | Analytics metrics |
| `IN_BUF` | `DB 7, 0, 7 DUP(0)` | 9 bytes | DOS `INT 21H / AH=0AH` input buffer |

## 11. Product Arrays
Each product index `DI` (`0..4`) maps to a word array byte offset via `MOV SI, DI` followed by `SHL SI, 1` (`OFFSET = PRODUCT_INDEX * 2`: `0, 2, 4, 6, 8`).

## 12. Input and Output Procedures
- **`INPUT_NUMBER`**: Uses `INT 21H / AH = 0AH` buffered line input (`IN_BUF[SI+2]`), supporting native Backspace, `[B]`/`[b]` cancel (`STC`), `[Q]`/`[q]` exit confirmation, empty-input rejection, non-digit/negative rejection, and 16-bit unsigned overflow detection (`BX > 6553` or `MUL`/`ADD` carry).
- **`DISPLAY_NUMBER`**: Repeatedly divides `AX` by `10` (`XOR DX, DX`, `DIV BX`), pushes remainders onto the stack, and pops ASCII digits (`+ '0'`) via `PRINT_CHAR_ATTR` (`INT 21H / AH = 02H`).

## 13. Input Validation
- `VALIDATE_OPENING`: Rejects `AX > 100` (`JA`).
- `VALIDATE_RECEIVED`: Rejects `AX > 50` (`JA`).
- `VALIDATE_DISPATCH`: Rejects `AX > 150` (`JA`) and `AX > BX` (`TEMP_AVAIL`).
On any error, `PROMPT_RETRY_CANCEL` offers `[1] Try Again`, `[0] Cancel Product Entry`, or `[9] Exit Application`.

## 14. Stock Calculation Logic
`CALCULATE_STOCK` computes `MOV AX, OPENING[SI]`, `ADD AX, RECEIVED[SI]`, `SUB AX, DISPATCHED[SI]`, and stores the result in `CLOSING[SI]`.

## 15. Dispatch Underflow Prevention
Before `SUB`, `INPUT_STOCK` computes `TEMP_AVAIL = TEMP_OPEN + TEMP_RECV` and `VALIDATE_DISPATCH` verifies `DISPATCHED <= TEMP_AVAIL`. This guarantees `CLOSING >= 0`.

## 16. Reorder-Level Detection
`CHECK_REORDER`, `GENERATE_SUMMARY`, `DISPLAY_PRODUCT_REPORT`, and `DISPLAY_REORDER_REPORT` compare `CLOSING[SI]` against `REORDER_LIMIT` (`10`) using `CMP AX, 10` + `JAE` / `JB`. Only values strictly below `10` (`0..9`) trigger a reorder warning.

## 17. Total Closing Stock Calculation
`GENERATE_SUMMARY` initializes `TOTAL_STOCK = 0` and loops `DI = 0 .. ENTERED_COUNT - 1`, executing `ADD TOTAL_STOCK, AX`. Maximum total for 5 products is `750`, fitting within a 16-bit word.

## 18. Lowest Stock Detection
`GENERATE_SUMMARY` initializes `MIN_STOCK = CLOSING[0]` and `MIN_PROD_NUM = 1`. In the loop, `CMP AX, MIN_STOCK` followed by `JAE GEN_SUM_NOT_MIN` updates `MIN_STOCK` and `MIN_PROD_NUM` **only** when a strictly smaller value is found, preserving the earliest product number on ties.

## 19. Average Stock Calculation
`GENERATE_SUMMARY` loads `AX = TOTAL_STOCK`, clears `DX` (`XOR DX, DX`), sets `BX = ENTERED_COUNT`, and executes `DIV BX`. The integer quotient is stored in `AVG_STOCK` and the remainder in `DX` is discarded.

## 20. User Interface and Navigation
- Consistent navigation across all sub-screens via `HANDLE_NAVIGATION` (`[0] Back to Main Menu`, `[9] Exit Application`).
- `DISPLAY_EMPTY_STATE` prevents reading uninitialized records when `ENTERED_COUNT == 0`.
- `CONFIRM_EXIT` requires `[1] Yes, Exit` before calling `INT 21H / AH = 4CH`.

## 21. Error Handling
Invalid menu selections, empty inputs, non-digits/negatives, 16-bit overflows, out-of-range stock values, and excessive dispatches all display clear `[ERROR]` messages and allow retrying or cancelling without crashing.

## 22. Testing and Verification
Static inspection and `audit_asm.py` verified all 36 `PROC`/`ENDP` pairs, 84 unique labels, stack balance, and jump ranges. Runtime test cases are documented in [TEST_CASES.md](TEST_CASES.md) and remain **NOT TESTED** in automated execution pending manual EMU8086 GUI capture.

## 23. Limitations
- Fixed maximum of 5 products (`PRODUCT_COUNT EQU 5`).
- Data is stored in RAM only (no disk persistence).
- `PRINT_COLORED_STRING` currently routes all strings through `INT 21H / AH = 09H` (`07H` attribute) for EMU8086 responsiveness, so `DISPLAY_SUCCESS_MESSAGE` / `WARNING` / `ERROR` print without distinct foreground colors.

## 24. Conclusion
The **CCP Warehouse Stock & Reorder Analysis System** demonstrates structured, modular 8086 assembly programming with strict data integrity, underflow/overflow protection, and clean DOS console reporting.

## 25. References
1. Intel 8086 Family User's Manual.
2. EMU8086 Documentation (`8086_bios_and_dos_interrupts.html`, `8086_instruction_set.html`).

---

## Application Screenshots

### Screenshot 1: Main Dashboard
- **Description**: Initial main dashboard displaying `WAREHOUSE OVERVIEW` and the 6 menu options.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/01-dashboard.png ]`
- **Caption**: *Figure 1: Main Dashboard showing managed product count, entered count, system status, and menu.*

### Screenshot 2: Product Stock Entry
- **Description**: Product registration screen showing Opening, Received, Dispatched, Available Stock, and Closing Stock.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/02-stock-entry.png ]`
- **Caption**: *Figure 2: Product Stock Entry and immediate closing stock calculation.*

### Screenshot 3: Input Validation
- **Description**: Error handling when Opening Stock (`> 100`) or Received Quantity (`> 50`) is out of range.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/03-input-validation.png ]`
- **Caption**: *Figure 3: Range validation error and Retry/Cancel/Exit prompt.*

### Screenshot 4: Inventory Report
- **Description**: Aligned inventory table for committed products and their `NORMAL` / `REORDER REQUIRED` status.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/05-inventory-report.png ]`
- **Caption**: *Figure 4: Inventory Report table and per-product status.*

### Screenshot 5: Reorder Management
- **Description**: Reorder Management screen listing products with closing stock strictly below 10 units.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/06-reorder-management.png ]`
- **Caption**: *Figure 5: Reorder Management report.*

### Screenshot 6: Warehouse Analytics
- **Description**: Warehouse Analytics dashboard showing Total, Reorder Count, Lowest Stock, Earliest Product, and Integer Average.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/07-warehouse-analytics.png ]`
- **Caption**: *Figure 6: Warehouse Analytics summary.*

### Screenshot 7: Exit Confirmation
- **Description**: Exit confirmation screen requiring `[1] Yes, Exit` or `[0] No, Return to Main Menu`.
- **Image Area**: `[ Insert actual EMU8086 screenshot here — screenshots/10-exit-confirmation.png ]`
- **Caption**: *Figure 7: Exit Application confirmation screen.*
