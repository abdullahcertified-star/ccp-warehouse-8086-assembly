# Algorithm and Pseudocode — CCP Warehouse Stock & Reorder Analysis System

## 1. Main Program Loop (`MAIN`)

```text
START
  LOOP FOREVER:
    CALL DISPLAY_MENU
    READ single character choice from keyboard (INT 21H, AH=01H)
    PRINT newline
    IF choice == '1' THEN CALL INPUT_STOCK
    ELSE IF choice == '2' THEN CALL DISPLAY_PRODUCT_REPORT
    ELSE IF choice == '3' THEN CALL DISPLAY_REORDER_REPORT
    ELSE IF choice == '4' THEN CALL DISPLAY_SUMMARY
    ELSE IF choice == '5' THEN CALL EXIT_PROGRAM
    ELSE PRINT "[ERROR] Invalid choice! Please enter 1 to 5."
  END LOOP
END
```

## 2. Multi-Digit Decimal Input (`INPUT_NUMBER`)

```text
PROCEDURE INPUT_NUMBER -> returns AX (unsigned 16-bit integer)
  RESET:
    acc = 0
    digit_count = 0

  READ_CHAR:
    ch = DOS_READ_CHAR_ECHO()   // INT 21H, AH=01H
    IF ch == ENTER (0DH) THEN
      IF digit_count == 0 THEN
        PRINT "[ERROR] Empty input! Please enter a number:"
        GOTO RESET
      RETURN acc in AX
    IF ch == BACKSPACE (08H) THEN
      IF digit_count > 0 THEN
        PRINT ' ', BACKSPACE
        acc = acc / 10
        digit_count = digit_count - 1
      GOTO READ_CHAR
    IF ch < '0' OR ch > '9' THEN
      PRINT "[ERROR] Invalid input! Enter digits (0-9) only."
      GOTO RESET
    digit = ch - '0'
    IF acc > 6553 THEN GOTO OVERFLOW_ERR
    temp = acc * 10
    IF carry OR DX != 0 THEN GOTO OVERFLOW_ERR
    temp = temp + digit
    IF carry THEN GOTO OVERFLOW_ERR
    acc = temp
    digit_count = digit_count + 1
    GOTO READ_CHAR

  OVERFLOW_ERR:
    PRINT "[ERROR] Number too large!"
    GOTO RESET
END PROCEDURE
```

## 3. Multi-Digit Decimal Output (`DISPLAY_NUMBER`)

```text
PROCEDURE DISPLAY_NUMBER(AX)
  count = 0
  divisor = 10
  DO
    DX = 0
    AX = AX / 10, DX = remainder
    PUSH DX
    count = count + 1
  WHILE AX != 0

  FOR i = 1 TO count
    POP DX
    PRINT (DX + '0') via INT 21H, AH=02H
  END FOR
END PROCEDURE
```

## 4. Stock Entry, Validation, and Calculation (`INPUT_STOCK`)

```text
PROCEDURE INPUT_STOCK
  FOR index = 0 TO 4 DO
    offset = index * 2          // 2 bytes per WORD element
    PRINT "--- Product (index + 1) of 5 ---"

    // Opening Stock (0..100)
    REPEAT
      PROMPT "Enter Opening Stock (0-100): "
      val = INPUT_NUMBER()
      valid = VALIDATE_OPENING(val)   // checks val <= 100
    UNTIL valid
    OPENING[offset] = val

    // Received Quantity (0..50)
    REPEAT
      PROMPT "Enter Received Qty (0-50): "
      val = INPUT_NUMBER()
      valid = VALIDATE_RECEIVED(val)  // checks val <= 50
    UNTIL valid
    RECEIVED[offset] = val

    // Dispatched Quantity (0..150 and <= OPENING + RECEIVED)
    available = OPENING[offset] + RECEIVED[offset]
    REPEAT
      PROMPT "Enter Dispatched Qty (0-150): "
      val = INPUT_NUMBER()
      valid = VALIDATE_DISPATCH(val, available)
    UNTIL valid
    DISPATCHED[offset] = val

    // Closing Stock Calculation
    closing = OPENING[offset] + RECEIVED[offset] - DISPATCHED[offset]
    CLOSING[offset] = closing
    PRINT "Closing Stock: ", closing

    // Immediate Reorder Warning
    IF closing < 10 THEN
      PRINT "[WARNING] Product (index + 1) requires REORDER!"
    END IF
  END FOR

  DATA_ENTERED = 1
END PROCEDURE
```

## 5. Summary Calculations (`GENERATE_SUMMARY`)

```text
PROCEDURE GENERATE_SUMMARY
  TOTAL_STOCK = 0
  REORDER_COUNT = 0
  MIN_STOCK = CLOSING[0]
  MIN_PROD_NUM = 1

  FOR index = 0 TO 4 DO
    offset = index * 2
    val = CLOSING[offset]

    TOTAL_STOCK = TOTAL_STOCK + val

    IF val < 10 THEN
      REORDER_COUNT = REORDER_COUNT + 1
    END IF

    // Update minimum ONLY when strictly smaller to preserve earliest tie
    IF val < MIN_STOCK THEN
      MIN_STOCK = val
      MIN_PROD_NUM = index + 1
    END IF
  END FOR

  AVG_STOCK = TOTAL_STOCK / 5   // Integer division, remainder discarded
END PROCEDURE
```
