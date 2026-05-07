;============================================================================
; HOMENEON.ASM - NEON SMASH Home Screen
; 16-bit DOS Assembly (MASM), VGA Mode 13h (320x200, 256 colors)
; Grid background, neon border, blocky title, bricks, BIOS font prompt
;============================================================================

.MODEL SMALL
.STACK 256

.DATA

; --- Screen Constants ---
SCREEN_W        EQU 320
SCREEN_H        EQU 200
VIDEO_SEG       EQU 0A000h

; --- Color Palette (default VGA 16-color indices) ---
C_DEEP_BLUE     EQU 01h
C_RED           EQU 04h
C_DARK_PURPLE   EQU 05h
C_LIGHT_GREEN   EQU 0Ah
C_CYAN          EQU 0Bh
C_BRIGHT_MAG    EQU 0Dh
C_BRIGHT_YELLOW EQU 0Eh
C_WHITE         EQU 0Fh

; --- BIOS Font pointer (saved at init) ---
fontSeg         DW 0
fontOff         DW 0

; --- Prompt String ---
PromptStr       DB 'Press any key to continue', 0

; --- Breathing animation ---
BreathColors    DB 0Fh, 07h, 08h, 07h  ; white->gray->dark->gray
BREATH_IDX      DB 0


; --- Letter data tables (dx, dy, w, h quads; FFh = end) ---
; Each letter is 20px wide x 20px tall, built from 4px blocks

LetN  DB  0,0,4,20,  16,0,4,20,  4,4,4,4,  8,8,4,4,  12,12,4,4, 0FFh
LetE  DB  0,0,4,20,  4,0,16,4,   4,8,12,4,  4,16,16,4, 0FFh
LetO  DB  0,0,4,20,  16,0,4,20,  4,0,12,4,  4,16,12,4, 0FFh
LetS  DB  0,0,20,4,  0,4,4,4,    0,8,20,4,  16,12,4,4, 0,16,20,4, 0FFh
LetM  DB  0,0,4,20,  16,0,4,20,  4,0,12,4,  4,4,4,4,   12,4,4,4
      DB  8,8,4,4,   0FFh
LetA  DB  0,4,4,16,  16,4,4,16,  4,0,12,4,  4,8,12,4,  0FFh
LetH  DB  0,0,4,20,  16,0,4,20,  4,8,12,4,  0FFh

.CODE

;============================================================================
; DRAW_RECT - Draw filled rectangle to video memory
; Stack params: X, Y, Width, Height, Color  (pushed color first, X last)
; Assumes ES = A000h
;============================================================================
DRAW_RECT PROC NEAR
    PUSH BP
    MOV BP, SP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    ; DI = Y * 320 + X
    MOV AX, [BP+6]         ; Y
    MOV BX, SCREEN_W
    MUL BX
    ADD AX, [BP+4]         ; + X
    MOV DI, AX

    MOV DX, [BP+10]        ; height (row counter)
    MOV BX, [BP+8]         ; width
    MOV AL, BYTE PTR [BP+12] ; color

    TEST DX, DX
    JZ @@RDone
    TEST BX, BX
    JZ @@RDone

@@RRow:
    PUSH DI
    MOV CX, BX
    REP STOSB
    POP DI
    ADD DI, SCREEN_W
    DEC DX
    JNZ @@RRow

@@RDone:
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    POP BP
    RET 10
DRAW_RECT ENDP

;============================================================================
; PUSH_RECT - Helper macro: push params and call DRAW_RECT
;============================================================================
PUSH_RECT MACRO xv, yv, wv, hv, cv
    MOV AX, cv
    PUSH AX
    MOV AX, hv
    PUSH AX
    MOV AX, wv
    PUSH AX
    MOV AX, yv
    PUSH AX
    MOV AX, xv
    PUSH AX
    CALL DRAW_RECT
ENDM

;============================================================================
; DRAW_LETTER - Draw a blocky pixel-art letter from data table
; Stack params: baseX, baseY, color  (pushed color first, baseX last)
; DS:SI = pointer to letter rect data (dx,dy,w,h bytes, FFh terminated)
;============================================================================
DRAW_LETTER PROC NEAR
    PUSH BP
    MOV BP, SP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI

@@LLoop:
    CMP BYTE PTR [SI], 0FFh
    JE  @@LDone

    ; Push color
    MOV AX, [BP+8]
    PUSH AX

    ; Push height
    XOR AH, AH
    MOV AL, [SI+3]
    PUSH AX

    ; Push width
    XOR AH, AH
    MOV AL, [SI+2]
    PUSH AX

    ; Push Y = baseY + dy
    XOR AH, AH
    MOV AL, [SI+1]
    ADD AX, [BP+6]
    PUSH AX

    ; Push X = baseX + dx
    XOR AH, AH
    MOV AL, [SI]
    ADD AX, [BP+4]
    PUSH AX

    CALL DRAW_RECT

    ADD SI, 4
    JMP @@LLoop

@@LDone:
    POP SI
    POP CX
    POP BX
    POP AX
    POP BP
    RET 6
DRAW_LETTER ENDP

;============================================================================
; Helper macro to call DRAW_LETTER
;============================================================================
CALL_LETTER MACRO dataPtr, xv, yv, cv
    LEA SI, dataPtr
    MOV AX, cv
    PUSH AX
    MOV AX, yv
    PUSH AX
    MOV AX, xv
    PUSH AX
    CALL DRAW_LETTER
ENDM

;============================================================================
; DRAW_BACKGROUND - Deep blue fill with dark purple scanlines every 10 rows
;============================================================================
DRAW_BACKGROUND PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI

    CLD                   ; clear direction flag (forward direction)
    XOR DI, DI            ; start at offset 0
    XOR DX, DX            ; DX = current Y row

@@BGRow:
    CMP DX, SCREEN_H
    JAE @@BGDone

    ; Decide color: if Y mod 10 == 0 then scanline color
    MOV AX, DX
    PUSH DX
    XOR DX, DX
    MOV BX, 10
    DIV BX                ; DX = Y mod 10
    MOV BX, DX
    POP DX

    CMP BX, 0
    JNE @@BGNormal
    MOV AL, C_DARK_PURPLE
    JMP @@BGFill
@@BGNormal:
    MOV AL, C_DEEP_BLUE
@@BGFill:
    MOV CX, SCREEN_W
    REP STOSB

    INC DX
    JMP @@BGRow

@@BGDone:
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_BACKGROUND ENDP

;============================================================================
; DRAW_BORDER - 2-pixel thick bright magenta border (X:2..317, Y:2..197)
;============================================================================
DRAW_BORDER PROC NEAR
    PUSH AX

    ; Top bar: x=2, y=2, w=316, h=2
    PUSH_RECT 2, 2, 316, 2, C_BRIGHT_MAG
    ; Bottom bar: x=2, y=196, w=316, h=2
    PUSH_RECT 2, 196, 316, 2, C_BRIGHT_MAG
    ; Left bar: x=2, y=4, w=2, h=192
    PUSH_RECT 2, 4, 2, 192, C_BRIGHT_MAG
    ; Right bar: x=316, y=4, w=2, h=192
    PUSH_RECT 316, 4, 2, 192, C_BRIGHT_MAG

    POP AX
    RET
DRAW_BORDER ENDP

;============================================================================
; DRAW_TITLE - Draw "NEON SMASH" in blocky pixel-art letters
; Yellow (0Eh) with Red (04h) drop shadow offset by +2,+2
; "NEON" at Y=30 centered,  "SMASH" at Y=60 centered
; Each letter 20px wide, 4px gap => NEON=92px, SMASH=116px
;============================================================================
DRAW_TITLE PROC NEAR
    PUSH AX
    PUSH SI

    ;=== SHADOW pass (Red, offset +2,+2) ===

    ; "NEON" shadow: base X=114+2=116, Y=30+2=32
    CALL_LETTER LetN, 116, 32, C_RED
    CALL_LETTER LetE, 140, 32, C_RED
    CALL_LETTER LetO, 164, 32, C_RED
    CALL_LETTER LetN, 188, 32, C_RED

    ; "SMASH" shadow: base X=102+2=104, Y=60+2=62
    CALL_LETTER LetS, 104, 62, C_RED
    CALL_LETTER LetM, 128, 62, C_RED
    CALL_LETTER LetA, 152, 62, C_RED
    CALL_LETTER LetS, 176, 62, C_RED
    CALL_LETTER LetH, 200, 62, C_RED

    ;=== MAIN pass (Bright Yellow) ===

    ; "NEON": X starts at 114, gap 24 (20+4)
    CALL_LETTER LetN, 114, 30, C_BRIGHT_YELLOW
    CALL_LETTER LetE, 138, 30, C_BRIGHT_YELLOW
    CALL_LETTER LetO, 162, 30, C_BRIGHT_YELLOW
    CALL_LETTER LetN, 186, 30, C_BRIGHT_YELLOW

    ; "SMASH": X starts at 102, gap 24
    CALL_LETTER LetS, 102, 60, C_BRIGHT_YELLOW
    CALL_LETTER LetM, 126, 60, C_BRIGHT_YELLOW
    CALL_LETTER LetA, 150, 60, C_BRIGHT_YELLOW
    CALL_LETTER LetS, 174, 60, C_BRIGHT_YELLOW
    CALL_LETTER LetH, 198, 60, C_BRIGHT_YELLOW

    POP SI
    POP AX
    RET
DRAW_TITLE ENDP

;============================================================================
; DRAW_BRICKS - 3 decorative bricks per side (18x8), Cyan and Light Green
;============================================================================
DRAW_BRICKS PROC NEAR
    PUSH AX

    ; Left side bricks
    PUSH_RECT  20, 35, 18, 8, C_CYAN
    PUSH_RECT  45, 50, 18, 8, C_LIGHT_GREEN
    PUSH_RECT  20, 68, 18, 8, C_CYAN

    ; Right side bricks (mirrored)
    PUSH_RECT 282, 35, 18, 8, C_CYAN
    PUSH_RECT 257, 50, 18, 8, C_LIGHT_GREEN
    PUSH_RECT 282, 68, 18, 8, C_CYAN

    POP AX
    RET
DRAW_BRICKS ENDP

;============================================================================
; INIT_FONT - Save the BIOS 8x8 font pointer from INT 43h vector
;============================================================================
INIT_FONT PROC NEAR
    PUSH AX
    PUSH ES

    ; INT 43h vector is at 0000:(43h*4) = 0000:010Ch
    XOR AX, AX
    MOV ES, AX
    MOV AX, ES:[010Ch]     ; font offset
    MOV fontOff, AX
    MOV AX, ES:[010Eh]     ; font segment
    MOV fontSeg, AX

    POP ES                  ; restore ES = A000h
    POP AX
    RET
INIT_FONT ENDP

;============================================================================
; DRAW_CHAR - Draw one 8x8 character using BIOS font
; Input: AL = ASCII char, BX = screen X, DX = screen Y, AH = color
; Assumes ES = A000h, DS = @DATA
;============================================================================
DRAW_CHAR PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH DI
    PUSH SI
    PUSH DS
    PUSH BP

    ; Save color in CH
    MOV CH, AH

    ; Calculate font bitmap source: fontSeg:fontOff + char*8
    XOR AH, AH             ; AX = ASCII code
    SHL AX, 1
    SHL AX, 1
    SHL AX, 1              ; AX = char * 8
    ADD AX, fontOff         ; AX = offset in font table
    MOV SI, AX
    MOV AX, fontSeg         ; AX = font segment

    ; Copy 8 font bytes to stack (local buffer)
    SUB SP, 8               ; reserve 8 bytes on stack
    MOV BP, SP
    PUSH ES                 ; save video seg
    MOV ES, AX              ; ES = font segment temporarily
    ; Read 8 bytes from ES:SI into stack buffer via BP
    MOV CL, 0
@@CopyFont:
    MOV AL, ES:[SI]
    MOV SS:[BP], AL
    INC SI
    INC BP
    INC CL
    CMP CL, 8
    JB @@CopyFont
    POP ES                  ; restore ES = A000h

    ; Now font data is on stack at SS:[SP] .. SS:[SP+7]
    MOV BP, SP

    ; Calculate video offset: DI = Y*320 + X
    MOV AX, DX              ; AX = Y
    MOV DI, 320
    MUL DI                  ; AX = Y*320
    ADD AX, BX              ; + X
    MOV DI, AX

    ; Draw 8 rows from stack buffer
    MOV DX, 8               ; row counter
@@CRow:
    MOV AL, SS:[BP]          ; get font byte for this row
    INC BP
    MOV CL, 8               ; 8 bits per row
    PUSH DI                  ; save row start
@@CBit:
    TEST AL, 80h             ; check leftmost bit
    JZ @@CSkip
    MOV ES:[DI], CH          ; plot pixel with color
@@CSkip:
    SHL AL, 1                ; next bit
    INC DI                   ; next pixel
    DEC CL
    JNZ @@CBit

    POP DI                   ; restore row start
    ADD DI, 320              ; next row
    DEC DX
    JNZ @@CRow

    ; Clean up stack buffer
    ADD SP, 8

    POP BP
    POP DS
    POP SI
    POP DI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_CHAR ENDP

;============================================================================
; DRAW_STRING - Draw null-terminated string using BIOS font
; Input: SI = pointer to string (in original DS), BX = X, DX = Y, AH = color
;============================================================================
DRAW_STRING PROC NEAR
    PUSH AX
    PUSH BX
    PUSH SI

@@SLoop:
    MOV AL, [SI]
    CMP AL, 0
    JE  @@SDone

    PUSH AX                ; save color in AH
    CALL DRAW_CHAR
    POP AX
    ADD BX, 8              ; advance X by 8 pixels (char width)
    INC SI
    JMP @@SLoop

@@SDone:
    POP SI
    POP BX
    POP AX
    RET
DRAW_STRING ENDP

;============================================================================
; FILL_SCREEN_BLUE - Clear screen with deep blue + purple scanlines
; (Reuses DRAW_BACKGROUND logic for screen transitions)
;============================================================================
FILL_SCREEN_BLUE PROC NEAR
    CALL DRAW_BACKGROUND
    RET
FILL_SCREEN_BLUE ENDP

;============================================================================
; Include external modules
;============================================================================
INCLUDE NAMEINP.ASM
INCLUDE INSTR.ASM
INCLUDE HISCORE.ASM
INCLUDE GAME.ASM
INCLUDE MENU.ASM

;============================================================================
; SHOW_HOME_SCREEN - Draw the complete home screen (static elements only)
;============================================================================
SHOW_HOME_SCREEN PROC NEAR
    CALL DRAW_BACKGROUND
    CALL DRAW_BORDER
    CALL DRAW_BRICKS
    CALL DRAW_TITLE
    RET
SHOW_HOME_SCREEN ENDP

;============================================================================
; MAIN - Entry point
;============================================================================
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    ; Enter VGA Mode 13h
    MOV AX, 0013h
    INT 10h

    ; Set ES to video memory
    MOV AX, VIDEO_SEG
    MOV ES, AX

    ; Save BIOS font pointer (must be done AFTER setting mode 13h)
    CALL INIT_FONT

    ; === Screen 1: Home Screen ===
@@SCREEN_HOME:
    CALL SHOW_HOME_SCREEN

    ; Breathing animation on "Press any key to continue"
    MOV BREATH_IDX, 0
@@HOME_BREATHE:
    ; Get breathing color from table
    XOR BH, BH
    MOV BL, BREATH_IDX
    MOV AH, BreathColors[BX]

    ; Draw prompt in current breathing color
    LEA SI, PromptStr
    MOV BX, 60
    MOV DX, 170
    CALL DRAW_STRING

    ; Delay loop (~150ms at DOSBox default speed)
    PUSH CX
    MOV CX, 6
@@BD_OUTER:
    PUSH CX
    XOR CX, CX              ; CX=0 wraps to 65536
@@BD_INNER:
    LOOP @@BD_INNER
    POP CX
    LOOP @@BD_OUTER
    POP CX

    ; Non-blocking key check
    MOV AH, 01h
    INT 16h
    JNZ @@HOME_KEY_HIT

    ; Advance breathing frame
    INC BREATH_IDX
    CMP BREATH_IDX, 4
    JB @@HOME_BREATHE
    MOV BREATH_IDX, 0
    JMP @@HOME_BREATHE

@@HOME_KEY_HIT:
    ; Consume the keypress
    MOV AH, 00h
    INT 16h
    CMP AL, 1Bh
    JNE @@NOT_ESC_HOME
    JMP @@EXIT_PROG
@@NOT_ESC_HOME:

    ; === Screen 2: Name Input ===
    CALL GET_PLAYER_NAME
    CMP ESC_FLAG, 1
    JNE @@GOTO_MENU
    JMP @@SCREEN_HOME
@@GOTO_MENU:

    ; === Screen 3: Main Menu ===
@@SCREEN_MENU:
    CALL DRAW_MAIN_MENU

    ; ESC on menu -> back to home
    CMP ESC_FLAG, 1
    JNE @@MENU_ROUTE
    JMP @@SCREEN_HOME
@@MENU_ROUTE:

    ; Route based on CUR_SEL
    CMP CUR_SEL, 0
    JNE @@NOT_START
    CALL SHOW_GAME_SCREEN
    MOV CLEAR_NAME, 1        ; clear name on next re-entry
    JMP @@SCREEN_MENU
@@NOT_START:

    CMP CUR_SEL, 1
    JNE @@NOT_INSTR
    CALL SHOW_INSTRUCTIONS
    JMP @@SCREEN_MENU
@@NOT_INSTR:

    CMP CUR_SEL, 2
    JNE @@NOT_HISCORE
    CALL SHOW_HIGH_SCORES
    JMP @@SCREEN_MENU
@@NOT_HISCORE:

    ; CUR_SEL == 3 -> Exit
@@EXIT_PROG:
    CALL EXIT_GAME
MAIN ENDP

END MAIN
