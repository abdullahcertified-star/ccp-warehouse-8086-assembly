# Test Cases and Regression Suite — BUILD 10

> **Verification Note**: `C:\emu8086\emu8086.exe` is a Windows GUI-only emulator with no headless CLI runner. All test cases below have been **statically verified** against [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm) and are marked **Pending Manual EMU8086 Run** until executed interactively in EMU8086.

## Core Functional & Boundary Test Cases (TEST 1 – TEST 9)

| Test ID | Scenario | Inputs (Opening, Received, Dispatched) | Expected Output / Behavior | Runtime Status |
| :--- | :--- | :--- | :--- | :--- |
| **TEST 1** | Normal stock | `40`, `20`, `15` | Closing = `45`. No reorder warning. | Pending Manual EMU8086 Run |
| **TEST 2** | Zero opening & boundary (`= 10`) | `0`, `20`, `10` | Closing = `10`. **No** reorder warning. | Pending Manual EMU8086 Run |
| **TEST 3** | Reorder warning (`< 10`) | `10`, `5`, `7` | Closing = `8`. Yellow `[WARNING] Closing stock is below reorder threshold.` | Pending Manual EMU8086 Run |
| **TEST 4** | Invalid dispatch (underflow) | `10`, `5`, `20` | Red `[ERROR] Dispatch cannot exceed available stock.` + `[1] Try Again` / `[0] Cancel`. | Pending Manual EMU8086 Run |
| **TEST 5** | Invalid opening (`> 100`) | `101` | Red `[ERROR] Opening stock must be between 0 and 100.` + `[1] Try Again` / `[0] Cancel`. | Pending Manual EMU8086 Run |
| **TEST 6** | Invalid received (`> 50`) | `51` | Red `[ERROR] Received quantity must be between 0 and 50.` + `[1] Try Again` / `[0] Cancel`. | Pending Manual EMU8086 Run |
| **TEST 7** | Maximum quantities & zero closing | `100`, `50`, `150` | Closing = `0`. Yellow reorder warning displayed. | Pending Manual EMU8086 Run |
| **TEST 8** | Lowest stock tie | Closing = `[20, 5, 15, 5, 30]` | Lowest = `5`, Lowest Stock Product = `PRODUCT 02`. | Pending Manual EMU8086 Run |
| **TEST 9** | Integer average (non-divisible by 5) | Closing = `[45, 10, 8, 0, 14]` (`77`) | Total = `77 UNITS`, Average = `15 UNITS`. | Pending Manual EMU8086 Run |

## Build 10 UI/UX & Navigation Regression Cases (REG 1 – REG 16)

| Reg ID | Scenario | Expected Result | Runtime Status |
| :--- | :--- | :--- | :--- |
| **REG 1** | Application startup | Dark Navy (`17H`) dashboard renders with `PRODUCTS ENTERED : 00 / 05`, `STATUS : READY`. | Pending Manual EMU8086 Run |
| **REG 2** | Every menu option (`1`–`5`, `0`) | Each key opens its corresponding screen; invalid keys show red error. | Pending Manual EMU8086 Run |
| **REG 3** | Back navigation (`[0]`) | Pressing `0` on Reports, Reorder, Analytics, About, or Empty State returns to Main Menu. | Pending Manual EMU8086 Run |
| **REG 4** | Cancel during stock entry | Pressing `0` on retry or confirmation prints `[INFO] Product entry cancelled.` without saving. | Pending Manual EMU8086 Run |
| **REG 5** | Retry invalid opening | Choosing `[1] Try Again` re-prompts Opening Stock cleanly. | Pending Manual EMU8086 Run |
| **REG 6** | Retry invalid received | Choosing `[1] Try Again` retains Opening Stock and re-prompts Received Qty. | Pending Manual EMU8086 Run |
| **REG 7** | Retry invalid dispatch | Choosing `[1] Try Again` retains Opening & Received and re-prompts Dispatched Qty. | Pending Manual EMU8086 Run |
| **REG 8** | Correct `ENTERED_COUNT` | Dashboard shows `01 / 05`, `02 / 05`, etc. only for committed products. | Pending Manual EMU8086 Run |
| **REG 9** | Inventory report with 0 products | Displays `DISPLAY_EMPTY_STATE` with `[0] Back to Main Menu`. | Pending Manual EMU8086 Run |
| **REG 10** | Inventory report with partial products | Shows only products `01..ENTERED_COUNT`, never uninitialized rows. | Pending Manual EMU8086 Run |
| **REG 11** | Reorder report with 0 reorder items | Displays green `All entered products have sufficient stock (>= 10).` | Pending Manual EMU8086 Run |
| **REG 12** | Reorder report with multiple items | Lists all items `< 10` in yellow with `STATUS: ACTION REQUIRED`. | Pending Manual EMU8086 Run |
| **REG 13** | Analytics accuracy | Matches Total, Reorder Count, Lowest, Earliest Product, and Integer Average. | Pending Manual EMU8086 Run |
| **REG 14** | Lowest stock tie handling | Preserves earliest product number (`JAE` in `GENERATE_SUMMARY`). | Pending Manual EMU8086 Run |
| **REG 15** | Exit confirmation & return | `[0]` returns to Main Menu; `[1]` exits cleanly via `INT 21H / AH=4CH`. | Pending Manual EMU8086 Run |
| **REG 16** | Repeated navigation without data loss | Switching between Menu, Reports, Analytics, and About preserves all array data. | Pending Manual EMU8086 Run |
