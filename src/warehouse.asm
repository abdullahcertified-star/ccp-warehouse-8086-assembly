; ============================================================================
; CCP WAREHOUSE STOCK & REORDER ANALYSIS SYSTEM
; 8086 Assembly Language (EMU8086 Compatible, COM Format)
ORG 100H

JMP MAIN

; ----------------------------------------------------------------------------
; CONSTANTS & BIOS COLOR ATTRIBUTES (Black Background = 0Xh)
; ----------------------------------------------------------------------------
PRODUCT_COUNT   EQU 5
REORDER_LIMIT   EQU 10

ATTR_NORMAL     EQU 07H     ; Light Gray on Black
ATTR_TITLE      EQU 0BH     ; Bright Cyan on Black
ATTR_HEADING    EQU 0FH     ; Bright White on Black
ATTR_SUCCESS    EQU 0AH     ; Bright Green on Black
ATTR_WARNING    EQU 0EH     ; Bright Yellow on Black
ATTR_ERROR      EQU 0CH     ; Bright Red on Black
ATTR_BORDER     EQU 03H     ; Cyan on Black
ATTR_HIGHLIGHT  EQU 30H     ; Black on Cyan

; ----------------------------------------------------------------------------
; DATA SECTION — STOCK ARRAYS & INTEGRITY STATE
; ----------------------------------------------------------------------------
; Word arrays (5 elements each, 2 bytes per element -> OFFSET = INDEX * 2)
OPENING         DW 5 DUP(0)
RECEIVED        DW 5 DUP(0)
DISPATCHED      DW 5 DUP(0)
CLOSING         DW 5 DUP(0)

; Data integrity tracking
ENTERED_COUNT   DW 0        ; Number of committed products (0..5)
PROD_VALID      DB 5 DUP(0) ; Per-product validity flag (0 = empty, 1 = valid)

; Temporary staging variables (prevents partial/cancelled writes to arrays)
TEMP_OPEN       DW 0
TEMP_RECV       DW 0
TEMP_DISP       DW 0
TEMP_AVAIL      DW 0
TEMP_CLOSING    DW 0

; Summary variables (populated by GENERATE_SUMMARY)
TOTAL_STOCK     DW 0
REORDER_COUNT   DW 0
MIN_STOCK       DW 0
MIN_PROD_NUM    DW 0
AVG_STOCK       DW 0

; UI state & buffered input
CURRENT_ATTR    DB ATTR_NORMAL
REENTER_MODE    DB 0        ; 1 = pending re-entry overwrite (preserved until Product 1 saved)
CRLF            DB 0DH, 0AH, '$'
IN_BUF          DB 7, 0, 7 DUP(0) ; DOS AH=0AH buffer: max 7, len, chars
ROW_BUF         DB 49 DUP(' '), 0DH, 0AH, '$' ; Single-call inventory row buffer

; ----------------------------------------------------------------------------
; UI BORDERS & SHARED NAVIGATION STRINGS
; ----------------------------------------------------------------------------
LINE_DOUBLE     DB '========================================================', 0DH, 0AH, '$'
LINE_SINGLE     DB '--------------------------------------------------------', 0DH, 0AH, '$'

NAV_BACK_PROMPT DB 0DH, 0AH, '  [0] Back to Main Menu', 0DH, 0AH
                DB '  [9] Exit Application', 0DH, 0AH, '  Select: $'
NAV_RETRY_CAN   DB 0DH, 0AH, '  [1] Try Again', 0DH, 0AH
                DB '  [0] Cancel Product Entry', 0DH, 0AH
                DB '  [9] Exit Application', 0DH, 0AH, '  Select: $'
NAV_CONF_SAVE   DB 0DH, 0AH, '  [ENTER] Confirm & Save', 0DH, 0AH
                DB '  [0] Cancel Product Entry', 0DH, 0AH
                DB '  [9] Exit Application', 0DH, 0AH, '  Select: $'
NAV_OVERWRITE   DB 0DH, 0AH, '  All 5 products are already recorded.', 0DH, 0AH
                DB '  [1] Re-enter All 5 Products', 0DH, 0AH
                DB '  [0] Back to Main Menu', 0DH, 0AH
                DB '  [9] Exit Application', 0DH, 0AH, '  Select: $'

SPLASH_TITLE1   DB 'WAREHOUSE MANAGEMENT SYSTEM$'
SPLASH_TITLE2   DB 'STOCK & INVENTORY CONTROL$'
SPLASH_TAG      DB '8086 INVENTORY CONTROL TERMINAL$'
SPLASH_READY    DB 'READY!$'

; ----------------------------------------------------------------------------
; MAIN DASHBOARD STRINGS
; ----------------------------------------------------------------------------
DASH_HDR_ALL    DB '========================================================', 0DH, 0AH
                DB '              WAREHOUSE MANAGEMENT SYSTEM', 0DH, 0AH
                DB '                STOCK & INVENTORY CONTROL', 0DH, 0AH
                DB '========================================================', 0DH, 0AH
                DB '  WAREHOUSE OVERVIEW', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '    PRODUCTS MANAGED       :  05', 0DH, 0AH
                DB '    PRODUCTS ENTERED       :  0$'

DASH_TAIL_READY DB ' / 05', 0DH, 0AH
                DB '    SYSTEM STATUS          :  READY', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '  MAIN MENU', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '    [1]  Enter Product Stock', 0DH, 0AH
                DB '    [2]  View Inventory Report', 0DH, 0AH
                DB '    [3]  Reorder Management', 0DH, 0AH
                DB '    [4]  Warehouse Analytics', 0DH, 0AH
                DB '    [5]  About This System', 0DH, 0AH
                DB '    [0]  Exit Application', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '    Select Option (0-5): $'

DASH_TAIL_ACT   DB ' / 05', 0DH, 0AH
                DB '    SYSTEM STATUS          :  ACTIVE', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '  MAIN MENU', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '    [1]  Enter Product Stock', 0DH, 0AH
                DB '    [2]  View Inventory Report', 0DH, 0AH
                DB '    [3]  Reorder Management', 0DH, 0AH
                DB '    [4]  Warehouse Analytics', 0DH, 0AH
                DB '    [5]  About This System', 0DH, 0AH
                DB '    [0]  Exit Application', 0DH, 0AH
                DB '  ----------------------------------------------------', 0DH, 0AH
                DB '    Select Option (0-5): $'

MSG_INVALID_OPT DB 0DH, 0AH, '  [ERROR] Invalid option. Press 0-5.', 0DH, 0AH, '$'
MSG_PRESS_KEY   DB '  Press any key to continue...$'

; ----------------------------------------------------------------------------
; STOCK ENTRY & VALIDATION STRINGS
; ----------------------------------------------------------------------------
HDR_PROD_REG    DB '========================================================', 0DH, 0AH
                DB '                  PRODUCT REGISTRATION                  ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'
LBL_PROD_NO     DB 0DH, 0AH, '  PRODUCT                 :  PRODUCT 0$'
LBL_OF_05       DB ' OF 05', 0DH, 0AH
                DB '  [B+Enter] Back to Menu  |  [Q+Enter] Exit', 0DH, 0AH, '$'
PRM_OPENING     DB 0DH, 0AH, '  OPENING STOCK (0-100)   :  $'
PRM_RECEIVED    DB 0DH, 0AH, '  RECEIVED QTY (0-50)     :  $'
PRM_DISPATCHED  DB 0DH, 0AH, '  DISPATCHED QTY (0-150)  :  $'
LBL_AVAIL       DB '  AVAILABLE STOCK         :  $'
LBL_CLOSING     DB 0DH, 0AH, '  CLOSING STOCK           :  $'

MSG_INVALID_NUM DB 0DH, 0AH, '  [ERROR] Invalid input. Enter digits (0-9) only: $'
MSG_EMPTY_NUM   DB 0DH, 0AH, '  [ERROR] Input cannot be empty. Enter a number: $'
MSG_OVERFLOW    DB 0DH, 0AH, '  [ERROR] Number too large (max 65535). Try again: $'
ERR_OPEN_RANGE  DB 0DH, 0AH, '  [ERROR] Opening stock must be between 0 and 100.', 0DH, 0AH, '$'
ERR_RECV_RANGE  DB 0DH, 0AH, '  [ERROR] Received quantity must be between 0 and 50.', 0DH, 0AH, '$'
ERR_DISP_RANGE  DB 0DH, 0AH, '  [ERROR] Dispatched quantity must be between 0 and 150.', 0DH, 0AH, '$'
ERR_DISP_UNDER  DB 0DH, 0AH, '  [ERROR] Dispatch cannot exceed available stock.', 0DH, 0AH, '$'

MSG_REORD_WARN  DB 0DH, 0AH, '  [WARNING] Closing stock is below reorder threshold.', 0DH, 0AH, '$'
MSG_CANCELLED   DB 0DH, 0AH, '  [INFO] Product entry cancelled.', 0DH, 0AH, '$'
MSG_SAVED       DB 0DH, 0AH, '  [OK] Product record saved.', 0DH, 0AH, '$'

; ----------------------------------------------------------------------------
; EMPTY STATE & REPORT STRINGS
; ----------------------------------------------------------------------------
HDR_INV_RPT     DB '========================================================', 0DH, 0AH
                DB '                    INVENTORY REPORT                    ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'
HDR_REO_MGT     DB '========================================================', 0DH, 0AH
                DB '                   REORDER MANAGEMENT                   ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'
HDR_ANALYTICS   DB '========================================================', 0DH, 0AH
                DB '                  WAREHOUSE ANALYTICS                   ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'
HDR_ABOUT       DB '========================================================', 0DH, 0AH
                DB '                   ABOUT THIS SYSTEM                    ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'
HDR_EXIT        DB '========================================================', 0DH, 0AH
                DB '                    EXIT APPLICATION                    ', 0DH, 0AH
                DB '========================================================', 0DH, 0AH, '$'

MSG_EMPTY_TITLE DB 0DH, 0AH, '  NO INVENTORY DATA AVAILABLE', 0DH, 0AH, '$'
MSG_EMPTY_DESC  DB 0DH, 0AH, '  No products have been registered yet.', 0DH, 0AH
                DB '  Select [1] Enter Product Stock from the Main Menu.', 0DH, 0AH, '$'

TBL_HDR         DB ' PRODUCT | OPEN | RECEIVED | DISPATCHED | CLOSING', 0DH, 0AH, '$'
TBL_SEP_COL     DB ' | $'
LBL_INV_STAT    DB 0DH, 0AH, '  INVENTORY STATUS', 0DH, 0AH, '$'
LBL_PROD_PFX    DB 0DH, 0AH, '  PRODUCT 0$'
LBL_STAT_NORM   DB ' : NORMAL$'
LBL_STAT_REO    DB ' : REORDER REQUIRED$'

LBL_REO_THRESH  DB 0DH, 0AH, '  REORDER THRESHOLD : BELOW 10 UNITS', 0DH, 0AH, '$'
LBL_REO_LIST    DB 0DH, 0AH, '  PRODUCTS REQUIRING RESTOCK', 0DH, 0AH, '$'
LBL_REO_STK     DB '       STOCK: $'
LBL_REO_TOT     DB '  TOTAL PRODUCTS REQUIRING RESTOCK: $'
LBL_REO_ACT     DB 0DH, 0AH, 0DH, 0AH, '  STATUS: ACTION REQUIRED', 0DH, 0AH, '$'
LBL_REO_OK      DB 0DH, 0AH, '  All entered products have sufficient stock (>= 10).', 0DH, 0AH
                DB '  STATUS: ALL STOCK LEVELS NORMAL', 0DH, 0AH, '$'

LBL_SUM_TOT     DB 0DH, 0AH, '  TOTAL CLOSING STOCK       : $'
LBL_SUM_REO     DB 0DH, 0AH, '  REORDER REQUIRED          : $'
LBL_SUM_LOW     DB 0DH, 0AH, '  LOWEST CLOSING STOCK      : $'
LBL_SUM_LOWP    DB 0DH, 0AH, '  LOWEST STOCK PRODUCT      : PRODUCT 0$'
LBL_SUM_AVG     DB 0DH, 0AH, '  AVERAGE CLOSING STOCK     : $'
LBL_UNITS       DB ' UNITS$'
LBL_PRODS       DB ' PRODUCTS$'
LBL_HEALTH_HDR  DB 0DH, 0AH, '  WAREHOUSE HEALTH', 0DH, 0AH, '$'
LBL_HEALTH_OK   DB 0DH, 0AH, '  STATUS: HEALTHY', 0DH, 0AH, '$'
LBL_HEALTH_REQ  DB 0DH, 0AH, '  STATUS: RESTOCK REQUIRED', 0DH, 0AH, '$'

ABOUT_BODY      DB 0DH, 0AH, '  WAREHOUSE STOCK & REORDER ANALYSIS SYSTEM', 0DH, 0AH, 0DH, 0AH
                DB '  Academic Project   : Computer Organization & Assembly', 0DH, 0AH
                DB '  Architecture       : Intel 8086 (16-bit)', 0DH, 0AH
                DB '  Environment        : EMU8086 (COM / ORG 100H)', 0DH, 0AH
                DB '  Language           : Genuine 8086 Assembly', 0DH, 0AH
                DB '  Managed Products   : 5', 0DH, 0AH
                DB '  Reorder Threshold  : 10 Units', 0DH, 0AH, '$'

EXIT_PROMPT     DB 0DH, 0AH, '  Are you sure you want to exit?', 0DH, 0AH, 0DH, 0AH
                DB '  [1] Yes, Exit', 0DH, 0AH
                DB '  [0] No, Return to Main Menu', 0DH, 0AH, 0DH, 0AH
                DB '  Thank you for using Warehouse Management System.', 0DH, 0AH, 0DH, 0AH
                DB '  Select: $'
MSG_EXIT_BYE    DB 0DH, 0AH, '  Session closed. Goodbye!', 0DH, 0AH, '$'

; ============================================================================
; MAIN PROCEDURE
; ============================================================================
MAIN PROC
    CALL SHOW_STARTUP

MAIN_LOOP:
    CALL DISPLAY_MAIN_MENU

    MOV AH, 07H             ; Read menu selection char (silent)
    INT 21H
    MOV BL, AL

    CMP BL, '1'
    JE  OPT_ENTER_STOCK
    CMP BL, '2'
    JE  OPT_PROD_REPORT
    CMP BL, '3'
    JE  OPT_REORDER_REPORT
    CMP BL, '4'
    JE  OPT_SUMMARY
    CMP BL, '5'
    JE  OPT_ABOUT
    CMP BL, '0'
    JE  OPT_EXIT

    LEA DX, MSG_INVALID_OPT
    CALL DISPLAY_ERROR_MESSAGE
    CALL WAIT_FOR_KEY
    JMP MAIN_LOOP

OPT_ENTER_STOCK:
    CALL INPUT_STOCK
    JMP MAIN_LOOP

OPT_PROD_REPORT:
    CALL DISPLAY_PRODUCT_REPORT
    JMP MAIN_LOOP

OPT_REORDER_REPORT:
    CALL DISPLAY_REORDER_REPORT
    JMP MAIN_LOOP

OPT_SUMMARY:
    CALL DISPLAY_SUMMARY
    JMP MAIN_LOOP

OPT_ABOUT:
    CALL DISPLAY_ABOUT
    JMP MAIN_LOOP

OPT_EXIT:
    CALL CONFIRM_EXIT
    JMP MAIN_LOOP
MAIN ENDP

; ============================================================================
; BIOS VIDEO & UI PRIMITIVES (INT 10H)
; ============================================================================

; ----------------------------------------------------------------------------
; CLEAR_SCREEN
; Clears the 80x25 screen with Dark Navy background (ATTR_NORMAL = 17H)
; and resets the cursor to row 0, col 0.
; Preserves: AX, BX, CX, DX
; ----------------------------------------------------------------------------
CLEAR_SCREEN PROC
    PUSH AX

    MOV AX, 0003H           ; Instant 80x25 clear (zero BIOS_ROM scroll loop)
    INT 10H

    POP AX
    RET
CLEAR_SCREEN ENDP

; ----------------------------------------------------------------------------
; SET_CURSOR_POSITION
; Positions BIOS text cursor on page 0.
; Input:     DH = row (0..24), DL = column (0..79)
; Preserves: AX, BX, DX
; ----------------------------------------------------------------------------
SET_CURSOR_POSITION PROC
    PUSH AX
    PUSH BX

    MOV AH, 02H
    XOR BH, BH
    INT 10H

    POP BX
    POP AX
    RET
SET_CURSOR_POSITION ENDP

; ----------------------------------------------------------------------------
; SET_TEXT_COLOR
; Sets the active text attribute byte used by PRINT_COLORED_STRING and
; PRINT_CHAR_ATTR.
; Input:     AL = BIOS color attribute byte
; Preserves: AX
; ----------------------------------------------------------------------------
SET_TEXT_COLOR PROC
    MOV CURRENT_ATTR, AL
    RET
SET_TEXT_COLOR ENDP

; ----------------------------------------------------------------------------
; PRINT_CHAR_ATTR
; Prints a single character in AL using fast DOS INT 21H / AH=02H.
; Input:     AL = ASCII character
; Preserves: AX, DX
; ----------------------------------------------------------------------------
PRINT_CHAR_ATTR PROC
    PUSH AX
    PUSH DX

    MOV DL, AL
    MOV AH, 02H
    INT 21H

    POP DX
    POP AX
    RET
PRINT_CHAR_ATTR ENDP

; ----------------------------------------------------------------------------
; PRINT_COLORED_STRING
; Prints a '$'-terminated string at DX in a single DOS INT 21H / AH=09H call.
; Input:     DX = offset of '$'-terminated string
; Preserves: AX
; ----------------------------------------------------------------------------
PRINT_COLORED_STRING PROC
    PUSH AX

    MOV AH, 09H
    INT 21H

    POP AX
    RET
PRINT_COLORED_STRING ENDP

; ----------------------------------------------------------------------------
; PRINT_NEWLINE
; Prints CR + LF to console.
; Preserves: AX, DX
; ----------------------------------------------------------------------------
PRINT_NEWLINE PROC
    PUSH AX
    PUSH DX

    LEA DX, CRLF
    CALL PRINT_COLORED_STRING

    POP DX
    POP AX
    RET
PRINT_NEWLINE ENDP

; ----------------------------------------------------------------------------
; DRAW_BORDER / DRAW_SEPARATOR / DRAW_HEADER
; Instant DOS INT 21H / AH=09H border drawing (zero animation).
; ----------------------------------------------------------------------------
DRAW_BORDER PROC
    PUSH AX
    PUSH DX

    LEA DX, LINE_DOUBLE
    MOV AH, 09H
    INT 21H

    POP DX
    POP AX
    RET
DRAW_BORDER ENDP

DRAW_SEPARATOR PROC
    PUSH AX
    PUSH DX

    LEA DX, LINE_SINGLE
    MOV AH, 09H
    INT 21H

    POP DX
    POP AX
    RET
DRAW_SEPARATOR ENDP

; Input: DX = offset of framed header string
DRAW_HEADER PROC
    PUSH AX
    CALL CLEAR_SCREEN
    MOV AH, 09H
    INT 21H
    POP AX
    RET
DRAW_HEADER ENDP

; ----------------------------------------------------------------------------
; FEEDBACK MESSAGE HELPERS (Success=Green, Warning=Yellow, Error=Red)
; Input: DX = offset of '$'-terminated message
; ----------------------------------------------------------------------------
DISPLAY_SUCCESS_MESSAGE PROC
    PUSH AX
    MOV AL, ATTR_SUCCESS
    CALL SET_TEXT_COLOR
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    POP AX
    RET
DISPLAY_SUCCESS_MESSAGE ENDP

DISPLAY_WARNING_MESSAGE PROC
    PUSH AX
    MOV AL, ATTR_WARNING
    CALL SET_TEXT_COLOR
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    POP AX
    RET
DISPLAY_WARNING_MESSAGE ENDP

DISPLAY_ERROR_MESSAGE PROC
    PUSH AX
    MOV AL, ATTR_ERROR
    CALL SET_TEXT_COLOR
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    POP AX
    RET
DISPLAY_ERROR_MESSAGE ENDP

; ----------------------------------------------------------------------------
; WAIT_FOR_KEY / HANDLE_NAVIGATION
; ----------------------------------------------------------------------------
WAIT_FOR_KEY PROC
    PUSH AX
    PUSH DX
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    LEA DX, MSG_PRESS_KEY
    CALL PRINT_COLORED_STRING
    MOV AH, 07H             ; Silent key wait
    INT 21H
    POP DX
    POP AX
    RET
WAIT_FOR_KEY ENDP

; Waits until user presses '0' to return to Main Menu (silent on invalid keys)
HANDLE_NAVIGATION PROC
    PUSH AX
    PUSH DX
    MOV AL, ATTR_BORDER
    CALL SET_TEXT_COLOR
    LEA DX, NAV_BACK_PROMPT
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

HN_LOOP:
    MOV AH, 07H             ; Silent key read
    INT 21H
    CMP AL, '0'
    JE  HN_DONE
    CMP AL, '9'
    JNE HN_LOOP
    CALL CONFIRM_EXIT

HN_DONE:
    POP DX
    POP AX
    RET
HANDLE_NAVIGATION ENDP

; ----------------------------------------------------------------------------
; SHOW_STARTUP
; Cool, colored 5-second startup splash using BIOS INT 10H & INT 1AH.
; 20 solid-block steps x 4 ticks (~4.4s) + "READY!" hold 11 ticks (~0.6s) = ~5s.
; ----------------------------------------------------------------------------
SHOW_STARTUP PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL CLEAR_SCREEN

    ; Top Cyan border (row 7, col 15, 50 '=' chars)
    MOV DH, 7
    MOV DL, 15
    CALL SET_CURSOR_POSITION
    MOV AH, 09H
    MOV AL, '='
    XOR BH, BH
    MOV BL, ATTR_BORDER     ; 03H Cyan
    MOV CX, 50
    INT 10H

    ; Title lines (rows 8-9)
    MOV DH, 8
    MOV DL, 26
    CALL SET_CURSOR_POSITION
    LEA DX, SPLASH_TITLE1
    MOV AH, 09H
    INT 21H

    MOV DH, 9
    MOV DL, 27
    CALL SET_CURSOR_POSITION
    LEA DX, SPLASH_TITLE2
    MOV AH, 09H
    INT 21H

    ; Bottom Cyan border (row 10, col 15, 50 '=' chars)
    MOV DH, 10
    MOV DL, 15
    CALL SET_CURSOR_POSITION
    MOV AH, 09H
    MOV AL, '='
    XOR BH, BH
    MOV BL, ATTR_BORDER
    MOV CX, 50
    INT 10H

    ; Tagline (row 12, col 24)
    MOV DH, 12
    MOV DL, 24
    CALL SET_CURSOR_POSITION
    LEA DX, SPLASH_TAG
    MOV AH, 09H
    INT 21H

    ; Progress bar brackets & shaded track at row 14, col 28: [....................]
    MOV DH, 14
    MOV DL, 28
    CALL SET_CURSOR_POSITION
    MOV DL, '['
    MOV AH, 02H
    INT 21H

    MOV DH, 14
    MOV DL, 29
    CALL SET_CURSOR_POSITION
    MOV AH, 09H
    MOV AL, 0B0H            ; Shaded track block
    XOR BH, BH
    MOV BL, ATTR_BORDER     ; Cyan track
    MOV CX, 20
    INT 10H

    MOV DH, 14
    MOV DL, 49
    CALL SET_CURSOR_POSITION
    MOV DL, ']'
    MOV AH, 02H
    INT 21H

    ; Animate 20 Bright Cyan solid blocks (0DBH) across cols 29..48
    MOV SI, 29              ; SI = current column (29..48)
SS_BAR_LOOP:
    ; Wait 4 BIOS clock ticks (~0.22 sec per block -> 20 * 0.22 = ~4.4 sec)
    MOV AH, 00H
    INT 1AH
    ADD DX, 4
    MOV DI, DX

SS_WAIT_TICK:
    MOV AH, 00H
    INT 1AH
    CMP DX, DI
    JB  SS_WAIT_TICK

    ; Draw 1 Bright Cyan solid block at (row 14, col SI)
    MOV DH, 14
    MOV AX, SI
    MOV DL, AL
    CALL SET_CURSOR_POSITION

    MOV AH, 09H
    MOV AL, 0DBH            ; Solid block
    XOR BH, BH
    MOV BL, ATTR_TITLE      ; 0BH Bright Cyan
    MOV CX, 1
    INT 10H

    INC SI
    CMP SI, 49
    JB  SS_BAR_LOOP

    ; Print "READY!" in Bright Green at row 16, col 37
    MOV DH, 16
    MOV DL, 37
    CALL SET_CURSOR_POSITION
    MOV AH, 09H
    MOV AL, ' '
    XOR BH, BH
    MOV BL, ATTR_SUCCESS    ; 0AH Bright Green
    MOV CX, 6
    INT 10H
    LEA DX, SPLASH_READY
    MOV AH, 09H
    INT 21H

    ; Hold ~11 ticks (~0.6 sec) so total splash = ~5.0 seconds
    MOV AH, 00H
    INT 1AH
    ADD DX, 11
    MOV DI, DX
SS_HOLD_TICK:
    MOV AH, 00H
    INT 1AH
    CMP DX, DI
    JB  SS_HOLD_TICK

    ; Clear splash attributes once before entering MAIN_LOOP
    MOV AX, 0600H
    MOV BH, ATTR_NORMAL
    XOR CX, CX
    MOV DX, 184FH
    INT 10H

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
SHOW_STARTUP ENDP

; ----------------------------------------------------------------------------
; DISPLAY_EMPTY_STATE
; Shown when reports/analytics are opened before any product is saved.
; ----------------------------------------------------------------------------
DISPLAY_EMPTY_STATE PROC
    PUSH AX
    PUSH DX

    MOV AL, ATTR_WARNING
    CALL SET_TEXT_COLOR
    LEA DX, MSG_EMPTY_TITLE
    CALL PRINT_COLORED_STRING

    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    LEA DX, MSG_EMPTY_DESC
    CALL PRINT_COLORED_STRING

    CALL HANDLE_NAVIGATION

    POP DX
    POP AX
    RET
DISPLAY_EMPTY_STATE ENDP

; ============================================================================
; MAIN DASHBOARD, ABOUT & EXIT SCREENS
; ============================================================================

; ----------------------------------------------------------------------------
; DISPLAY_MAIN_MENU
; Renders the dark-navy warehouse dashboard with real ENTERED_COUNT status.
; Preserves: AX, DX
; ----------------------------------------------------------------------------
DISPLAY_MAIN_MENU PROC
    PUSH AX
    PUSH DX

    CALL CLEAR_SCREEN

    LEA DX, DASH_HDR_ALL
    MOV AH, 09H
    INT 21H

    MOV AX, ENTERED_COUNT
    CALL DISPLAY_NUMBER

    CMP ENTERED_COUNT, 0
    JE  DMM_READY
    LEA DX, DASH_TAIL_ACT
    JMP DMM_PRINT_TAIL
DMM_READY:
    LEA DX, DASH_TAIL_READY
DMM_PRINT_TAIL:
    MOV AH, 09H
    INT 21H

    POP DX
    POP AX
    RET
DISPLAY_MAIN_MENU ENDP

; ----------------------------------------------------------------------------
; DISPLAY_ABOUT
; Displays project metadata and returns on [0].
; ----------------------------------------------------------------------------
DISPLAY_ABOUT PROC
    PUSH AX
    PUSH DX

    LEA DX, HDR_ABOUT
    CALL DRAW_HEADER

    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    LEA DX, ABOUT_BODY
    CALL PRINT_COLORED_STRING

    CALL DRAW_SEPARATOR
    CALL HANDLE_NAVIGATION

    POP DX
    POP AX
    RET
DISPLAY_ABOUT ENDP

; ----------------------------------------------------------------------------
; CONFIRM_EXIT / EXIT_PROGRAM
; Asks for confirmation ([1] Yes, [0] No) before terminating via INT 21H/4CH.
; ----------------------------------------------------------------------------
CONFIRM_EXIT PROC
    PUSH AX
    PUSH DX

    LEA DX, HDR_EXIT
    CALL DRAW_HEADER

    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, EXIT_PROMPT
    CALL PRINT_COLORED_STRING

    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

CE_LOOP:
    MOV AH, 07H
    INT 21H

    CMP AL, '1'
    JE  CE_YES
    CMP AL, '0'
    JE  CE_NO
    JMP CE_LOOP

CE_YES:
    CALL EXIT_PROGRAM

CE_NO:
    POP DX
    POP AX
    RET
CONFIRM_EXIT ENDP

EXIT_PROGRAM PROC
    LEA DX, MSG_EXIT_BYE
    CALL DISPLAY_SUCCESS_MESSAGE

    MOV AH, 4CH
    INT 21H
EXIT_PROGRAM ENDP

; ============================================================================
; DECIMAL INPUT & OUTPUT PROCEDURES
; ============================================================================

; ----------------------------------------------------------------------------
; INPUT_NUMBER
; Uses DOS buffered input (INT 21H / AH=0AH) so EMU8086 does not spin in a
; per-digit register loop while the user types. Supports native Backspace.
; Supports 'B'/'b' (Back, CF=1) and 'Q'/'q' (Exit confirmation).
; Output:    AX = parsed unsigned 16-bit integer (0..65535), CF=0 (or CF=1 cancel)
; Preserves: BX, CX, DX, SI, DI
; ----------------------------------------------------------------------------
INPUT_NUMBER PROC
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

IN_NUM_RESET:
    MOV BYTE PTR IN_BUF+1, 0
    LEA DX, IN_BUF
    MOV AH, 0AH             ; Buffered line input (no per-keystroke loop)
    INT 21H

    XOR CX, CX
    MOV CL, IN_BUF+1        ; CL = number of chars entered
    CMP CL, 0
    JNE IN_NUM_CHK_CMD
    LEA DX, MSG_EMPTY_NUM
    CALL DISPLAY_ERROR_MESSAGE
    JMP IN_NUM_RESET

IN_NUM_CHK_CMD:
    CMP CL, 1
    JNE IN_NUM_PARSE
    MOV AL, IN_BUF[2]
    CMP AL, 'b'
    JE  IN_NUM_DO_BACK
    CMP AL, 'B'
    JE  IN_NUM_DO_BACK
    CMP AL, 'q'
    JE  IN_NUM_DO_QUIT
    CMP AL, 'Q'
    JNE IN_NUM_PARSE
IN_NUM_DO_QUIT:
    JMP IN_NUM_EXIT_APP
IN_NUM_DO_BACK:
    JMP IN_NUM_CANCEL

IN_NUM_PARSE:
    XOR BX, BX              ; BX = accumulated value
    XOR SI, SI              ; SI = buffer index 0..CL-1

IN_NUM_LOOP:
    MOV AL, IN_BUF[SI+2]
    CMP AL, '0'
    JB  IN_NUM_INVALID
    CMP AL, '9'
    JA  IN_NUM_INVALID

    SUB AL, '0'
    XOR AH, AH
    MOV DI, AX              ; DI = current digit

    CMP BX, 6553
    JA  IN_NUM_OVERFLOW

    MOV AX, BX
    PUSH DX
    MOV DX, 10
    MUL DX                  ; DX:AX = BX * 10
    JC  IN_NUM_OVF_POP
    CMP DX, 0
    JNE IN_NUM_OVF_POP
    POP DX

    ADD AX, DI
    JC  IN_NUM_OVERFLOW
    MOV BX, AX

    INC SI
    CMP SI, CX
    JB  IN_NUM_LOOP

    MOV AX, BX
    CLC
    JMP IN_NUM_RET

IN_NUM_OVF_POP:
    POP DX
IN_NUM_OVERFLOW:
    LEA DX, MSG_OVERFLOW
    CALL DISPLAY_ERROR_MESSAGE
    JMP IN_NUM_RESET

IN_NUM_INVALID:
    LEA DX, MSG_INVALID_NUM
    CALL DISPLAY_ERROR_MESSAGE
    JMP IN_NUM_RESET

IN_NUM_EXIT_APP:
    CALL CONFIRM_EXIT

IN_NUM_CANCEL:
    STC

IN_NUM_RET:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET
INPUT_NUMBER ENDP

; ----------------------------------------------------------------------------
; DISPLAY_NUMBER
; Displays an unsigned 16-bit integer in decimal using CURRENT_ATTR.
; Input:     AX = unsigned 16-bit integer
; Preserves: AX, BX, CX, DX
; ----------------------------------------------------------------------------
DISPLAY_NUMBER PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    XOR CX, CX
    MOV BX, 10

DISP_DIV_LOOP:
    XOR DX, DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX, 0
    JNE DISP_DIV_LOOP

DISP_PRINT_LOOP:
    POP DX
    MOV AL, DL
    ADD AL, '0'
    CALL PRINT_CHAR_ATTR
    LOOP DISP_PRINT_LOOP

    POP DX
    POP CX
    POP BX
    POP AX
    RET
DISPLAY_NUMBER ENDP

; ============================================================================
; STOCK ENTRY, STAGING, VALIDATION & CALCULATION
; ============================================================================

; Helper: prompts [1] Try Again / [0] Cancel Product Entry
; Output: CF = 0 if Retry ('1'), CF = 1 if Cancel ('0')
PROMPT_RETRY_CANCEL PROC
    PUSH AX
    PUSH DX
    MOV AL, ATTR_BORDER
    CALL SET_TEXT_COLOR
    LEA DX, NAV_RETRY_CAN
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

PRC_ASK:
    MOV AH, 07H
    INT 21H
    CMP AL, '1'
    JE  PRC_RETRY
    CMP AL, '0'
    JE  PRC_CANCEL
    CMP AL, '9'
    JNE PRC_ASK
    CALL CONFIRM_EXIT
    JMP PRC_CANCEL
PRC_RETRY:
    CLC
    POP DX
    POP AX
    RET
PRC_CANCEL:
    STC
    POP DX
    POP AX
    RET
PROMPT_RETRY_CANCEL ENDP

; ----------------------------------------------------------------------------
; INPUT_STOCK
; Registers products sequentially from ENTERED_COUNT up to 5.
; Uses staging variables (TEMP_*) so cancellation never corrupts arrays.
; Retains previously accepted fields when retrying Dispatch.
; Preserves: AX, BX, CX, DX, SI, DI
; ----------------------------------------------------------------------------
INPUT_STOCK PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; If all 5 already entered, ask before overwriting
    CMP ENTERED_COUNT, PRODUCT_COUNT
    JB  IS_START
    LEA DX, HDR_PROD_REG
    CALL DRAW_HEADER
    MOV AL, ATTR_WARNING
    CALL SET_TEXT_COLOR
    LEA DX, NAV_OVERWRITE
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

IS_FULL_ASK:
    MOV AH, 07H
    INT 21H
    CMP AL, '0'
    JNE IS_CHK_EXIT9
    JMP IS_EXIT
IS_CHK_EXIT9:
    CMP AL, '9'
    JNE IS_CHK_REENTER
    CALL CONFIRM_EXIT
    JMP IS_EXIT
IS_CHK_REENTER:
    CMP AL, '1'
    JNE IS_FULL_ASK
    MOV REENTER_MODE, 1     ; Defer clearing ENTERED_COUNT until Product 1 commits
    XOR DI, DI
    JMP IS_LOOP

IS_START:
    MOV REENTER_MODE, 0
    MOV DI, ENTERED_COUNT   ; Resume from next un-entered product (0..4)

IS_LOOP:
    LEA DX, HDR_PROD_REG
    CALL DRAW_HEADER

    ; Show prominent Product 0X of 05 header
    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_PROD_NO
    CALL PRINT_COLORED_STRING
    MOV AX, DI
    INC AX
    CALL DISPLAY_NUMBER
    LEA DX, LBL_OF_05
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

    ; 1. Opening Stock (0..100)
IS_OPEN_RETRY:
    LEA DX, PRM_OPENING
    CALL PRINT_COLORED_STRING
    CALL INPUT_NUMBER
    JNC IS_OPEN_VAL
    JMP IS_CANCELLED
IS_OPEN_VAL:
    CALL VALIDATE_OPENING
    JNC IS_OPEN_OK
    CALL PROMPT_RETRY_CANCEL
    JNC IS_OPEN_RETRY
    JMP IS_CANCELLED
IS_OPEN_OK:
    MOV TEMP_OPEN, AX

    ; 2. Received Quantity (0..50)
IS_RECV_RETRY:
    LEA DX, PRM_RECEIVED
    CALL PRINT_COLORED_STRING
    CALL INPUT_NUMBER
    JNC IS_RECV_VAL
    JMP IS_CANCELLED
IS_RECV_VAL:
    CALL VALIDATE_RECEIVED
    JNC IS_RECV_OK
    CALL PROMPT_RETRY_CANCEL
    JNC IS_RECV_RETRY
    JMP IS_CANCELLED
IS_RECV_OK:
    MOV TEMP_RECV, AX

    ; Compute available stock (retained across dispatch retries)
    MOV BX, TEMP_OPEN
    ADD BX, TEMP_RECV
    MOV TEMP_AVAIL, BX

    ; 3. Dispatched Quantity (0..150 and <= TEMP_AVAIL)
IS_DISP_RETRY:
    LEA DX, PRM_DISPATCHED
    CALL PRINT_COLORED_STRING
    CALL INPUT_NUMBER
    JNC IS_DISP_VAL
    JMP IS_CANCELLED
IS_DISP_VAL:
    MOV BX, TEMP_AVAIL
    CALL VALIDATE_DISPATCH
    JNC IS_DISP_OK
    CALL PROMPT_RETRY_CANCEL
    JNC IS_DISP_RETRY
    JMP IS_CANCELLED
IS_DISP_OK:
    MOV TEMP_DISP, AX

    ; 4. Calculate Closing Stock in staging (TEMP_CLOSING)
    MOV AX, TEMP_AVAIL
    SUB AX, TEMP_DISP
    MOV TEMP_CLOSING, AX

    CALL PRINT_NEWLINE
    CALL DRAW_SEPARATOR

    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_AVAIL
    CALL PRINT_COLORED_STRING
    MOV AX, TEMP_AVAIL
    CALL DISPLAY_NUMBER

    LEA DX, LBL_CLOSING
    CALL PRINT_COLORED_STRING
    MOV AX, TEMP_CLOSING
    CALL DISPLAY_NUMBER
    CALL PRINT_NEWLINE
    CALL DRAW_SEPARATOR

    ; Immediate reorder warning if TEMP_CLOSING < 10
    MOV AX, TEMP_CLOSING
    CALL CHECK_REORDER

    ; 5. Confirm & Save or Cancel
    MOV AL, ATTR_BORDER
    CALL SET_TEXT_COLOR
    LEA DX, NAV_CONF_SAVE
    CALL PRINT_COLORED_STRING
    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

IS_CONF_ASK:
    MOV AH, 07H
    INT 21H
    CMP AL, '0'
    JE  IS_CANCELLED
    CMP AL, 'b'
    JE  IS_CANCELLED
    CMP AL, 'B'
    JE  IS_CANCELLED
    CMP AL, '9'
    JNE IS_CONF_CHK_OK
    CALL CONFIRM_EXIT
    JMP IS_EXIT
IS_CONF_CHK_OK:
    CMP AL, 0DH             ; Enter confirms
    JE  IS_COMMIT
    CMP AL, '1'
    JNE IS_CONF_ASK

IS_COMMIT:
    ; If re-entering all 5, reset ENTERED_COUNT only now that Product 1 is committed
    CMP REENTER_MODE, 1
    JNE IS_COMMIT_STORE
    MOV ENTERED_COUNT, 0
    MOV REENTER_MODE, 0

IS_COMMIT_STORE:
    ; Commit staging values to word arrays at OFFSET = DI * 2
    MOV SI, DI
    SHL SI, 1
    MOV AX, TEMP_OPEN
    MOV OPENING[SI], AX
    MOV AX, TEMP_RECV
    MOV RECEIVED[SI], AX
    MOV AX, TEMP_DISP
    MOV DISPATCHED[SI], AX
    CALL CALCULATE_STOCK    ; Stores CLOSING[SI] = OPENING + RECEIVED - DISPATCHED

    MOV PROD_VALID[DI], 1
    INC ENTERED_COUNT

    LEA DX, MSG_SAVED
    CALL DISPLAY_SUCCESS_MESSAGE
    CALL WAIT_FOR_KEY

    INC DI
    CMP DI, PRODUCT_COUNT
    JAE IS_EXIT
    JMP IS_LOOP

IS_CANCELLED:
    MOV REENTER_MODE, 0
    JMP IS_EXIT

IS_EXIT:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
INPUT_STOCK ENDP

; ----------------------------------------------------------------------------
; VALIDATE_OPENING / VALIDATE_RECEIVED / VALIDATE_DISPATCH
; ----------------------------------------------------------------------------
VALIDATE_OPENING PROC
    CMP AX, 100
    JA  VAL_OPEN_ERR
    CLC
    RET
VAL_OPEN_ERR:
    PUSH AX
    PUSH DX
    LEA DX, ERR_OPEN_RANGE
    CALL DISPLAY_ERROR_MESSAGE
    POP DX
    POP AX
    STC
    RET
VALIDATE_OPENING ENDP

VALIDATE_RECEIVED PROC
    CMP AX, 50
    JA  VAL_RECV_ERR
    CLC
    RET
VAL_RECV_ERR:
    PUSH AX
    PUSH DX
    LEA DX, ERR_RECV_RANGE
    CALL DISPLAY_ERROR_MESSAGE
    POP DX
    POP AX
    STC
    RET
VALIDATE_RECEIVED ENDP

VALIDATE_DISPATCH PROC
    CMP AX, 150
    JA  VAL_DISP_RANGE_ERR
    CMP AX, BX
    JA  VAL_DISP_UNDER_ERR
    CLC
    RET
VAL_DISP_RANGE_ERR:
    PUSH AX
    PUSH DX
    LEA DX, ERR_DISP_RANGE
    CALL DISPLAY_ERROR_MESSAGE
    POP DX
    POP AX
    STC
    RET
VAL_DISP_UNDER_ERR:
    PUSH AX
    PUSH DX
    LEA DX, ERR_DISP_UNDER
    CALL DISPLAY_ERROR_MESSAGE
    POP DX
    POP AX
    STC
    RET
VALIDATE_DISPATCH ENDP

; ----------------------------------------------------------------------------
; CALCULATE_STOCK
; Computes Closing Stock = OPENING[SI] + RECEIVED[SI] - DISPATCHED[SI]
; and stores it in CLOSING[SI].
; Input: SI = byte offset (PRODUCT_INDEX * 2)
; ----------------------------------------------------------------------------
CALCULATE_STOCK PROC
    MOV AX, OPENING[SI]
    ADD AX, RECEIVED[SI]
    SUB AX, DISPATCHED[SI]
    MOV CLOSING[SI], AX
    RET
CALCULATE_STOCK ENDP

; ----------------------------------------------------------------------------
; CHECK_REORDER
; Displays warning if AX < 10 (no warning at 10 or above).
; Input: AX = closing stock
; ----------------------------------------------------------------------------
CHECK_REORDER PROC
    CMP AX, REORDER_LIMIT
    JAE CHK_REORD_OK
    PUSH AX
    PUSH DX
    LEA DX, MSG_REORD_WARN
    CALL DISPLAY_WARNING_MESSAGE
    POP DX
    POP AX
CHK_REORD_OK:
    RET
CHECK_REORDER ENDP

; ============================================================================
; SUMMARY, INVENTORY REPORT & REORDER MANAGEMENT
; ============================================================================

; ----------------------------------------------------------------------------
; GENERATE_SUMMARY
; Computes TOTAL_STOCK, REORDER_COUNT, MIN_STOCK, MIN_PROD_NUM, AVG_STOCK
; across all ENTERED_COUNT committed products (1..5).
; Preserves earliest product number on ties (JAE skips equal values).
; Preserves: AX, BX, CX, DX, SI, DI
; ----------------------------------------------------------------------------
GENERATE_SUMMARY PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV TOTAL_STOCK, 0
    MOV REORDER_COUNT, 0

    MOV AX, CLOSING[0]
    MOV MIN_STOCK, AX
    MOV MIN_PROD_NUM, 1

    XOR DI, DI

GEN_SUM_LOOP:
    MOV SI, DI
    SHL SI, 1
    MOV AX, CLOSING[SI]

    ADD TOTAL_STOCK, AX

    CMP AX, REORDER_LIMIT
    JAE GEN_SUM_NOT_LOW
    INC REORDER_COUNT

GEN_SUM_NOT_LOW:
    CMP AX, MIN_STOCK
    JAE GEN_SUM_NOT_MIN
    MOV MIN_STOCK, AX
    MOV BX, DI
    INC BX
    MOV MIN_PROD_NUM, BX

GEN_SUM_NOT_MIN:
    INC DI
    CMP DI, ENTERED_COUNT
    JB  GEN_SUM_LOOP

    ; Integer average = TOTAL_STOCK / ENTERED_COUNT (remainder discarded)
    MOV AX, TOTAL_STOCK
    XOR DX, DX
    MOV BX, ENTERED_COUNT
    DIV BX
    MOV AVG_STOCK, AX

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
GENERATE_SUMMARY ENDP

; ----------------------------------------------------------------------------
; PRINT_SPACES / PRINT_PADDED_NUM
; ----------------------------------------------------------------------------
PRINT_SPACES PROC
    PUSH AX
    PUSH CX
    PUSH DX

    CMP CX, 0
    JE  PSPC_DONE
PSPC_LOOP:
    MOV AL, ' '
    CALL PRINT_CHAR_ATTR
    LOOP PSPC_LOOP
PSPC_DONE:
    POP DX
    POP CX
    POP AX
    RET
PRINT_SPACES ENDP

PRINT_PADDED_NUM PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV BX, 1
    CMP AX, 10
    JB  PPN_PAD
    INC BX
    CMP AX, 100
    JB  PPN_PAD
    INC BX

PPN_PAD:
    SUB CX, BX
    JBE PPN_PRINT_VAL
    CALL PRINT_SPACES

PPN_PRINT_VAL:
    CALL DISPLAY_NUMBER

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_PADDED_NUM ENDP

; ----------------------------------------------------------------------------
; WRITE_NUM_TO_BUF
; Writes unsigned integer AX right-aligned into ROW_BUF ending at [DI].
; Input:     AX = number (0..65535), DI = rightmost byte offset in ROW_BUF
; Preserves: AX, BX, DX, DI
; ----------------------------------------------------------------------------
WRITE_NUM_TO_BUF PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH DI

    MOV BX, 10
WNB_LOOP:
    XOR DX, DX
    DIV BX
    ADD DL, '0'
    MOV [DI], DL
    DEC DI
    CMP AX, 0
    JNE WNB_LOOP

    POP DI
    POP DX
    POP BX
    POP AX
    RET
WRITE_NUM_TO_BUF ENDP

; ----------------------------------------------------------------------------
; DISPLAY_PRODUCT_REPORT
; Displays aligned table of ENTERED_COUNT committed products + color statuses.
; Formats each row in ROW_BUF and prints in 1 INT 21H / AH=09H call.
; ----------------------------------------------------------------------------
DISPLAY_PRODUCT_REPORT PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    LEA DX, HDR_INV_RPT
    CALL DRAW_HEADER

    CMP ENTERED_COUNT, 0
    JNE DPR_READY
    CALL DISPLAY_EMPTY_STATE
    JMP DPR_EXIT

DPR_READY:
    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, TBL_HDR
    CALL PRINT_COLORED_STRING
    CALL DRAW_SEPARATOR

    XOR DI, DI

DPR_LOOP:
    MOV SI, DI
    SHL SI, 1

    PUSH DI                 ; Save product index

    ; Clear ROW_BUF[0..48] with spaces
    CLD
    MOV CX, 49
    MOV AL, ' '
    LEA DI, ROW_BUF
    REP STOSB

    ; Place column separators '|' matching TBL_HDR
    MOV BYTE PTR ROW_BUF[9], '|'
    MOV BYTE PTR ROW_BUF[16], '|'
    MOV BYTE PTR ROW_BUF[27], '|'
    MOV BYTE PTR ROW_BUF[40], '|'

    ; Col 1: Product "0X" at [3..4]
    POP DI
    PUSH DI
    MOV AX, DI
    INC AX
    ADD AL, '0'
    MOV BYTE PTR ROW_BUF[3], '0'
    MOV ROW_BUF[4], AL

    ; Col 2: OPEN (right-aligned at [14])
    MOV AX, OPENING[SI]
    LEA DI, ROW_BUF[14]
    CALL WRITE_NUM_TO_BUF

    ; Col 3: RECEIVED (right-aligned at [25])
    MOV AX, RECEIVED[SI]
    LEA DI, ROW_BUF[25]
    CALL WRITE_NUM_TO_BUF

    ; Col 4: DISPATCHED (right-aligned at [38])
    MOV AX, DISPATCHED[SI]
    LEA DI, ROW_BUF[38]
    CALL WRITE_NUM_TO_BUF

    ; Col 5: CLOSING (right-aligned at [48])
    MOV AX, CLOSING[SI]
    LEA DI, ROW_BUF[48]
    CALL WRITE_NUM_TO_BUF

    ; Print entire row in 1 single DOS call
    LEA DX, ROW_BUF
    MOV AH, 09H
    INT 21H

    POP DI                  ; Restore product index

    INC DI
    CMP DI, ENTERED_COUNT
    JAE DPR_STATUS_SEC
    JMP DPR_LOOP

DPR_STATUS_SEC:
    CALL DRAW_SEPARATOR
    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_INV_STAT
    CALL PRINT_COLORED_STRING

    XOR DI, DI
DPR_STAT_LOOP:
    MOV SI, DI
    SHL SI, 1

    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR
    LEA DX, LBL_PROD_PFX
    CALL PRINT_COLORED_STRING
    MOV AX, DI
    INC AX
    CALL DISPLAY_NUMBER

    MOV AX, CLOSING[SI]
    CMP AX, REORDER_LIMIT
    JB  DPR_ST_LOW
    LEA DX, LBL_STAT_NORM
    CALL DISPLAY_SUCCESS_MESSAGE
    JMP DPR_ST_NEXT
DPR_ST_LOW:
    LEA DX, LBL_STAT_REO
    CALL DISPLAY_WARNING_MESSAGE
DPR_ST_NEXT:
    INC DI
    CMP DI, ENTERED_COUNT
    JB  DPR_STAT_LOOP

    CALL PRINT_NEWLINE
    CALL HANDLE_NAVIGATION

DPR_EXIT:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DISPLAY_PRODUCT_REPORT ENDP

; ----------------------------------------------------------------------------
; DISPLAY_REORDER_REPORT
; Displays products with CLOSING < 10 among ENTERED_COUNT committed products.
; ----------------------------------------------------------------------------
DISPLAY_REORDER_REPORT PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    LEA DX, HDR_REO_MGT
    CALL DRAW_HEADER

    CMP ENTERED_COUNT, 0
    JNE DRR_READY
    CALL DISPLAY_EMPTY_STATE
    JMP DRR_EXIT

DRR_READY:
    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_REO_THRESH
    CALL PRINT_COLORED_STRING
    LEA DX, LBL_REO_LIST
    CALL PRINT_COLORED_STRING

    XOR DI, DI
    XOR BX, BX              ; Reorder count

DRR_LOOP:
    MOV SI, DI
    SHL SI, 1
    MOV AX, CLOSING[SI]

    CMP AX, REORDER_LIMIT
    JAE DRR_NEXT

    INC BX
    MOV AL, ATTR_WARNING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_PROD_PFX
    CALL PRINT_COLORED_STRING
    MOV AX, DI
    INC AX
    CALL DISPLAY_NUMBER
    LEA DX, LBL_REO_STK
    CALL PRINT_COLORED_STRING
    MOV AX, CLOSING[SI]
    CALL DISPLAY_NUMBER

DRR_NEXT:
    INC DI
    CMP DI, ENTERED_COUNT
    JAE DRR_AFTER
    JMP DRR_LOOP

DRR_AFTER:
    CALL PRINT_NEWLINE
    CALL PRINT_NEWLINE
    CALL DRAW_SEPARATOR

    CMP BX, 0
    JNE DRR_HAS_ITEMS

    LEA DX, LBL_REO_OK
    CALL DISPLAY_SUCCESS_MESSAGE
    JMP DRR_NAV

DRR_HAS_ITEMS:
    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_REO_TOT
    CALL PRINT_COLORED_STRING
    MOV AX, BX
    CALL DISPLAY_NUMBER
    LEA DX, LBL_REO_ACT
    CALL DISPLAY_WARNING_MESSAGE

DRR_NAV:
    CALL HANDLE_NAVIGATION

DRR_EXIT:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DISPLAY_REORDER_REPORT ENDP

; ----------------------------------------------------------------------------
; DISPLAY_SUMMARY
; Warehouse Analytics dashboard using actual computed metrics.
; ----------------------------------------------------------------------------
DISPLAY_SUMMARY PROC
    PUSH AX
    PUSH DX

    LEA DX, HDR_ANALYTICS
    CALL DRAW_HEADER

    CMP ENTERED_COUNT, 0
    JNE DS_READY
    CALL DISPLAY_EMPTY_STATE
    JMP DS_EXIT

DS_READY:
    CALL GENERATE_SUMMARY

    MOV AL, ATTR_NORMAL
    CALL SET_TEXT_COLOR

    LEA DX, LBL_SUM_TOT
    CALL PRINT_COLORED_STRING
    MOV AX, TOTAL_STOCK
    CALL DISPLAY_NUMBER
    LEA DX, LBL_UNITS
    CALL PRINT_COLORED_STRING
    CALL PRINT_NEWLINE

    LEA DX, LBL_SUM_REO
    CALL PRINT_COLORED_STRING
    MOV AX, REORDER_COUNT
    CALL DISPLAY_NUMBER
    LEA DX, LBL_PRODS
    CALL PRINT_COLORED_STRING
    CALL PRINT_NEWLINE

    LEA DX, LBL_SUM_LOW
    CALL PRINT_COLORED_STRING
    MOV AX, MIN_STOCK
    CALL DISPLAY_NUMBER
    LEA DX, LBL_UNITS
    CALL PRINT_COLORED_STRING
    CALL PRINT_NEWLINE

    LEA DX, LBL_SUM_LOWP
    CALL PRINT_COLORED_STRING
    MOV AX, MIN_PROD_NUM
    CALL DISPLAY_NUMBER
    CALL PRINT_NEWLINE

    LEA DX, LBL_SUM_AVG
    CALL PRINT_COLORED_STRING
    MOV AX, AVG_STOCK
    CALL DISPLAY_NUMBER
    LEA DX, LBL_UNITS
    CALL PRINT_COLORED_STRING
    CALL PRINT_NEWLINE

    CALL PRINT_NEWLINE
    CALL DRAW_SEPARATOR

    MOV AL, ATTR_HEADING
    CALL SET_TEXT_COLOR
    LEA DX, LBL_HEALTH_HDR
    CALL PRINT_COLORED_STRING

    CMP REORDER_COUNT, 0
    JE  DS_HEALTHY
    LEA DX, LBL_HEALTH_REQ
    CALL DISPLAY_WARNING_MESSAGE
    JMP DS_NAV
DS_HEALTHY:
    LEA DX, LBL_HEALTH_OK
    CALL DISPLAY_SUCCESS_MESSAGE

DS_NAV:
    CALL HANDLE_NAVIGATION

DS_EXIT:
    POP DX
    POP AX
    RET
DISPLAY_SUMMARY ENDP
