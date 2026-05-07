;============================================================================
; NAMEINP.ASM - Screen 2: Player Name Input
; Included into HOMENEON.ASM via INCLUDE directive
; Uses shared: DRAW_RECT, PUSH_RECT, DRAW_CHAR, DRAW_STRING,
;              DRAW_BORDER, FILL_SCREEN_BLUE, C_BRIGHT_YELLOW, C_WHITE,
;              C_CYAN
;============================================================================

; ====================== DATA SECTION =======================================
.DATA

; --- Screen 2: Name Input ---
PLAYER_NAME     DB 15 DUP(0)        ; 15-byte buffer for player name
NAME_LENGTH     DB 0                 ; current chars typed
NamePrompt      DB 'Enter your name:', 0
ESC_FLAG        DB 0                 ; 1 = ESC was pressed
CLEAR_NAME      DB 1                 ; 1 = clear name on next entry

; --- Input box constants ---
C_DARK_GRAY     EQU 08h
INBOX_X         EQU 90
INBOX_Y         EQU 95
INBOX_W         EQU 140
INBOX_H         EQU 16
INBOX_PAD       EQU 4
TEXT_Y          EQU 99              ; INBOX_Y + 4
; Pre-computed border rect values (avoids expressions in macro args)
BDR_X           EQU 88              ; INBOX_X - 2
BDR_Y           EQU 93              ; INBOX_Y - 2
BDR_W           EQU 144             ; INBOX_W + 4
BDR_H           EQU 20              ; INBOX_H + 4

; ====================== CODE SECTION =======================================
.CODE

;============================================================================
; GET_PLAYER_NAME - Screen 2: Name input with live keyboard handling
; Clears screen, draws prompt + input box, processes keystrokes
; On Enter: returns with name stored in PLAYER_NAME (ESC_FLAG=0)
; On ESC:   returns with ESC_FLAG=1
;============================================================================
GET_PLAYER_NAME PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; --- Step 1: Clear screen ---
    CALL FILL_SCREEN_BLUE

    ; Redraw magenta border
    CALL DRAW_BORDER

    ; --- Step 2: Draw "Enter your name:" centered ---
    ; 16 chars * 8px = 128px. Center X = (320-128)/2 = 96
    LEA SI, NamePrompt
    MOV BX, 96
    MOV DX, 70
    MOV AH, C_BRIGHT_YELLOW
    CALL DRAW_STRING

    ; --- Step 3: Draw input box border (cyan) then fill (dark gray) ---
    ; Outer border: cyan 2px around box
    PUSH_RECT BDR_X, BDR_Y, BDR_W, BDR_H, C_CYAN
    ; Inner fill: dark gray
    PUSH_RECT INBOX_X, INBOX_Y, INBOX_W, INBOX_H, C_DARK_GRAY

    ; --- Step 4: Conditionally clear or restore name buffer ---
    CMP CLEAR_NAME, 1
    JNE @@NI_KEEP_NAME

    ; Clear: zero buffer and reset length
    MOV NAME_LENGTH, 0
    PUSH BX
    PUSH CX
    XOR BX, BX
    MOV CX, 15
@@NI_CLR_BUF:
    MOV PLAYER_NAME[BX], 0
    INC BX
    LOOP @@NI_CLR_BUF
    POP CX
    POP BX
    MOV CLEAR_NAME, 0
    JMP @@NI_LOOP

@@NI_KEEP_NAME:
    ; Redraw existing name (DRAW_STRING stops at null byte)
    CMP NAME_LENGTH, 0
    JE @@NI_LOOP
    LEA SI, PLAYER_NAME
    MOV BX, 94               ; INBOX_X + INBOX_PAD
    MOV DX, TEXT_Y
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; --- Step 5: Input loop ---
@@NI_LOOP:
    MOV AH, 00h
    INT 16h                     ; AL = ASCII, AH = scan code

    ; Check ESC (1Bh) - go back to home screen
    CMP AL, 1Bh
    JNE @@NI_NOT_ESC
    MOV ESC_FLAG, 1
    JMP @@NI_DONE
@@NI_NOT_ESC:

    ; Check ENTER (0Dh)
    CMP AL, 0Dh
    JNE @@NI_NOT_ENTER
    MOV ESC_FLAG, 0
    JMP @@NI_DONE
@@NI_NOT_ENTER:

    ; Check BACKSPACE (08h)
    CMP AL, 08h
    JNE @@NI_NOT_BKSP
    JMP @@NI_BACKSPACE
@@NI_NOT_BKSP:

    ; Check buffer space
    CMP NAME_LENGTH, 15
    JB @@NI_HAS_SPACE
    JMP @@NI_LOOP
@@NI_HAS_SPACE:

    ; Filter printable ASCII only (20h-7Eh)
    CMP AL, 20h
    JAE @@NI_ABOVE_SPC
    JMP @@NI_LOOP
@@NI_ABOVE_SPC:
    CMP AL, 7Eh
    JBE @@NI_CHAR_OK
    JMP @@NI_LOOP
@@NI_CHAR_OK:

    ; Store char in PLAYER_NAME[NAME_LENGTH]
    PUSH BX
    XOR BH, BH
    MOV BL, NAME_LENGTH
    MOV PLAYER_NAME[BX], AL
    POP BX

    ; Save the typed character
    PUSH AX                      ; [SP] = char in AL

    ; Calculate screen X: INBOX_X + INBOX_PAD + (NAME_LENGTH * 8)
    XOR AH, AH
    MOV AL, NAME_LENGTH
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1                   ; AX = NAME_LENGTH * 8
    ADD AX, INBOX_X
    ADD AX, INBOX_PAD
    MOV BX, AX                  ; BX = screen X

    ; Restore the typed character
    POP AX                      ; AL = typed character

    ; Draw char: AL=char, BX=X, DX=Y, AH=color
    MOV DX, TEXT_Y
    MOV AH, C_WHITE              ; white text
    CALL DRAW_CHAR

    ; Increment counter
    INC NAME_LENGTH
    JMP @@NI_LOOP

@@NI_BACKSPACE:
    CMP NAME_LENGTH, 0
    JNE @@NI_DO_BS
    JMP @@NI_LOOP
@@NI_DO_BS:
    DEC NAME_LENGTH

    ; Clear char from memory
    PUSH BX
    XOR BH, BH
    MOV BL, NAME_LENGTH
    MOV PLAYER_NAME[BX], 0
    POP BX

    ; Calculate X of deleted char and erase with dark gray rect
    XOR AH, AH
    MOV AL, NAME_LENGTH
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1
    ADD AX, INBOX_X
    ADD AX, INBOX_PAD
    MOV SI, AX                   ; SI = computed X (safe from macro)

    ; Push DRAW_RECT params manually: color, height, width, y, x
    MOV AX, C_DARK_GRAY
    PUSH AX
    MOV AX, 8
    PUSH AX
    MOV AX, 8
    PUSH AX
    MOV AX, TEXT_Y
    PUSH AX
    MOV AX, SI                   ; retrieve saved X
    PUSH AX
    CALL DRAW_RECT

    JMP @@NI_LOOP

@@NI_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
GET_PLAYER_NAME ENDP
