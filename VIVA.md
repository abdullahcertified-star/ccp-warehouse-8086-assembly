# Viva Questions and Answers — CCP Warehouse Stock & Reorder Analysis System

### Q1. Why does the program start with `ORG 100H`?
**Answer:** Because the program is built in `.COM` format. DOS reserves the first 256 bytes (`0000H`–`00FFH`) for the Program Segment Prefix (PSP), so code and data start at offset `100H`.

### Q2. Why is `JMP MAIN` placed right after `ORG 100H`?
**Answer:** In `.COM` files, code and data share the same segment and execution begins at `CS:0100H`. `JMP MAIN` skips over the data declarations so the CPU does not execute data bytes as instructions.

### Q3. How does the program render a black background and colored text quickly in EMU8086?
**Answer:** Using a hybrid of **BIOS `INT 10H`** and **DOS `INT 21H`**:
- `INT 10H / AH = 06H, AL = 00H` with `BH = 07H` clears the 80x25 screen with Light Gray (`7`) on Black (`0`).
- Normal text (`07H`) uses fast `INT 21H / AH = 09H` (one DOS call per string).
- Colored sections (`0BH` Bright Cyan, `0AH` Bright Green, `0EH` Bright Yellow, `0CH` Bright Red, `03H` Cyan) cache the cursor position once (`AH = 03H`) and write colored characters via `INT 10H / AH = 09H`.

### Q4. Why are the stock arrays declared with `DW` instead of `DB`?
**Answer:** `DB` holds `0..255`, whereas `DW` holds 16-bit unsigned values (`0..65535`). Using `DW` satisfies the specification and supports totals up to `750`.

### Q5. How is array indexing calculated for word arrays?
**Answer:** Each word occupies **2 bytes**. For product index `DI` (`0..4`), `MOV SI, DI` followed by `SHL SI, 1` computes `OFFSET = PRODUCT_INDEX * 2` (`0, 2, 4, 6, 8`).

### Q6. How does staging prevent data corruption when the user cancels product entry?
**Answer:** `INPUT_STOCK` stores inputs into temporary variables (`TEMP_OPEN`, `TEMP_RECV`, `TEMP_DISP`, `TEMP_AVAIL`, `TEMP_CLOSING`). The arrays (`OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING`) and `ENTERED_COUNT` are updated **only** when the user confirms with `ENTER`.

### Q7. How does `ENTERED_COUNT` protect report data integrity?
**Answer:** Reports (`DISPLAY_PRODUCT_REPORT`, `DISPLAY_REORDER_REPORT`) and `GENERATE_SUMMARY` only loop from `0` to `ENTERED_COUNT - 1`. If `ENTERED_COUNT == 0`, they show `DISPLAY_EMPTY_STATE` instead of reading uninitialized array elements.

### Q8. How does the program prevent stock underflow?
**Answer:** Before subtraction, `VALIDATE_DISPATCH` checks `DISPATCHED <= OPENING + RECEIVED`. If `DISPATCHED` is larger, it rejects the input and offers `[1] Try Again` or `[0] Cancel Product Entry`.

### Q9. How does the program preserve the earliest product number on a lowest-stock tie?
**Answer:** `GENERATE_SUMMARY` initializes `MIN_STOCK = CLOSING[0]` and `MIN_PROD_NUM = 1`, then uses `CMP AX, MIN_STOCK` followed by `JAE GEN_SUM_NOT_MIN`. Because `JAE` jumps on equal values, `MIN_PROD_NUM` only updates when a **strictly smaller** value is found.

### Q10. Why must `DX` be cleared (`XOR DX, DX`) before `DIV BX`?
**Answer:** 16-bit `DIV BX` divides the 32-bit pair `DX:AX` by `BX`. Clearing `DX` ensures only `AX` is divided and prevents divide-overflow (`INT 00H`).

### Q11. How does Exit Confirmation work?
**Answer:** Selecting `[0]` from the Main Menu calls `CONFIRM_EXIT`, which displays `[1] Yes, Exit` and `[0] No, Return to Main Menu`. Only pressing `'1'` calls `EXIT_PROGRAM` (`INT 21H / AH = 4CH`).

### Q12. Why did we use `PUSH` and `POP` in every procedure?
**Answer:** To preserve caller registers on the stack in LIFO order so modular UI and calculation procedures never clobber registers needed by their callers.
