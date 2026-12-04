# University Project Report — CCP Warehouse Stock & Reorder Analysis System

---

## 1. Project Introduction

The **CCP Warehouse Stock & Reorder Analysis System** is a production-inspired, full-screen DOS terminal application written in **Intel 8086 Assembly Language** for **EMU8086** (`.COM` format, `ORG 100H`). It combines genuine 8086 data structures and arithmetic with a BIOS `INT 10H` dark-navy/cyan color interface, structured screen navigation, staging-based input cancellation, and real-time inventory analytics.

## 2. Problem Statement

Manual warehouse stock tracking is error-prone when dispatches exceed available inventory, when partial/cancelled entries corrupt records, or when low-stock items go unnoticed. This system enforces strict validation, prevents underflow and partial writes, issues immediate yellow reorder alerts when closing stock is below 10 units, and presents clean, color-coded reports.

## 3. Objectives

- Build a complete, professional 8086 assembly warehouse terminal in EMU8086.
- Implement a consistent Dark Navy / Cyan / Green / Yellow / Red color system via BIOS `INT 10H`.
- Enforce strict range validation, overflow protection, and stock underflow prevention.
- Guarantee data integrity using staging variables (`TEMP_*`) and `ENTERED_COUNT` tracking.
- Compute closing stock, total closing stock, reorder count, lowest stock (earliest on ties), and integer average.

## 4. Functional & UI Requirements

- **Main Dashboard**: Displays `WAREHOUSE OVERVIEW` (managed count `05`, live `PRODUCTS ENTERED`, `READY`/`ACTIVE` status) and 6 menu options (`[1]`–`[5]`, `[0]`).
- **Product Registration (`[1]`)**: Collects Opening (`0–100`), Received (`0–50`), and Dispatched (`0–150`, `<= Opening + Received`), displays Available & Closing Stock, warns if `< 10`, and requires `[ENTER] Confirm & Save` or `[0] Cancel`.
- **Inventory Report (`[2]`)**: Aligned table for `ENTERED_COUNT` committed products with color-coded `NORMAL` (Green) / `REORDER REQUIRED` (Yellow) status, or `DISPLAY_EMPTY_STATE` when empty.
- **Reorder Management (`[3]`)**: Lists products below 10 units (`ACTION REQUIRED`) or green `ALL STOCK LEVELS NORMAL`.
- **Warehouse Analytics (`[4]`)**: Displays Total Closing Stock, Reorder Required count, Lowest Closing Stock, Earliest Product Number, Integer Average, and Warehouse Health status.
- **About (`[5]`) & Exit (`[0]`)**: Academic/architecture info screen and `[1]`/`[0]` exit confirmation.

## 5. Memory Organization & Data Integrity

| Symbol | Directive | Purpose |
| :--- | :--- | :--- |
| `OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING` | `DW 5 DUP(0)` | 16-bit word arrays (`OFFSET = INDEX * 2`) |
| `ENTERED_COUNT` | `DW 0` | Number of committed products (`0..5`) |
| `PROD_VALID` | `DB 5 DUP(0)` | Per-product validity flags |
| `TEMP_OPEN`, `TEMP_RECV`, `TEMP_DISP`, `TEMP_AVAIL`, `TEMP_CLOSING` | `DW 0` | Staging variables preventing partial/cancelled writes |
| `TOTAL_STOCK`, `REORDER_COUNT`, `MIN_STOCK`, `MIN_PROD_NUM`, `AVG_STOCK` | `DW 0` | Computed summary metrics |
| `CURRENT_ATTR` | `DB 17H` | Active BIOS `INT 10H` color attribute |

## 6. BIOS & DOS Interrupts Used

- **`INT 10H`** (BIOS Video): `AH=06H` (clear screen with Dark Navy `17H`), `AH=02H` (cursor position), `AH=03H` (read cursor), `AH=09H` (write char + color attribute), `AH=0EH` (teletype CR/LF).
- **`INT 21H`** (MS-DOS): `AH=01H` (keyboard input with echo), `AH=02H` (backspace space overwrite), `AH=4CH` (clean exit).

## 7. Related Documentation

- [ALGORITHM.md](file:///e:/assembly%20ccp/ALGORITHM.md) — Pseudocode for core procedures
- [FLOWCHART.md](file:///e:/assembly%20ccp/FLOWCHART.md) — Mermaid logic flowcharts
- [UI_NAVIGATION.md](file:///e:/assembly%20ccp/UI_NAVIGATION.md) — Screen hierarchy & keybindings
- [TEST_CASES.md](file:///e:/assembly%20ccp/TEST_CASES.md) — Core & regression test suite
- [VIVA.md](file:///e:/assembly%20ccp/VIVA.md) — Viva questions & answers
- [FINAL_UI_AUDIT.md](file:///e:/assembly%20ccp/FINAL_UI_AUDIT.md) — Build 10 UI/UX & verification audit
