# CCP Warehouse Stock & Reorder Analysis System

A complete **8086 Assembly Language** (`.COM` format, `ORG 100H`) warehouse terminal application built for **EMU8086**, featuring a clean **Black-background** Cyan/Green/Yellow/Red terminal UI, fast hybrid `INT 21H`/`INT 10H` rendering, structured navigation, staging-based input cancellation, and real-time inventory analytics.

## Project Files

| File | Description |
| :--- | :--- |
| [warehouse.asm](file:///e:/assembly%20ccp/warehouse.asm) | Complete 8086 assembly source code (`ORG 100H`, COM format) |
| [README.md](file:///e:/assembly%20ccp/README.md) | Setup, assembly, and execution instructions |
| [PROJECT_REPORT.md](file:///e:/assembly%20ccp/PROJECT_REPORT.md) | Full university project report |
| [ALGORITHM.md](file:///e:/assembly%20ccp/ALGORITHM.md) | Step-by-step algorithm and pseudocode |
| [FLOWCHART.md](file:///e:/assembly%20ccp/FLOWCHART.md) | Mermaid flowcharts of system logic |
| [UI_NAVIGATION.md](file:///e:/assembly%20ccp/UI_NAVIGATION.md) | Screen hierarchy and navigation keybindings |
| [TEST_CASES.md](file:///e:/assembly%20ccp/TEST_CASES.md) | Core & regression test cases |
| [VIVA.md](file:///e:/assembly%20ccp/VIVA.md) | Viva questions and clear answers |
| [FINAL_AUDIT_REPORT.md](file:///e:/assembly%20ccp/FINAL_AUDIT_REPORT.md) | Build 9 QA & static verification report |
| [FINAL_UI_AUDIT.md](file:///e:/assembly%20ccp/FINAL_UI_AUDIT.md) | Build 10 UI/UX architecture & audit report |

## How to Assemble and Run in EMU8086

1. Open **EMU8086** (`C:\emu8086\emu8086.exe`).
2. Click **File -> Open** and select `warehouse.asm`.
3. Click **Emulate** (or press `F5`) to assemble and open the emulator.
4. Click **Run** in the emulator window.
5. Navigate the dark-navy control terminal using number keys:
   - `[1]` **Enter Product Stock** — Register Products `01`–`05` with retry/cancel and confirmation.
   - `[2]` **View Inventory Report** — Aligned table of entered products with color-coded `NORMAL` / `REORDER REQUIRED` status.
   - `[3]` **Reorder Management** — Lists products with closing stock `< 10` (`ACTION REQUIRED` or green `ALL STOCK LEVELS NORMAL`).
   - `[4]` **Warehouse Analytics** — Total stock, reorder count, lowest stock & earliest product, and integer average.
   - `[5]` **About This System** — Academic and architecture metadata.
   - `[0]` **Exit Application** — Confirmation prompt before returning to DOS (`INT 21H / AH = 4CH`).
