;============================================================================
; INSTR.ASM - Screen 4: Instructions Screen
; Included into HOMENEON.ASM via INCLUDE directive
; Uses shared: DRAW_STRING, DRAW_BORDER, FILL_SCREEN_BLUE,
;              C_BRIGHT_YELLOW, C_WHITE, C_BRIGHT_MAG
;============================================================================

; ====================== DATA SECTION =======================================
.DATA

; --- Screen 4: Instructions ---
InstrTitle      DB 'INSTRUCTIONS', 0
InstrLine1      DB 'CONTROLS: L/R ARROWS OR A/D', 0
InstrLine2      DB 'OBJECTIVE: BREAK ALL BRICKS', 0
InstrLine3      DB 'LIVES: YOU START WITH 3', 0
InstrLine4      DB 'BONUSES: CATCH FALLING ITEMS', 0
InstrBack       DB 'PRESS ANY KEY TO RETURN', 0

; Layout constants
INSTR_TITLE_X   EQU 112             ; (320 - 12*8) / 2 = 112
INSTR_BODY_X    EQU 20              ; left-aligned body text
INSTR_BACK_X    EQU 68              ; (320 - 23*8) / 2 = 68

; ====================== CODE SECTION =======================================
.CODE

;============================================================================
; SHOW_INSTRUCTIONS - Screen 4: Static instructions screen
; Clears screen, draws header + 4 body lines + footer prompt
; Blocks until any keypress, then returns to caller (Main Menu)
;============================================================================
SHOW_INSTRUCTIONS PROC NEAR
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI

    ; --- Step 1: Wipe canvas ---
    CALL FILL_SCREEN_BLUE
    CALL DRAW_BORDER

    ; --- Step 2: Header "INSTRUCTIONS" in bright yellow ---
    ; 12 chars * 8px = 96px. X = (320-96)/2 = 112
    LEA SI, InstrTitle
    MOV BX, INSTR_TITLE_X
    MOV DX, 15
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    ; --- Step 3: Body lines in white, Y spaced by 20px ---
    ; Line 1: Controls (Y:40)
    LEA SI, InstrLine1
    MOV BX, INSTR_BODY_X
    MOV DX, 40
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; Line 2: Objective (Y:60)
    LEA SI, InstrLine2
    MOV BX, INSTR_BODY_X
    MOV DX, 60
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; Line 3: Lives (Y:80)
    LEA SI, InstrLine3
    MOV BX, INSTR_BODY_X
    MOV DX, 80
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; Line 4: Bonuses (Y:100)
    LEA SI, InstrLine4
    MOV BX, INSTR_BODY_X
    MOV DX, 100
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Step 4: Footer prompt in bright magenta ---
    ; 23 chars * 8px = 184px. X = (320-184)/2 = 68
    LEA SI, InstrBack
    MOV BX, INSTR_BACK_X
    MOV DX, 170
    MOV AH, C_BRIGHT_MAG
    CALL DRAW_STRING

    ; --- Step 5: Block until any keypress ---
    MOV AH, 00h
    INT 16h

    POP SI
    POP DX
    POP BX
    POP AX
    RET
SHOW_INSTRUCTIONS ENDP
