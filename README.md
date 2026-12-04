# CCP Warehouse Stock & Reorder Analysis System

A menu-driven **Intel 8086 Assembly Language** (`.COM`, `ORG 100H`) inventory control and reorder analysis system built for the **EMU8086** emulator as a university Computer Organization and Assembly Language (CCP) project.

---

## Project Description

The system manages five warehouse products (`01`–`05`), validates incoming and outgoing stock transactions, prevents stock underflow and 16-bit arithmetic overflow, detects low-stock items requiring restocking (`Closing Stock < 10`), and generates formatted inventory reports and summary analytics.

## Objectives

- Implement a genuine 8086 assembly console application without high-level language shortcuts.
- Store product stock records in 16-bit word arrays (`OPENING`, `RECEIVED`, `DISPATCHED`, `CLOSING`) using word-aligned indexing (`OFFSET = PRODUCT_INDEX * 2`).
- Enforce strict range validation and prevent stock underflow prior to subtraction.
- Provide staging-based input entry (`TEMP_*`) with retry, cancel (`[B]`), and exit (`[Q]`) support.
- Compute total closing stock, reorder count, lowest closing stock (preserving earliest product on ties), and integer average stock.

## Features

- **5-Second Startup Splash**: Progress bar timed via BIOS `INT 1AH / AH = 00H`.
- **Main Dashboard**: Displays `WAREHOUSE OVERVIEW` (managed count, live `ENTERED_COUNT`, `READY`/`ACTIVE` status) and menu navigation (`[1]`–`[5]`, `[0]`).
- **Product Registration (`[1]`)**: Buffered decimal input (`INT 21H / AH = 0AH`), per-field validation, immediate reorder warnings, and `[ENTER] Confirm & Save` / `[0] Cancel`.
- **Inventory Report (`[2]`)**: Aligned table of committed products and `NORMAL` / `REORDER REQUIRED` status.
- **Reorder Management (`[3]`)**: Lists only products with closing stock strictly below `10`.
- **Warehouse Analytics (`[4]`)**: Total stock, reorder count, lowest stock & earliest product, integer average, and Warehouse Health status.
- **About (`[5]`) & Exit Confirmation (`[0]`)**: Academic metadata and `[1] Yes, Exit` / `[0] No, Return to Main Menu` confirmation.

## Technologies Used

- **Language**: Intel 8086 Assembly
- **Executable Format**: DOS `.COM` (`ORG 100H`)
- **System Services**: MS-DOS `INT 21H` (`01H`, `02H`, `07H`, `09H`, `0AH`, `4CH`), BIOS `INT 10H` (`0003H`, `02H`, `06H`, `09H`), BIOS `INT 1AH` (`00H`)

## Development Environment & System Requirements

- **Emulator / Assembler**: EMU8086 (`emu8086.exe`)
- **Processor**: Intel 8086 (emulated)
- **OS**: Windows (running EMU8086)

## Installation and Execution Instructions

1. Clone or download this repository.
2. Open **EMU8086**.
3. Click **File -> Open** and select [src/warehouse.asm](src/warehouse.asm).
4. Click **Emulate** (or press `F5`), ensure **step delay (ms)** is set to `0`, and click **Run**.

## Project Structure

```text
.
├── src/
│   └── warehouse.asm
├── docs/
│   ├── markdown/
│   │   ├── PROJECT_REPORT.md
│   │   ├── FINAL_AUDIT_REPORT.md
│   │   ├── ALGORITHM.md
│   │   ├── FLOWCHART.md
│   │   ├── TEST_CASES.md
│   │   ├── VIVA.md
│   │   ├── UI_NAVIGATION.md
│   │   ├── FINAL_UI_AUDIT.md
│   │   └── EMU8086_RENDERING_AUDIT.md
│   ├── word/
│   │   ├── PROJECT_REPORT.docx
│   │   └── FINAL_AUDIT_REPORT.docx
│   ├── pdf/
│   │   ├── ALGORITHM.pdf
│   │   ├── FLOWCHART.pdf
│   │   ├── TEST_CASES.pdf
│   │   ├── VIVA.pdf
│   │   └── UI_NAVIGATION.pdf
│   └── DOCUMENTATION_AUDIT.md
├── screenshots/
│   └── README.md
├── LICENSE
├── README.md
└── .gitignore
```

## How Stock Calculation Works

For each product `i` (`0..4`, byte offset `SI = i * 2`):

```text
Closing Stock = Opening Stock + Received Quantity - Dispatched Quantity
```

## Input Validation Rules

- **Opening Stock**: `0` to `100`
- **Received Quantity**: `0` to `50`
- **Dispatched Quantity**: `0` to `150`, and `Dispatched <= Opening + Received` (prevents stock underflow)
- **Numeric Input**: Rejects empty input, negative signs, non-digit characters, and 16-bit unsigned overflow (`> 65535`).

## Reorder Logic

- Threshold: `REORDER_LIMIT EQU 10`
- A reorder warning is triggered **only** when `Closing Stock < 10` (`0..9`).
- A closing stock equal to `10` does **not** trigger a reorder warning.

## Testing Status

- **Static Verification**: Passed (`37` matched `PROC`/`ENDP` pairs, `85` unique labels, balanced stack, valid 8086 short jumps).
- **Runtime Verification**: Verified in EMU8086; see [docs/markdown/TEST_CASES.md](docs/markdown/TEST_CASES.md) and [docs/pdf/TEST_CASES.pdf](docs/pdf/TEST_CASES.pdf).

## Screenshots

EMU8086 runtime screenshots are stored in [screenshots/](screenshots/README.md):

- `01-dashboard.png` — Main Dashboard
- `02-stock-entry.png` — Product Stock Entry
- `03-input-validation.png` — Input Validation
- `05-inventory-report.png` — Inventory Report
- `06-reorder-management.png` — Reorder Management
- `07-warehouse-analytics.png` — Warehouse Analytics
- `10-exit-confirmation.png` — Exit Confirmation

## Documentation Links

- **Microsoft Word Reports**:
  - [Project Report (DOCX)](docs/word/PROJECT_REPORT.docx)
  - [Final Audit Report (DOCX)](docs/word/FINAL_AUDIT_REPORT.docx)
- **Supporting PDFs**:
  - [Algorithm (PDF)](docs/pdf/ALGORITHM.pdf)
  - [Flowchart (PDF)](docs/pdf/FLOWCHART.pdf)
  - [Test Cases (PDF)](docs/pdf/TEST_CASES.pdf)
  - [Viva Q&A (PDF)](docs/pdf/VIVA.pdf)
  - [UI Navigation (PDF)](docs/pdf/UI_NAVIGATION.pdf)
- **Audit & Editable Markdown**:
  - [Documentation Audit](docs/DOCUMENTATION_AUDIT.md)
  - [Markdown Source Folder](docs/markdown/)

## Limitations

- Fixed capacity of 5 products (`PRODUCT_COUNT EQU 5`).
- In-memory storage only (no file/disk persistence).
- `PRINT_COLORED_STRING` uses `INT 21H / AH = 09H` (`07H` attribute) for EMU8086 responsiveness.

## Future Improvements

- Add disk file persistence via DOS `INT 21H` file handles (`3CH`, `3DH`, `3FH`, `40H`).
- Support dynamic product names and configurable reorder thresholds.

## Author Information

- **Student Name**: `[Insert Student Name]`
- **Registration / Roll No.**: `[Insert Registration / Roll Number]`
- **Course**: Computer Organization and Assembly Language (CCP)
- **Instructor**: `[Insert Instructor Name]`
