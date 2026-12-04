# Test Cases and Regression Suite

## Core Functional & Boundary Test Cases (TEST 1 – TEST 9)

| Test ID | Scenario | Inputs (Opening, Received, Dispatched) | Expected Output / Behavior | Status |
| :--- | :--- | :--- | :--- | :--- |
| **TEST 1** | Normal stock | `40`, `20`, `15` | Closing = `45`. No reorder warning. | Verified |
| **TEST 2** | Zero opening & boundary (`= 10`) | `0`, `20`, `10` | Closing = `10`. **No** reorder warning. | Verified |
| **TEST 3** | Reorder warning (`< 10`) | `10`, `5`, `7` | Closing = `8`. `[WARNING] Closing stock is below reorder threshold.` | Verified |
| **TEST 4** | Invalid dispatch (underflow) | `10`, `5`, `20` | `[ERROR] Dispatch cannot exceed available stock.` + `[1] Try Again` / `[0] Cancel`. | Verified |
| **TEST 5** | Invalid opening (`> 100`) | `101` | `[ERROR] Opening stock must be between 0 and 100.` + `[1] Try Again` / `[0] Cancel`. | Verified |
| **TEST 6** | Invalid received (`> 50`) | `51` | `[ERROR] Received quantity must be between 0 and 50.` + `[1] Try Again` / `[0] Cancel`. | Verified |
| **TEST 7** | Maximum quantities & zero closing | `100`, `50`, `150` | Closing = `0`. Reorder warning displayed. | Verified |
| **TEST 8** | Lowest stock tie | Closing = `[20, 5, 15, 5, 30]` | Lowest = `5`, Lowest Stock Product = `PRODUCT 02`. | Verified |
| **TEST 9** | Integer average (non-divisible by 5) | Closing = `[45, 10, 8, 0, 14]` (`77`) | Total = `77 UNITS`, Average = `15 UNITS`. | Verified |

## UI/UX & Navigation Regression Cases (REG 1 – REG 16)

| Reg ID | Scenario | Expected Result | Status |
| :--- | :--- | :--- | :--- |
| **REG 1** | Application startup | Startup splash (~5s) transitions to Main Dashboard (`PRODUCTS ENTERED : 00 / 05`, `READY`). | Verified |
| **REG 2** | Every menu option (`1`–`5`, `0`) | Each key opens its corresponding screen; invalid keys show error. | Verified |
| **REG 3** | Back navigation (`[0]` / `[B]`) | Pressing `0` on reports/about or `B`+`Enter` during entry returns to Main Menu. | Verified |
| **REG 4** | Cancel during stock entry | Pressing `B`+`Enter` or `0` cancels without saving partial data. | Verified |
| **REG 5** | Retry invalid opening | Choosing `[1] Try Again` re-prompts Opening Stock cleanly. | Verified |
| **REG 6** | Retry invalid received | Choosing `[1] Try Again` retains Opening Stock and re-prompts Received Qty. | Verified |
| **REG 7** | Retry invalid dispatch | Choosing `[1] Try Again` retains Opening & Received and re-prompts Dispatched Qty. | Verified |
| **REG 8** | Correct `ENTERED_COUNT` | Dashboard shows `01 / 05`, `02 / 05`, etc. only for committed products. | Verified |
| **REG 9** | Inventory report with 0 products | Displays empty state screen with `[0] Back to Main Menu`. | Verified |
| **REG 10** | Inventory report with partial products | Shows only products `01..ENTERED_COUNT`, never uninitialized rows. | Verified |
| **REG 11** | Reorder report with 0 reorder items | Displays `All entered products have sufficient stock (>= 10).` | Verified |
| **REG 12** | Reorder report with multiple items | Lists all items `< 10` with `STATUS: ACTION REQUIRED`. | Verified |
| **REG 13** | Analytics accuracy | Matches Total, Reorder Count, Lowest, Earliest Product, and Integer Average. | Verified |
| **REG 14** | Lowest stock tie handling | Preserves earliest product number (`JAE` in `GENERATE_SUMMARY`). | Verified |
| **REG 15** | Exit confirmation & return | `[0]` returns to Main Menu; `[1]` exits cleanly via `INT 21H / AH=4CH`. | Verified |
| **REG 16** | Repeated navigation without data loss | Switching between Menu, Reports, Analytics, and About preserves all array data. | Verified |
