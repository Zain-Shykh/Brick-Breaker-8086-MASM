;============================================================================
; GAME.ASM - Screen 6: Game Screen Prototype (Iteration 1 - Static Layout)
; Included into HOMENEON.ASM via INCLUDE directive
; Draws: HUD (score/lives/level/name), brick grid, paddle, ball
; No movement or collision - visual prototype only
; Uses shared: DRAW_RECT, DRAW_STRING, DRAW_CHAR, PLAYER_NAME,
;              C_WHITE, C_DEEP_BLUE, C_CYAN, VIDEO_SEG, SCREEN_W
;============================================================================

; ====================== DATA SECTION =======================================
.DATA

; --- HUD strings ---
HudScore        DB 'SCORE: 000', 0
HudLives        DB 'LIVES: 3', 0
HudLevel        DB 'LVL: 1', 0

; --- Runtime game state (Phase 1 foundation for Iteration 2) ---
BALL_POS_X      DW 158
BALL_POS_Y      DW 181
BALL_DX         DW 2
BALL_DY         DW -2
BALL_SIZE_W     DW 4
BALL_SIZE_H     DW 4

PADDLE_POS_X    DW 135
PADDLE_PREV_X   DW 135
PADDLE_POS_Y    DW 185
PADDLE_WIDTH    DW 50
PADDLE_HEIGHT   DW 5
PADDLE_STEP     DW 4

BRICK_ALIVE     DB 56 DUP(1)
BRICK_GRID_W    DW 18
BRICK_GRID_H    DW 8
BRICK_GRID_GAP  DW 2
BRICK_STEP_X    DW 20
BRICK_STEP_Y    DW 10
BRICK_COLS      DW 14
BRICK_ROWS      DW 4
BRICK_MARGIN_X  DW 20
BRICK_START_Y   DW 25

PLAYER_SCORE    DW 0
PLAYER_LIVES    DB 3
CURRENT_LEVEL   DB 1
GAME_STATE      DB 0
GAME_RUNNING    DB 1

COLLISION_TYPE      DB 0
COLLISION_BRICK_IDX DB 0

; --- Brick loop variables (memory-based to avoid register conflicts) ---
BRICK_ROW       DB 0
BRICK_COL       DB 0
BRICK_CLR       DB 0
BRICK_X         DW 0
BRICK_Y         DW 0

; --- Brick row colors: Red, Orange, Yellow, Green ---
BrickColors     DB 04h, 06h, 0Eh, 02h

; --- Layout constants ---
C_HUD_SEP       EQU 08h             ; dark gray separator
HUD_SEP_Y       DW 15

; ====================== CODE SECTION =======================================
.CODE


;============================================================================
; SHOW_GAME_SCREEN - Iteration 2: Entry point for Level 1 gameplay
; Initializes the level, draws the starting board, enters the main game loop
; Returns to caller (Main Menu) when game over
;============================================================================

SHOW_GAME_SCREEN PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Step 1: Initialize Level 1
    CALL INIT_LEVEL

    ; Step 2: Draw the static playfield layout (background, HUD, bricks)
    CALL DRAW_STATIC_LAYOUT

    ; Step 3: Enter the main game loop (runs until game over or ESC)
    CALL GAME_LOOP

    ; Step 4: Clean up and return to menu
    ; (The game loop will have set GAME_RUNNING to 0)

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
SHOW_GAME_SCREEN ENDP
;============================================================================
; INIT_LEVEL - Initialize Level 1 game state
; Sets ball position, paddle position, lives, score, brick array
;============================================================================
INIT_LEVEL PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX

    ; ---- Ball state ----
    MOV WORD PTR BALL_POS_X, 158    ; center of paddle
    MOV WORD PTR BALL_POS_Y, 181    ; just above paddle
    MOV WORD PTR BALL_DX, 2         ; moving right
    MOV WORD PTR BALL_DY, -2        ; moving up

    ; ---- Paddle state ----
    MOV WORD PTR PADDLE_POS_X, 135  ; centered paddle
    MOV WORD PTR PADDLE_PREV_X, 135
    MOV WORD PTR PADDLE_WIDTH, 50
    MOV WORD PTR PADDLE_HEIGHT, 5

    ; ---- Game state ----
    MOV WORD PTR PLAYER_SCORE, 0
    MOV BYTE PTR PLAYER_LIVES, 3
    MOV BYTE PTR CURRENT_LEVEL, 1
    MOV BYTE PTR GAME_STATE, 0      ; 0=playing
    MOV BYTE PTR GAME_RUNNING, 1    ; 1=loop continues

    ; ---- Brick array: reset all to alive (1) ----
    MOV CX, 56
    MOV BX, 0
@@IL_BR_RESET:
    MOV BRICK_ALIVE[BX], 1
    INC BX
    LOOP @@IL_BR_RESET

    POP CX
    POP BX
    POP AX
    RET
INIT_LEVEL ENDP
;============================================================================
; DRAW_STATIC_LAYOUT - Draw the static game board
; Clears screen, draws HUD bar, brick grid, paddle, ball
; Called once at the start of the level
;============================================================================
DRAW_STATIC_LAYOUT PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; ---- Clear screen with playfield color (deep blue) ----
    CLD                     ; clear direction flag (forward direction)
    XOR DI, DI
    MOV AL, C_DEEP_BLUE
    MOV CX, 64000           ; 320 * 200
    REP STOSB

    ; ---- Draw HUD separator at Y:15 ----
    PUSH_RECT 0, 15, 320, 2, C_HUD_SEP

    ; ---- Draw HUD elements (Score, Lives, Level, Name) ----
    ; You'll call UPDATE_HUD which redraws these
    CALL UPDATE_HUD

    ; ---- Draw brick grid ----
    CALL DRAW_BRICK_GRID

    ; ---- Draw paddle ----
    PUSH_RECT PADDLE_POS_X, PADDLE_POS_Y, PADDLE_WIDTH, PADDLE_HEIGHT, C_CYAN

    ; ---- Draw ball at starting position ----
    PUSH_RECT BALL_POS_X, BALL_POS_Y, BALL_SIZE_W, BALL_SIZE_H, C_WHITE

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_STATIC_LAYOUT ENDP

;============================================================================
; GAME_LOOP - Main game loop
; Executes in order: input, paddle, ball update, collision, draw, HUD, delay
; Loops until GAME_RUNNING = 0 (game over or player exits)
;============================================================================
GAME_LOOP PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

@@GL_LOOP:
    ; Step 1: Read keyboard input (non-blocking)
    CALL READ_INPUT

    ; Step 2: Update paddle position
    CALL MOVE_PADDLE

    ; Step 3: Erase ball's old position
    CALL ERASE_BALL

    ; Step 4: Update ball position (add dX, dY)
    CALL UPDATE_BALL_POSITION

    ; Step 5: Check collisions (walls, paddle, bricks)
    CALL CHECK_COLLISIONS

    ; Step 6: Draw ball at new position
    CALL DRAW_BALL

    ; Step 7: Update HUD display
    CALL UPDATE_HUD

    ; Step 8: Apply frame delay
    CALL APPLY_DELAY

    ; Step 9: Check game-end conditions
    CALL CHECK_END_CONDITIONS

    ; Step 10: Check if we should exit the loop
    CMP BYTE PTR GAME_RUNNING, 1
    JE @@GL_LOOP

    ; Loop exits when GAME_RUNNING = 0

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
GAME_LOOP ENDP
;============================================================================
; READ_INPUT - Non-blocking keyboard input
; Checks if key is available; if yes, checks for left/right/ESC
; Sets PADDLE_DIRECTION: -1=left, 0=none, +1=right
;============================================================================
READ_INPUT PROC NEAR
    PUSH AX
    PUSH BX

    ; Preserve current paddle position for erase/redraw
    MOV AX, WORD PTR PADDLE_POS_X
    MOV WORD PTR PADDLE_PREV_X, AX

    ; Default: no paddle movement
    MOV BX, 0               ; 0=no movement

    ; Non-blocking key check
    MOV AH, 01h
    INT 16h
    JZ @@RI_NO_KEY          ; if no key, skip

    ; Key is available; consume it
    MOV AH, 00h
    INT 16h                 ; AL = ASCII, AH = scan code

    ; Check ESC (1Bh) - optional: exit to menu
    CMP AL, 1Bh
    JNE @@RI_NOT_ESC
    MOV BYTE PTR GAME_RUNNING, 0    ; exit loop
    JMP @@RI_DONE
@@RI_NOT_ESC:

    ; Check LEFT arrow (scan code 4Bh) or 'A'/'a'
    CMP AH, 4Bh
    JE @@RI_MOVE_LEFT
    CMP AL, 'A'
    JE @@RI_MOVE_LEFT
    CMP AL, 'a'
    JE @@RI_MOVE_LEFT

    ; Check RIGHT arrow (scan code 4Dh) or 'D'/'d'
    CMP AH, 4Dh
    JE @@RI_MOVE_RIGHT
    CMP AL, 'D'
    JE @@RI_MOVE_RIGHT
    CMP AL, 'd'
    JE @@RI_MOVE_RIGHT

    JMP @@RI_DONE

@@RI_MOVE_LEFT:
    MOV BX, -1              ; move left
    JMP @@RI_DO_MOVE
@@RI_MOVE_RIGHT:
    MOV BX, 1               ; move right

@@RI_DO_MOVE:
    ; BX = direction (-1 or +1)
    ; Apply to paddle X
    MOV AX, BX
    MOV BX, WORD PTR PADDLE_STEP
    IMUL BX                 ; AX = direction * step
    ADD WORD PTR PADDLE_POS_X, AX

@@RI_NO_KEY:
@@RI_DONE:
    POP BX
    POP AX
    RET
READ_INPUT ENDP
;============================================================================
; MOVE_PADDLE - Clamp paddle to screen boundaries and redraw
; Called after input reading to apply any movement and redraw
;============================================================================
MOVE_PADDLE PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; ---- Clamp left boundary ----
    CMP WORD PTR PADDLE_POS_X, 0
    JGE @@MP_CHK_RIGHT
    MOV WORD PTR PADDLE_POS_X, 0

    ; ---- Clamp right boundary (320 - paddle width) ----
@@MP_CHK_RIGHT:
    MOV AX, 320
    SUB AX, WORD PTR PADDLE_WIDTH
    CMP WORD PTR PADDLE_POS_X, AX
    JLE @@MP_REDRAW
    MOV WORD PTR PADDLE_POS_X, AX

    ; ---- Redraw paddle (erase old, draw new) ----
    ; For simplicity, just redraw at current position
    ; (In a more optimized version, you'd erase the old position separately)
@@MP_REDRAW:
    ; Erase previous paddle position
    PUSH_RECT PADDLE_PREV_X, PADDLE_POS_Y, PADDLE_WIDTH, PADDLE_HEIGHT, C_DEEP_BLUE

    PUSH_RECT PADDLE_POS_X, PADDLE_POS_Y, PADDLE_WIDTH, PADDLE_HEIGHT, C_CYAN

    POP DX
    POP CX
    POP BX
    POP AX
    RET
MOVE_PADDLE ENDP


;============================================================================
; ERASE_BALL - Overwrite ball's current position with background color
; Called before updating ball position
;============================================================================
ERASE_BALL PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    ; Restore background under the old ball position (HUD line, brick, or blue)
    ; Compute ball center
    MOV AX, WORD PTR BALL_POS_X
    MOV BX, WORD PTR BALL_SIZE_W
    SHR BX, 1
    ADD AX, BX
    MOV BX, AX                  ; center_x

    MOV AX, WORD PTR BALL_POS_Y
    MOV CX, WORD PTR BALL_SIZE_H
    SHR CX, 1
    ADD AX, CX
    MOV CX, AX                  ; center_y

    ; If center is on the HUD separator line, restore that color
    MOV AX, WORD PTR HUD_SEP_Y
    CMP CX, AX
    JB @@EB_CHECK_BRICK
    MOV DX, AX
    ADD DX, 2
    CMP CX, DX
    JAE @@EB_CHECK_BRICK
    PUSH_RECT BALL_POS_X, BALL_POS_Y, BALL_SIZE_W, BALL_SIZE_H, C_HUD_SEP
    JMP @@EB_DONE

@@EB_CHECK_BRICK:
    ; Check if the old ball position overlaps a live brick
    MOV AX, BX
    SUB AX, WORD PTR BRICK_MARGIN_X
    JL @@EB_BG
    XOR DX, DX
    DIV WORD PTR BRICK_STEP_X   ; AX = col
    CMP AX, WORD PTR BRICK_COLS
    JGE @@EB_BG
    MOV BX, AX                  ; col

    MOV AX, CX
    SUB AX, WORD PTR BRICK_START_Y
    JL @@EB_BG
    XOR DX, DX
    DIV WORD PTR BRICK_STEP_Y   ; AX = row
    CMP AX, WORD PTR BRICK_ROWS
    JGE @@EB_BG
    MOV DX, AX                  ; row

    ; index = row * cols + col
    MOV AX, DX
    MOV SI, WORD PTR BRICK_COLS
    MUL SI
    ADD AX, BX
    MOV SI, AX

    CMP BRICK_ALIVE[SI], 1
    JNE @@EB_BG

    ; Re-draw the brick that was under the ball
    MOV AX, BX
    MUL WORD PTR BRICK_STEP_X
    ADD AX, WORD PTR BRICK_MARGIN_X
    MOV WORD PTR BRICK_X, AX

    MOV AX, DX
    MUL WORD PTR BRICK_STEP_Y
    ADD AX, WORD PTR BRICK_START_Y
    MOV WORD PTR BRICK_Y, AX

    MOV AX, DX
    LEA DI, BrickColors
    ADD DI, AX
    MOV AL, [DI]
    XOR AH, AH
    PUSH_RECT BRICK_X, BRICK_Y, BRICK_GRID_W, BRICK_GRID_H, AX
    JMP @@EB_DONE

@@EB_BG:
    PUSH_RECT BALL_POS_X, BALL_POS_Y, BALL_SIZE_W, BALL_SIZE_H, C_DEEP_BLUE

@@EB_DONE:
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
ERASE_BALL ENDP

;============================================================================
; UPDATE_BALL_POSITION - Add dX and dY to ball position
; Does NOT draw; just updates the coordinates
;============================================================================
UPDATE_BALL_POSITION PROC NEAR
    PUSH AX
    PUSH BX

    ; Ball X += dX
    MOV AX, WORD PTR BALL_DX
    ADD WORD PTR BALL_POS_X, AX

    ; Ball Y += dY
    MOV AX, WORD PTR BALL_DY
    ADD WORD PTR BALL_POS_Y, AX

    POP BX
    POP AX
    RET
UPDATE_BALL_POSITION ENDP

;============================================================================
; DRAW_BALL - Draw ball at current position
; Called after collision detection and position update
;============================================================================
DRAW_BALL PROC NEAR
    PUSH AX
    PUSH BX

    PUSH_RECT BALL_POS_X, BALL_POS_Y, BALL_SIZE_W, BALL_SIZE_H, C_WHITE

    POP BX
    POP AX
    RET
DRAW_BALL ENDP

;============================================================================
; CHECK_COLLISIONS - Orchestrate all collision checks
; Order: walls, paddle, bricks (per project spec)
; Modifies ball direction on hit
;============================================================================
CHECK_COLLISIONS PROC NEAR
    PUSH AX

    MOV BYTE PTR COLLISION_TYPE, 0  ; clear collision type

    ; Check walls first
    CALL CHECK_WALL_COLLISION

    ; Then paddle
    CMP BYTE PTR COLLISION_TYPE, 0
    JNE @@CC_DONE                   ; if already hit something, skip paddle/brick
    CALL CHECK_PADDLE_COLLISION

    ; Then bricks
    CMP BYTE PTR COLLISION_TYPE, 0
    JNE @@CC_DONE
    CALL CHECK_BRICK_COLLISION

@@CC_DONE:
    POP AX
    RET
CHECK_COLLISIONS ENDP

;============================================================================
; CHECK_WALL_COLLISION - Reflect ball off screen boundaries
; Also detects if ball falls below paddle (game event, not collision)
; Reverse dX for left/right; reverse dY for top
; Set game over if ball falls below bottom
;============================================================================
CHECK_WALL_COLLISION PROC NEAR
    PUSH AX
    PUSH BX

    ; ---- Left wall (X <= 0) ----
    CMP WORD PTR BALL_POS_X, 0
    JGE @@CW_CHK_RIGHT
    NEG WORD PTR BALL_DX            ; reverse X direction
    MOV WORD PTR BALL_POS_X, 0      ; clamp to boundary
    MOV BYTE PTR COLLISION_TYPE, 1
    JMP @@CW_DONE

    ; ---- Right wall (X >= 316) ----
@@CW_CHK_RIGHT:
    MOV AX, 316
    CMP WORD PTR BALL_POS_X, AX
    JLE @@CW_CHK_TOP
    NEG WORD PTR BALL_DX
    MOV WORD PTR BALL_POS_X, AX
    MOV BYTE PTR COLLISION_TYPE, 1
    JMP @@CW_DONE

    ; ---- Top wall (Y <= 15, play field boundary) ----
@@CW_CHK_TOP:
    MOV AX, 15
    CMP WORD PTR BALL_POS_Y, AX
    JGE @@CW_CHK_BOTTOM
    NEG WORD PTR BALL_DY
    MOV WORD PTR BALL_POS_Y, AX
    MOV BYTE PTR COLLISION_TYPE, 1
    JMP @@CW_DONE

    ; ---- Bottom (Y > 195): miss, lose life ----
@@CW_CHK_BOTTOM:
    MOV AX, 195
    CMP WORD PTR BALL_POS_Y, AX
    JLE @@CW_DONE
    ; Ball fell below paddle
    CALL HANDLE_LOSS_OF_LIFE
    ; Do NOT set COLLISION_TYPE here; let the loop continue

@@CW_DONE:
    POP BX
    POP AX
    RET
CHECK_WALL_COLLISION ENDP

;============================================================================
; CHECK_PADDLE_COLLISION - Detect if ball overlaps paddle region
; If yes, reverse dY and mark collision
; Simplified: just check Y range and X range overlap
;============================================================================
CHECK_PADDLE_COLLISION PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    ; Paddle region:
    ; X: PADDLE_POS_X to PADDLE_POS_X + PADDLE_WIDTH
    ; Y: PADDLE_POS_Y to PADDLE_POS_Y + PADDLE_HEIGHT
    ; Ball region: BALL_POS_X to BALL_POS_X + BALL_SIZE_W
    ;              BALL_POS_Y to BALL_POS_Y + BALL_SIZE_H

    ; Check X overlap: ball_x < paddle_x + paddle_w AND ball_x + ball_w > paddle_x
    MOV AX, WORD PTR BALL_POS_X
    ADD AX, WORD PTR BALL_SIZE_W
    CMP AX, WORD PTR PADDLE_POS_X
    JLE @@CP_NO_HIT             ; ball's right edge <= paddle's left edge

    MOV AX, WORD PTR PADDLE_POS_X
    ADD AX, WORD PTR PADDLE_WIDTH
    CMP WORD PTR BALL_POS_X, AX
    JGE @@CP_NO_HIT             ; ball's left edge >= paddle's right edge

    ; Check Y overlap: ball_y < paddle_y + paddle_h AND ball_y + ball_h > paddle_y
    MOV AX, WORD PTR BALL_POS_Y
    ADD AX, WORD PTR BALL_SIZE_H
    CMP AX, WORD PTR PADDLE_POS_Y
    JLE @@CP_NO_HIT

    MOV AX, WORD PTR PADDLE_POS_Y
    ADD AX, WORD PTR PADDLE_HEIGHT
    CMP WORD PTR BALL_POS_Y, AX
    JGE @@CP_NO_HIT

    ; ---- HIT: Only bounce when ball is moving down ----
    CMP WORD PTR BALL_DY, 0
    JLE @@CP_NO_HIT

    ; Snap ball to top of paddle to prevent it from sinking inside
    MOV AX, WORD PTR PADDLE_POS_Y
    SUB AX, WORD PTR BALL_SIZE_H
    MOV WORD PTR BALL_POS_Y, AX

    NEG WORD PTR BALL_DY
    MOV BYTE PTR COLLISION_TYPE, 2
    JMP @@CP_DONE

@@CP_NO_HIT:
@@CP_DONE:
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CHECK_PADDLE_COLLISION ENDP


;============================================================================
; CHECK_BRICK_COLLISION - Detect and handle brick collision
; Determines which brick grid cell the ball is in
; If that brick is alive, destroy it, add score, reverse dY
;============================================================================
CHECK_BRICK_COLLISION PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; Calculate which brick cell the ball center is in
    ; brick_col = (center_x - brick_margin_x) / brick_step_x
    ; brick_row = (center_y - brick_start_y) / brick_step_y

    MOV AX, WORD PTR BALL_POS_X
    MOV BX, WORD PTR BALL_SIZE_W
    SHR BX, 1
    ADD AX, BX
    MOV WORD PTR BRICK_X, AX     ; center_x

    MOV AX, WORD PTR BALL_POS_Y
    MOV BX, WORD PTR BALL_SIZE_H
    SHR BX, 1
    ADD AX, BX
    MOV WORD PTR BRICK_Y, AX     ; center_y

    MOV AX, WORD PTR BRICK_X
    SUB AX, WORD PTR BRICK_MARGIN_X
    CMP AX, 0
    JL @@CB_NO_HIT              ; ball is left of brick grid
    XOR DX, DX
    DIV WORD PTR BRICK_STEP_X   ; AX = col, DX = remainder
    MOV BX, AX                  ; BX = column index

    CMP BX, WORD PTR BRICK_COLS
    JGE @@CB_NO_HIT             ; column out of range

    MOV AX, WORD PTR BRICK_Y
    SUB AX, WORD PTR BRICK_START_Y
    CMP AX, 0
    JL @@CB_NO_HIT              ; ball is above brick grid
    XOR DX, DX
    DIV WORD PTR BRICK_STEP_Y   ; AX = row, DX = remainder
    MOV CX, AX                  ; CX = row index

    CMP CX, WORD PTR BRICK_ROWS
    JGE @@CB_NO_HIT             ; row out of range

    ; ---- Compute brick array index: row * cols + col ----
    MOV AX, CX
    MOV DX, WORD PTR BRICK_COLS
    MUL DX                      ; AX = row * cols
    ADD AX, BX                  ; AX = row*cols + col
    MOV SI, AX                  ; SI = brick index

    ; ---- Check if brick is alive ----
    CMP BRICK_ALIVE[SI], 1
    JNE @@CB_NO_HIT             ; brick already destroyed

    ; ---- HIT: Destroy brick ----
    MOV BRICK_ALIVE[SI], 0

    ; ---- Erase brick from screen ----
    CALL ERASE_BRICK_AT_GRID_CELL   ; BX=col, CX=row (still in registers)

    ; ---- Add score (e.g., +10 per brick) ----
    ADD WORD PTR PLAYER_SCORE, 10

    ; ---- Reverse ball Y direction ----
    NEG WORD PTR BALL_DY
    MOV BYTE PTR COLLISION_TYPE, 3

    JMP @@CB_DONE

@@CB_NO_HIT:
@@CB_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
CHECK_BRICK_COLLISION ENDP

;============================================================================
; DRAW_BRICK_GRID - Draw all alive bricks from the BRICK_ALIVE array
; Called during DRAW_STATIC_LAYOUT or after a brick is destroyed
;============================================================================
DRAW_BRICK_GRID PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    MOV SI, 0                   ; brick index

@@DBG_LOOP:
    CMP SI, 56
    JGE @@DBG_DONE

    ; Determine row and column from index
    MOV AX, SI
    XOR DX, DX
    MOV BX, WORD PTR BRICK_COLS
    DIV BX                      ; AX = row, DX = col
    MOV BX, DX                  ; BX = col
    MOV CX, AX                  ; CX = row

    ; Check if this brick is alive
    CMP BRICK_ALIVE[SI], 1
    JNE @@DBG_NEXT

    ; Calculate brick X and Y
    MOV AX, BX
    MUL WORD PTR BRICK_STEP_X   ; AX = col * step_x
    ADD AX, WORD PTR BRICK_MARGIN_X
    MOV WORD PTR BRICK_X, AX

    MOV AX, CX
    MUL WORD PTR BRICK_STEP_Y   ; AX = row * step_y
    ADD AX, WORD PTR BRICK_START_Y
    MOV WORD PTR BRICK_Y, AX

    ; Get brick color from row
    MOV AX, CX
    LEA BX, BrickColors
    ADD BX, AX
    MOV AL, [BX]
    XOR AH, AH

    PUSH_RECT BRICK_X, BRICK_Y, BRICK_GRID_W, BRICK_GRID_H, AX

@@DBG_NEXT:
    INC SI
    JMP @@DBG_LOOP

@@DBG_DONE:
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_BRICK_GRID ENDP

ERASE_BRICK_AT_GRID_CELL PROC NEAR
    PUSH AX
    PUSH DX

    ; Calculate X = BRICK_MARGIN_X + col * BRICK_STEP_X
    MOV AX, BX
    MUL WORD PTR BRICK_STEP_X
    ADD AX, WORD PTR BRICK_MARGIN_X
    MOV WORD PTR BRICK_X, AX

    ; Calculate Y = BRICK_START_Y + row * BRICK_STEP_Y
    MOV AX, CX
    MUL WORD PTR BRICK_STEP_Y
    ADD AX, WORD PTR BRICK_START_Y
    MOV WORD PTR BRICK_Y, AX

    ; Erase with background color
    PUSH_RECT BRICK_X, BRICK_Y, BRICK_GRID_W, BRICK_GRID_H, C_DEEP_BLUE

    POP DX
    POP AX
    RET
ERASE_BRICK_AT_GRID_CELL ENDP

;============================================================================
; UPDATE_HUD - Redraw score, lives, level, player name
; Called every frame
;============================================================================
UPDATE_HUD PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI

    ; ---- Erase old HUD area (Y: 2-12) ----
    PUSH_RECT 0, 2, 320, 12, C_DEEP_BLUE

    ; ---- Update HUD strings from current values ----
    ; Score: last 3 digits
    MOV AX, WORD PTR PLAYER_SCORE
    MOV BX, 1000
    XOR DX, DX
    DIV BX
    MOV AX, DX
    MOV BX, 100
    XOR DX, DX
    DIV BX
    ADD AL, '0'
    MOV BYTE PTR HudScore+7, AL
    MOV AX, DX
    MOV BX, 10
    XOR DX, DX
    DIV BX
    ADD AL, '0'
    MOV BYTE PTR HudScore+8, AL
    ADD DL, '0'
    MOV BYTE PTR HudScore+9, DL

    ; Lives (single digit)
    MOV AL, BYTE PTR PLAYER_LIVES
    ADD AL, '0'
    MOV BYTE PTR HudLives+7, AL

    ; Level (single digit)
    MOV AL, BYTE PTR CURRENT_LEVEL
    ADD AL, '0'
    MOV BYTE PTR HudLevel+5, AL

    ; ---- Draw Score ----
    ; Simple: "SCORE: XXX" where XXX is the current score
    LEA SI, HudScore
    MOV BX, 5
    MOV DX, 4
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; Update the score value (you'll need a number-to-string helper for full credit)
    ; For now, just redraw the label

    ; ---- Draw Lives ----
    LEA SI, HudLives
    MOV BX, 100
    MOV DX, 4
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; ---- Draw Level ----
    LEA SI, HudLevel
    MOV BX, 180
    MOV DX, 4
    MOV AH, C_WHITE
    CALL DRAW_STRING

    ; ---- Draw Player Name ----
    LEA SI, PLAYER_NAME
    MOV BX, 240
    MOV DX, 4
    MOV AH, C_CYAN
    CALL DRAW_STRING

    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
UPDATE_HUD ENDP


;============================================================================
; APPLY_DELAY - Delay loop to control frame rate
; Adjust loop count to change game speed
;============================================================================
APPLY_DELAY PROC NEAR
    PUSH AX
    PUSH CX

    ; Delay loop (~100ms at DOSBox speed, adjust as needed)
    MOV CX, 4                   ; outer loop count

@@AD_OUTER:
    PUSH CX
    XOR CX, CX                  ; CX = 0 wraps to 65536 inner loops
@@AD_INNER:
    LOOP @@AD_INNER
    POP CX
    LOOP @@AD_OUTER

    POP CX
    POP AX
    RET
APPLY_DELAY ENDP

;============================================================================
; CHECK_END_CONDITIONS - Check for game over or level complete
; Game over: lives = 0
; Level complete (Iteration 3): all bricks destroyed
;============================================================================
CHECK_END_CONDITIONS PROC NEAR
    PUSH AX

    ; Check if lives = 0
    CMP BYTE PTR PLAYER_LIVES, 0
    JNE @@CEC_DONE

    ; Lives exhausted: game over
    MOV BYTE PTR GAME_STATE, 1  ; game over state
    MOV BYTE PTR GAME_RUNNING, 0 ; exit loop

    ; (You can add a call to SHOW_GAME_OVER here later)

@@CEC_DONE:
    POP AX
    RET
CHECK_END_CONDITIONS ENDP



;============================================================================
; HANDLE_LOSS_OF_LIFE - Ball was missed; decrement lives, reset ball/paddle
; Called when ball Y > 195 (off-screen bottom)
; If lives > 0, reset and continue; if lives = 0, game over handled by CHECK_END_CONDITIONS
;============================================================================
HANDLE_LOSS_OF_LIFE PROC NEAR
    PUSH AX

    ; Erase old paddle before reset
    PUSH_RECT PADDLE_POS_X, PADDLE_POS_Y, PADDLE_WIDTH, PADDLE_HEIGHT, C_DEEP_BLUE

    ; Decrement lives
    DEC BYTE PTR PLAYER_LIVES

    ; Reset ball and paddle positions for next life
    MOV WORD PTR BALL_POS_X, 158
    MOV WORD PTR BALL_POS_Y, 181
    MOV WORD PTR BALL_DX, 2
    MOV WORD PTR BALL_DY, -2
    MOV WORD PTR PADDLE_POS_X, 135
    MOV WORD PTR PADDLE_PREV_X, 135

    ; Brief pause (optional: let player see the miss)
    ; This delay is already in APPLY_DELAY, so just continue

    POP AX
    RET
HANDLE_LOSS_OF_LIFE ENDP