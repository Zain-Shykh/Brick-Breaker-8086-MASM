;============================================================================
; HISCORE.ASM - Screen 5: High Scores Screen
; Included into HOMENEON.ASM via INCLUDE directive
; Uses shared: DRAW_STRING, DRAW_BORDER, FILL_SCREEN_BLUE, PUSH_RECT,
;              C_BRIGHT_YELLOW, C_WHITE, C_BRIGHT_MAG, C_CYAN
;============================================================================

; ====================== DATA SECTION =======================================
.DATA

; --- Screen 5: High Scores ---
HSTitle         DB 'HIGH SCORES', 0

; Column headers
HSColRank       DB 'RANK', 0
HSColName       DB 'NAME', 0
HSColScore      DB 'SCORE', 0

; Separator line (drawn as a colored rect bar)
; 5 entries: Rank | Name | Score
; Rank types: Diamond (top), Gold, Silver, Silver, Silver

; Entry 1 - Diamond rank
HS1Rank         DB 'Diamond', 0
HS1Name         DB 'Ahmed', 0
HS1Score        DB '5000', 0

; Entry 2 - Gold rank
HS2Rank         DB 'Gold', 0
HS2Name         DB 'Zain', 0
HS2Score        DB '3500', 0

; Entry 3 - Silver rank
HS3Rank         DB 'Silver', 0
HS3Name         DB 'Nisar', 0
HS3Score        DB '2800', 0

; Entry 4 - Silver rank
HS4Rank         DB 'Silver', 0
HS4Name         DB 'Mussa', 0
HS4Score        DB '1500', 0

; Entry 5 - Silver rank
HS5Rank         DB 'Silver', 0
HS5Name         DB 'Ali', 0
HS5Score        DB '1000', 0

HSBack          DB 'PRESS ANY KEY TO RETURN', 0

; Column X positions (aligned for 320px screen)
HS_COL_RANK     EQU 20              ; Rank column
HS_COL_NAME     EQU 108             ; Name column
HS_COL_SCORE    EQU 216             ; Score column

; Colors for ranks
C_DIAMOND       EQU 0Bh             ; bright cyan
C_GOLD          EQU 0Eh             ; bright yellow
C_SILVER        EQU 07h             ; light gray
C_HEADER_LINE   EQU 09h             ; bright blue for separator

; ====================== CODE SECTION =======================================
.CODE

;============================================================================
; SHOW_HIGH_SCORES - Screen 5: High scores with Rank | Name | Score columns
; Displays 5 entries with Diamond/Gold/Silver rank colors
; Blocks until any keypress, then returns to caller (Main Menu)
;============================================================================
SHOW_HIGH_SCORES PROC NEAR
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    ; --- Step 1: Wipe canvas ---
    CALL FILL_SCREEN_BLUE
    CALL DRAW_BORDER

    ; --- Step 2: Title "HIGH SCORES" centered ---
    ; 11 chars * 8px = 88px. X = (320-88)/2 = 116
    LEA SI, HSTitle
    MOV BX, 116
    MOV DX, 12
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    ; --- Step 3: Column header separator bar ---
    PUSH_RECT 16, 28, 288, 1, C_HEADER_LINE

    ; --- Step 4: Column headers at Y:32 ---
    LEA SI, HSColRank
    MOV BX, HS_COL_RANK
    MOV DX, 34
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    LEA SI, HSColName
    MOV BX, HS_COL_NAME
    MOV DX, 34
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    LEA SI, HSColScore
    MOV BX, HS_COL_SCORE
    MOV DX, 34
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    ; --- Separator under headers ---
    PUSH_RECT 16, 46, 288, 1, C_HEADER_LINE

    ; --- Step 5: Entry 1 - Diamond (Y:54) ---
    LEA SI, HS1Rank
    MOV BX, HS_COL_RANK
    MOV DX, 54
    MOV AH, C_DIAMOND
    CALL DRAW_STRING

    LEA SI, HS1Name
    MOV BX, HS_COL_NAME
    MOV DX, 54
    MOV AH, C_WHITE
    CALL DRAW_STRING

    LEA SI, HS1Score
    MOV BX, HS_COL_SCORE
    MOV DX, 54
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Entry 2 - Gold (Y:72) ---
    LEA SI, HS2Rank
    MOV BX, HS_COL_RANK
    MOV DX, 72
    MOV AH, C_GOLD
    CALL DRAW_STRING

    LEA SI, HS2Name
    MOV BX, HS_COL_NAME
    MOV DX, 72
    MOV AH, C_WHITE
    CALL DRAW_STRING

    LEA SI, HS2Score
    MOV BX, HS_COL_SCORE
    MOV DX, 72
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Entry 3 - Silver (Y:90) ---
    LEA SI, HS3Rank
    MOV BX, HS_COL_RANK
    MOV DX, 90
    MOV AH, C_SILVER
    CALL DRAW_STRING

    LEA SI, HS3Name
    MOV BX, HS_COL_NAME
    MOV DX, 90
    MOV AH, C_WHITE
    CALL DRAW_STRING

    LEA SI, HS3Score
    MOV BX, HS_COL_SCORE
    MOV DX, 90
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Entry 4 - Silver (Y:108) ---
    LEA SI, HS4Rank
    MOV BX, HS_COL_RANK
    MOV DX, 108
    MOV AH, C_SILVER
    CALL DRAW_STRING

    LEA SI, HS4Name
    MOV BX, HS_COL_NAME
    MOV DX, 108
    MOV AH, C_WHITE
    CALL DRAW_STRING

    LEA SI, HS4Score
    MOV BX, HS_COL_SCORE
    MOV DX, 108
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Entry 5 - Silver (Y:126) ---
    LEA SI, HS5Rank
    MOV BX, HS_COL_RANK
    MOV DX, 126
    MOV AH, C_SILVER
    CALL DRAW_STRING

    LEA SI, HS5Name
    MOV BX, HS_COL_NAME
    MOV DX, 126
    MOV AH, C_WHITE
    CALL DRAW_STRING

    LEA SI, HS5Score
    MOV BX, HS_COL_SCORE
    MOV DX, 126
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Separator after entries ---
    PUSH_RECT 16, 140, 288, 1, C_HEADER_LINE

    ; --- Step 6: Footer prompt ---
    ; 23 chars * 8px = 184px. X = (320-184)/2 = 68
    LEA SI, HSBack
    MOV BX, 68
    MOV DX, 170
    MOV AH, C_BRIGHT_MAG
    CALL DRAW_STRING

    ; --- Step 7: Block until any keypress ---
    MOV AH, 00h
    INT 16h

    POP SI
    POP DX
    POP BX
    POP AX
    RET
SHOW_HIGH_SCORES ENDP
