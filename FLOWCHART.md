# Flowcharts — CCP Warehouse Stock & Reorder Analysis System

## 1. Main Program & Menu Dispatch

```mermaid
flowchart TD
    A["Start (ORG 100H)"] --> B["Display Banner & Main Menu"]
    B --> C["Read Menu Choice (INT 21H / AH=01H)"]
    C --> D{"Choice?"}
    D -- "1" --> E["INPUT_STOCK"]
    D -- "2" --> F["DISPLAY_PRODUCT_REPORT"]
    D -- "3" --> G["DISPLAY_REORDER_REPORT"]
    D -- "4" --> H["DISPLAY_SUMMARY"]
    D -- "5" --> I["EXIT_PROGRAM (INT 21H / AH=4CH)"]
    D -- "Other" --> J["Print Invalid Choice Error"]
    E --> B
    F --> B
    G --> B
    H --> B
    J --> B
```

## 2. Stock Input, Validation & Reorder Warning (`INPUT_STOCK`)

```mermaid
flowchart TD
    S["index = 0"] --> L{"index < 5?"}
    L -- "No" --> DONE["DATA_ENTERED = 1, Return"]
    L -- "Yes" --> OFF["offset = index * 2 (SHL SI, 1)"]
    OFF --> IN_O["Input Opening Stock (INPUT_NUMBER)"]
    IN_O --> VAL_O{"Opening <= 100?"}
    VAL_O -- "No" --> ERR_O["Print Range Error (0-100)"] --> IN_O
    VAL_O -- "Yes" --> STO_O["OPENING[offset] = AX"]

    STO_O --> IN_R["Input Received Qty (INPUT_NUMBER)"]
    IN_R --> VAL_R{"Received <= 50?"}
    VAL_R -- "No" --> ERR_R["Print Range Error (0-50)"] --> IN_R
    VAL_R -- "Yes" --> STO_R["RECEIVED[offset] = AX"]

    STO_R --> AVAIL["available = OPENING[offset] + RECEIVED[offset]"]
    AVAIL --> IN_D["Input Dispatched Qty (INPUT_NUMBER)"]
    IN_D --> VAL_D1{"Dispatched <= 150?"}
    VAL_D1 -- "No" --> ERR_D1["Print Range Error (0-150)"] --> IN_D
    VAL_D1 -- "Yes" --> VAL_D2{"Dispatched <= available?"}
    VAL_D2 -- "No" --> ERR_D2["Print Underflow Error"] --> IN_D
    VAL_D2 -- "Yes" --> STO_D["DISPATCHED[offset] = AX"]

    STO_D --> CALC["CLOSING[offset] = Opening + Received - Dispatched"]
    CALC --> CHK{"CLOSING[offset] < 10?"}
    CHK -- "Yes" --> WARN["Print Reorder Warning for Product"] --> NEXT
    CHK -- "No" --> NEXT["index = index + 1"]
    NEXT --> L
```

## 3. Summary Generation (`GENERATE_SUMMARY`)

```mermaid
flowchart TD
    A["TOTAL=0, REORDER=0, MIN=CLOSING[0], MIN_PROD=1, index=0"] --> B{"index < 5?"}
    B -- "No" --> AVG["AVG_STOCK = TOTAL_STOCK / 5 (DIV BX)"] --> RET["Return"]
    B -- "Yes" --> C["val = CLOSING[index * 2]"]
    C --> D["TOTAL_STOCK += val"]
    D --> E{"val < 10?"}
    E -- "Yes" --> F["REORDER_COUNT += 1"] --> G
    E -- "No" --> G{"val < MIN_STOCK?"}
    G -- "Yes (Strictly Smaller)" --> H["MIN_STOCK = val, MIN_PROD = index + 1"] --> I
    G -- "No (Greater or Equal)" --> I["index += 1"]
    I --> B
```
