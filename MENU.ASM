;============================================================================
; MENU.ASM - Main Menu and Exit
; Included into HOMENEON.ASM via INCLUDE directive
; Uses shared: DRAW_STRING, DRAW_BORDER, FILL_SCREEN_BLUE, ESC_FLAG,
;              C_BRIGHT_YELLOW, C_WHITE, C_DEEP_BLUE
;============================================================================

; ====================== DATA SECTION =======================================
.DATA

; --- Screen 3: Main Menu ---
CUR_SEL         DB 0                ; 0=Start, 1=Instruct, 2=HiScores, 3=Exit
MenuHeader      DB 'MAIN MENU', 0
MenuOpt0        DB 'Start Game', 0
MenuOpt1        DB 'Instructions', 0
MenuOpt2        DB 'High Scores', 0
MenuOpt3        DB 'Exit', 0
CursorChr       DB '> ', 0

; Menu layout constants
MENU_Y0         EQU 80
MENU_Y1         EQU 100
MENU_Y2         EQU 120
MENU_Y3         EQU 140
MENU_TEXT_X     EQU 110             ; X for option text
MENU_CUR_X      EQU 96              ; X for "> " cursor (10px left)
C_HIGHLIGHT     EQU 0Bh             ; neon cyan for selected
C_NORMAL        EQU 0Fh             ; white for unselected
C_CURSOR        EQU 0Dh             ; bright magenta cursor

; ====================== CODE SECTION =======================================
.CODE

;============================================================================
; DRAW_MENU_OPTION - Draw one menu option with correct color
; Input: SI=string, BX=X, DX=Y, AL=option index (0-3)
; Compares AL with CUR_SEL to pick highlight or normal color
;============================================================================
DRAW_MENU_OPTION PROC NEAR
    PUSH AX
    CMP AL, CUR_SEL
    JNE @@MO_NORMAL
    MOV AH, C_HIGHLIGHT
    JMP @@MO_DRAW
@@MO_NORMAL:
    MOV AH, C_NORMAL
@@MO_DRAW:
    CALL DRAW_STRING
    POP AX
    RET
DRAW_MENU_OPTION ENDP

;============================================================================
; DRAW_MAIN_MENU - Screen 3: Main menu with Up/Down/Enter/ESC navigation
; Returns when a selection is made (CUR_SEL holds the choice)
; Sets ESC_FLAG=1 if ESC pressed, 0 otherwise
;============================================================================
DRAW_MAIN_MENU PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    MOV CUR_SEL, 0
    MOV ESC_FLAG, 0

    ; ---- DRAW STEP ----
@@MM_DRAW:
    ; Clear screen
    CALL FILL_SCREEN_BLUE
    CALL DRAW_BORDER

    ; Draw header "MAIN MENU" centered
    ; 9 chars * 8px = 72px.  X = (320-72)/2 = 124
    LEA SI, MenuHeader
    MOV BX, 124
    MOV DX, 30
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    ; Draw cursor "> " at selected option's Y position
    XOR AH, AH
    MOV AL, CUR_SEL
    MOV BL, 20
    MUL BL                      ; AX = CUR_SEL * 20
    ADD AX, MENU_Y0             ; AX = Y position
    MOV DX, AX
    LEA SI, CursorChr
    MOV BX, MENU_CUR_X
    MOV AH, C_CURSOR
    CALL DRAW_STRING

    ; Draw option 0: Start Game
    LEA SI, MenuOpt0
    MOV BX, MENU_TEXT_X
    MOV DX, MENU_Y0
    MOV AL, 0
    CALL DRAW_MENU_OPTION

    ; Draw option 1: Instructions
    LEA SI, MenuOpt1
    MOV BX, MENU_TEXT_X
    MOV DX, MENU_Y1
    MOV AL, 1
    CALL DRAW_MENU_OPTION

    ; Draw option 2: High Scores
    LEA SI, MenuOpt2
    MOV BX, MENU_TEXT_X
    MOV DX, MENU_Y2
    MOV AL, 2
    CALL DRAW_MENU_OPTION

    ; Draw option 3: Exit
    LEA SI, MenuOpt3
    MOV BX, MENU_TEXT_X
    MOV DX, MENU_Y3
    MOV AL, 3
    CALL DRAW_MENU_OPTION

    ; ---- INPUT STEP ----
@@MM_INPUT:
    MOV AH, 00h
    INT 16h                     ; AH=scan code, AL=ASCII

    ; Check ESC (1Bh)
    CMP AL, 1Bh
    JNE @@MM_NOT_ESC
    MOV ESC_FLAG, 1
    JMP @@MM_DONE
@@MM_NOT_ESC:

    ; Check ENTER (0Dh)
    CMP AL, 0Dh
    JNE @@MM_NOT_ENTER
    JMP @@MM_DONE               ; CUR_SEL holds the choice
@@MM_NOT_ENTER:

    ; Check DOWN arrow (scan code 50h)
    CMP AH, 50h
    JNE @@MM_NOT_DOWN
    CMP CUR_SEL, 3
    JNE @@MM_DOWN_INC
    MOV CUR_SEL, 0              ; wrap to top
    JMP @@MM_DRAW
@@MM_DOWN_INC:
    INC CUR_SEL
    JMP @@MM_DRAW
@@MM_NOT_DOWN:

    ; Check UP arrow (scan code 48h)
    CMP AH, 48h
    JNE @@MM_INPUT              ; unknown key -> wait again
    CMP CUR_SEL, 0
    JNE @@MM_UP_DEC
    MOV CUR_SEL, 3              ; wrap to bottom
    JMP @@MM_DRAW
@@MM_UP_DEC:
    DEC CUR_SEL
    JMP @@MM_DRAW

@@MM_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_MAIN_MENU ENDP

;============================================================================
; EXIT_GAME - Restore text mode and terminate
;============================================================================
EXIT_GAME PROC NEAR
    MOV AX, 0003h
    INT 10h
    MOV AX, 4C00h
    INT 21h
EXIT_GAME ENDP
