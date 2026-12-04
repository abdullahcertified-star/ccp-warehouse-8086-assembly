# UI Navigation Map — CCP Warehouse Management System

## 1. Screen Hierarchy & Navigation Flow

```mermaid
flowchart TD
    MAIN["Main Dashboard (DISPLAY_MAIN_MENU)"]
    S1["[1] Product Registration (INPUT_STOCK)"]
    S2["[2] Inventory Report (DISPLAY_PRODUCT_REPORT)"]
    S3["[3] Reorder Management (DISPLAY_REORDER_REPORT)"]
    S4["[4] Warehouse Analytics (DISPLAY_SUMMARY)"]
    S5["[5] About This System (DISPLAY_ABOUT)"]
    S0["[0] Exit Confirmation (CONFIRM_EXIT)"]
    EMPTY["Empty State Screen (DISPLAY_EMPTY_STATE)"]
    DOS["Exit to DOS (INT 21H / AH=4CH)"]

    MAIN -- "1" --> S1
    MAIN -- "2" --> S2
    MAIN -- "3" --> S3
    MAIN -- "4" --> S4
    MAIN -- "5" --> S5
    MAIN -- "0" --> S0

    S2 -- "ENTERED_COUNT == 0" --> EMPTY
    S3 -- "ENTERED_COUNT == 0" --> EMPTY
    S4 -- "ENTERED_COUNT == 0" --> EMPTY

    EMPTY -- "0" --> MAIN
    S2 -- "0" --> MAIN
    S3 -- "0" --> MAIN
    S4 -- "0" --> MAIN
    S5 -- "0" --> MAIN
    S0 -- "0 (Cancel)" --> MAIN
    S0 -- "1 (Confirm)" --> DOS
    S1 -- "Save / Cancel" --> MAIN
```

## 2. Consistent Keybindings

| Key | Context | Action |
| :--- | :--- | :--- |
| `1` – `5` | Main Dashboard | Open corresponding module |
| `0` | Main Dashboard | Open Exit Confirmation screen |
| `0` | Any Report / Analytics / About / Empty State | Back to Main Menu (`HANDLE_NAVIGATION`) |
| `1` / `0` | Validation Error during Stock Entry | `[1] Try Again` (same field) / `[0] Cancel Product Entry` |
| `ENTER` / `0` | Product Registration Summary | `[ENTER] Confirm & Save` / `[0] Cancel Product Entry` |
| `1` / `0` | All 5 Products Already Entered | `[1] Re-enter All 5 Products` / `[0] Back to Main Menu` |
| `1` / `0` | Exit Confirmation | `[1] Yes, Exit` / `[0] No, Return to Main Menu` |
