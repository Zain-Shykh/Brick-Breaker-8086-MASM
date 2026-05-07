# Iteration 2 Implementation Checklist for GAME.ASM

This is your step-by-step roadmap to convert the static game screen into a fully playable Level 1.

---

## PHASE 1: Add Runtime Game State Variables to .DATA (Completed)

Replace the fixed EQU constants with runtime variables. These live in the .DATA section and persist across frames.

### Step 1.1: Ball State
```asm
; Ball position and direction (runtime variables, not EQU)
BALL_POS_X      DW 158              ; ball current X (starts at paddle center)
BALL_POS_Y      DW 181              ; ball current Y (starts above paddle)
BALL_DX         DW 2                ; direction X: +2 or -2 (will be signed)
BALL_DY         DW -2               ; direction Y: -2 or +2 (negative = upward)
BALL_SIZE_W     DW 4                ; ball width
BALL_SIZE_H     DW 4                ; ball height
```

### Step 1.2: Paddle State
```asm
; Paddle position and dimensions (runtime variables)
PADDLE_POS_X    DW 135              ; paddle left edge X (will change with input)
PADDLE_POS_Y    DW 185              ; paddle Y (stays fixed)
PADDLE_WIDTH    DW 50               ; paddle width (will change per level in Iteration 3)
PADDLE_HEIGHT   DW 5                ; paddle height
PADDLE_STEP     DW 4                ; pixels per move (4px is smooth)
```

### Step 1.3: Brick Grid State
```asm
; Brick array: 4 rows x 14 columns = 56 bricks
; Each byte: 1 = alive, 0 = destroyed
BRICK_ALIVE     DB 56 DUP(1)        ; all bricks start alive

; Brick dimensions and grid
BRICK_GRID_W    DW 18               ; brick pixel width
BRICK_GRID_H    DW 8                ; brick pixel height
BRICK_GRID_GAP  DW 2                ; gap between bricks
BRICK_STEP_X    DW 20               ; 18 + 2 (column step)
BRICK_STEP_Y    DW 10               ; 8 + 2 (row step)
BRICK_COLS      DW 14
BRICK_ROWS      DW 4
BRICK_MARGIN_X  DW 20               ; left margin (centers grid)
BRICK_START_Y   DW 25               ; top Y of brick area

; Temporary loop counters during brick drawing
BRICK_LOOP_ROW  DB 0
BRICK_LOOP_COL  DB 0
BRICK_LOOP_CLR  DB 0
BRICK_LOOP_X    DW 0
BRICK_LOOP_Y    DW 0
```

### Step 1.4: Game State
```asm
; Score, lives, level
PLAYER_SCORE    DW 0                ; current score
PLAYER_LIVES    DB 3                ; lives remaining
CURRENT_LEVEL   DB 1                ; level number (always 1 for Iteration 2)

; Game loop control
GAME_STATE      DB 0                ; 0=playing, 1=game_over, 2=paused
GAME_RUNNING    DB 1                ; 1 = keep looping, 0 = exit to menu
```

### Step 1.5: Collision Detection Helpers
```asm
; Temporary variables for collision checks (reusable across frames)
COLLISION_TYPE  DB 0                ; 0=none, 1=wall, 2=paddle, 3=brick
COLLISION_BRICK_IDX DB 0            ; which brick was hit (0-55)
```

Status: Completed on 2026-05-07 — variables added to `GAME.ASM` (Phase 1 implemented).

---

## PHASE 2: Rewrite SHOW_GAME_SCREEN as the Main Entry Point

This procedure is called when "Start Game" is selected from the menu.

### Step 2.1: Clear the old code
Delete the current SHOW_GAME_SCREEN body (lines 59-192 in GAME.ASM).
Replace with this skeleton:

```asm
;============================================================================
; SHOW_GAME_SCREEN - Iteration 2: Entry point for Level 1 gameplay
; Initializes the level, draws the starting board, enters the main game loop
; Returns to caller (Main Menu) when game over
;============================================================================1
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
```

---

## PHASE 3: Add INIT_LEVEL Procedure

This procedure sets up Level 1's initial state. Call it once at the start of SHOW_GAME_SCREEN and again after each life loss.

```asm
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
```

---

## PHASE 4: Add DRAW_STATIC_LAYOUT Procedure

This draws the playfield background, HUD area, brick grid, initial paddle, and ball.
Call this once after INIT_LEVEL, or call it again if you need a full redraw (e.g., after a level transition).

```asm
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
    MOV AX, WORD PTR PADDLE_POS_X
    MOV BX, AX
    MOV AX, WORD PTR PADDLE_POS_Y
    MOV DX, AX
    MOV AX, WORD PTR PADDLE_WIDTH
    PUSH AX
    MOV AX, WORD PTR PADDLE_HEIGHT
    PUSH AX
    MOV AL, C_CYAN
    PUSH AX
    MOV AX, DX
    PUSH AX
    MOV AX, BX
    PUSH AX
    CALL DRAW_RECT

    ; ---- Draw ball at starting position ----
    MOV AX, WORD PTR BALL_POS_X
    MOV BX, AX
    MOV AX, WORD PTR BALL_POS_Y
    MOV DX, AX
    MOV AX, WORD PTR BALL_SIZE_W
    PUSH AX
    MOV AX, WORD PTR BALL_SIZE_H
    PUSH AX
    MOV AL, C_WHITE
    PUSH AX
    MOV AX, DX
    PUSH AX
    MOV AX, BX
    PUSH AX
    CALL DRAW_RECT

    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    RET
DRAW_STATIC_LAYOUT ENDP
```

---

## PHASE 5: Add GAME_LOOP Procedure

This is the frame loop that runs every iteration.
The order of operations matches the project specification exactly.

```asm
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
```

---

## PHASE 6: Add Input Procedure

Handle left/right arrow and A/D keys to move paddle. Use non-blocking input.

```asm
;============================================================================
; READ_INPUT - Non-blocking keyboard input
; Checks if key is available; if yes, checks for left/right/ESC
; Sets PADDLE_DIRECTION: -1=left, 0=none, +1=right
;============================================================================
READ_INPUT PROC NEAR
    PUSH AX
    PUSH BX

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
```

---

## PHASE 7: Add Paddle Movement Procedure

Move and redraw the paddle with boundary checking.

```asm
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
    ; Push DRAW_RECT parameters manually
    MOV AX, WORD PTR PADDLE_POS_X
    PUSH AX                        ; X
    MOV AX, WORD PTR PADDLE_POS_Y
    PUSH AX                        ; Y
    MOV AX, WORD PTR PADDLE_WIDTH
    PUSH AX                        ; width
    MOV AX, WORD PTR PADDLE_HEIGHT
    PUSH AX                        ; height
    MOV AL, C_CYAN
    PUSH AX                        ; color
    CALL DRAW_RECT

    POP DX
    POP CX
    POP BX
    POP AX
    RET
MOVE_PADDLE ENDP
```

---

## PHASE 8: Add Ball Erase and Update Procedures

```asm
;============================================================================
; ERASE_BALL - Overwrite ball's current position with background color
; Called before updating ball position
;============================================================================
ERASE_BALL PROC NEAR
    PUSH AX
    PUSH BX

    ; Redraw the ball area with background color (deep blue)
    MOV AX, WORD PTR BALL_POS_X
    PUSH AX                        ; X
    MOV AX, WORD PTR BALL_POS_Y
    PUSH AX                        ; Y
    MOV AX, WORD PTR BALL_SIZE_W
    PUSH AX                        ; width
    MOV AX, WORD PTR BALL_SIZE_H
    PUSH AX                        ; height
    MOV AL, C_DEEP_BLUE
    PUSH AX                        ; color
    CALL DRAW_RECT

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

    MOV AX, WORD PTR BALL_POS_X
    PUSH AX                        ; X
    MOV AX, WORD PTR BALL_POS_Y
    PUSH AX                        ; Y
    MOV AX, WORD PTR BALL_SIZE_W
    PUSH AX                        ; width
    MOV AX, WORD PTR BALL_SIZE_H
    PUSH AX                        ; height
    MOV AL, C_WHITE
    PUSH AX                        ; color
    CALL DRAW_RECT

    POP BX
    POP AX
    RET
DRAW_BALL ENDP
```

---

## PHASE 9: Add Collision Detection (Main Dispatcher)

```asm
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
```

---

## PHASE 10: Add Wall Collision Detection

```asm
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
```

---

## PHASE 11: Add Paddle Collision Detection

```asm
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

    ; ---- HIT: Reverse ball Y direction ----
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
```

---

## PHASE 12: Add Brick Collision Detection

This is the most complex collision. It determines which brick cell the ball occupies and destroys it if alive.

```asm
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
    ; brick_col = (ball_x - brick_margin_x) / brick_step_x
    ; brick_row = (ball_y - brick_start_y) / brick_step_y

    MOV AX, WORD PTR BALL_POS_X
    SUB AX, WORD PTR BRICK_MARGIN_X
    CMP AX, 0
    JL @@CB_NO_HIT              ; ball is left of brick grid
    XOR DX, DX
    DIV WORD PTR BRICK_STEP_X   ; AX = col, DX = remainder
    MOV BX, AX                  ; BX = column index

    CMP BX, WORD PTR BRICK_COLS
    JGE @@CB_NO_HIT             ; column out of range

    MOV AX, WORD PTR BALL_POS_Y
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
```

---

## PHASE 13: Add Brick Grid Drawing and Erasing

```asm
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
    PUSH AX                     ; save X

    MOV AX, CX
    MUL WORD PTR BRICK_STEP_Y   ; AX = row * step_y
    ADD AX, WORD PTR BRICK_START_Y
    PUSH AX                     ; save Y

    ; Get brick color from row
    MOV AX, CX
    LEA BX, BrickColors
    ADD BX, AX
    MOV AL, [BX]
    PUSH AX                     ; color

    ; Push DRAW_RECT params: color, height, width, Y, X
    MOV AX, WORD PTR BRICK_GRID_H
    PUSH AX
    MOV AX, WORD PTR BRICK_GRID_W
    PUSH AX
    POP AX                      ; retrieve Y (it's on stack)
    MOV DX, AX
    PUSH DX
    POP AX                      ; retrieve X
    MOV BX, AX
    PUSH BX

    CALL DRAW_RECT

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

;============================================================================
; ERASE_BRICK_AT_GRID_CELL - Erase one brick by row/col index
; Input: BX = col, CX = row
;============================================================================
ERASE_BRICK_AT_GRID_CELL PROC NEAR
    PUSH AX
    PUSH DX

    ; Calculate X = BRICK_MARGIN_X + col * BRICK_STEP_X
    MOV AX, BX
    MUL WORD PTR BRICK_STEP_X
    ADD AX, WORD PTR BRICK_MARGIN_X
    PUSH AX                     ; X

    ; Calculate Y = BRICK_START_Y + row * BRICK_STEP_Y
    MOV AX, CX
    MUL WORD PTR BRICK_STEP_Y
    ADD AX, WORD PTR BRICK_START_Y
    PUSH AX                     ; Y

    ; Erase with background color
    MOV AX, WORD PTR BRICK_GRID_W
    PUSH AX                     ; width
    MOV AX, WORD PTR BRICK_GRID_H
    PUSH AX                     ; height
    MOV AL, C_DEEP_BLUE
    PUSH AX                     ; color

    CALL DRAW_RECT

    POP DX
    POP AX
    RET
ERASE_BRICK_AT_GRID_CELL ENDP
```

---

## PHASE 14: Add HUD Update

Display score, lives, level, and player name in real-time.

```asm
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
```

---

## PHASE 15: Add Frame Delay

Control game speed by inserting a delay each frame.

```asm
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
```

---

## PHASE 16: Add End-Condition Checking

Determine when the game should end (win or lose).

```asm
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
```

---

## PHASE 17: Add Life Loss Handler

What happens when the ball falls below the paddle.

```asm
;============================================================================
; HANDLE_LOSS_OF_LIFE - Ball was missed; decrement lives, reset ball/paddle
; Called when ball Y > 195 (off-screen bottom)
; If lives > 0, reset and continue; if lives = 0, game over handled by CHECK_END_CONDITIONS
;============================================================================
HANDLE_LOSS_OF_LIFE PROC NEAR
    PUSH AX

    ; Decrement lives
    DEC BYTE PTR PLAYER_LIVES

    ; Reset ball and paddle positions for next life
    MOV WORD PTR BALL_POS_X, 158
    MOV WORD PTR BALL_POS_Y, 181
    MOV WORD PTR BALL_DX, 2
    MOV WORD PTR BALL_DY, -2
    MOV WORD PTR PADDLE_POS_X, 135

    ; Brief pause (optional: let player see the miss)
    ; This delay is already in APPLY_DELAY, so just continue

    POP AX
    RET
HANDLE_LOSS_OF_LIFE ENDP
```

---

## Verification Checklist

After you complete all 17 phases, test the following in order:

- [ ] **Phase 1-2**: Code compiles without errors
- [ ] **Phase 3-4**: INIT_LEVEL and DRAW_STATIC_LAYOUT work; screen shows bricks/paddle/ball
- [ ] **Phase 5-6**: Ball moves continuously; paddle reacts to input
- [ ] **Phase 7-10**: Ball bounces off walls and top correctly
- [ ] **Phase 11**: Ball bounces off paddle correctly
- [ ] **Phase 12-13**: Bricks disappear when hit; score increases
- [ ] **Phase 14-15**: HUD updates, game speed is reasonable
- [ ] **Phase 16-17**: Ball resets after miss; game ends at 0 lives

---

## Next Steps

Once Iteration 2 is complete and tested:

1. Verify all marking criteria from Iteration 2 checklist in the project statement are met
2. Record a 3–6 minute video demonstrating menu → game → lose lives → game over
3. Write the updated documentation
4. Only then start Iteration 3 (multiple levels, bonuses, win screen)

---
