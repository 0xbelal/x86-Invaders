; data.asm - constants, text, tables and variables of the game.
; Included by invaders.asm right after "jmp start", so it is never executed.

; ---------------------------------------------------------------- constants
ARENA_W             equ 27        ; arena columns (right wall is at column 27)
ARENA_H            equ 25        ; arena rows
NUM_INVADERS      equ 12
INVADER_EVERY     equ 40        ; invaders act every 41 frames
BULLET_EVERY      equ 28        ; bullets move every 29 frames
BULLET_SIZE       equ 3         ; status (1 byte) + position (2 bytes)

KEY_ESC          equ 1Bh

DIR_UP            equ 0
DIR_RIGHT         equ 1
DIR_DOWN          equ 2
DIR_LEFT          equ 3

; keys as returned by BIOS int 16h in AX (arrows: AL = 0, AH = scan code)
KEY_LEFT          equ 4B00h
KEY_RIGHT         equ 4D00h

; bullet status
PLAYER_BULLET     equ 'p'
INVADER_BULLET    equ 'i'
EXPLOSION         equ '#'

; colors (foreground on black background)
C_TEXT            equ 07h      ; light gray
C_WALL            equ 08h      ; dark gray
C_PLAYER          equ 03h      ; cyan
C_YELLOW          equ 0Eh      ; bright yellow
C_PURPLE          equ 05h      ; magenta
C_BULLET          equ 04h      ; red
C_MY_BULLET       equ 0Fh      ; white (your bullets)
C_EXPLOSION       equ 02h      ; green

; ---------------------------------------------------------------- text and tables

intro_window:
    db "######################", 0
    db "#                    #", 0
    db "#   SPACE INVADERS   #", 0
    db "#                    #", 0
    db "#   SPACE to start   #", 0
    db "#                    #", 0
    db "######################", 0, 0

menu_window:
    db "######################", 0
    db "#                    #", 0
    db "#  Select difficulty #", 0
    db "#                    #", 0
    db "#  1     Easy        #", 0
    db "#  2    Medium       #", 0
    db "#  3     Hard        #", 0
    db "#                    #", 0
    db "######################", 0, 0

win_window:
    db "######################", 0
    db "#                    #", 0
    db "#    PLAYER  wins    #", 0
    db "#                    #", 0
    db "# Press R to restart #", 0
    db "#                    #", 0
    db "######################", 0, 0

lose_window:
    db "######################", 0
    db "#                    #", 0
    db "#    INVADERS win    #", 0
    db "#                    #", 0
    db "# Press R to restart #", 0
    db "#                    #", 0
    db "######################", 0, 0

controls:
    db "LEFT  = move left", 0
    db "RIGHT = move right", 0
    db "SPACE = shoot", 0
    db "ESC   = quit", 0
    db 0

level_table    db 6, 4, 2       ; easy, medium, hard: invaders shoot every N+1 actions

invader_start:                  ; row, column pairs written as (row << 8) | column
    dw 0102h, 0304h, 0106h, 0308h, 010Ah, 030Ch
    dw 010Eh, 0310h, 0112h, 0314h, 0116h, 0318h

; ---------------------------------------------------------------- variables
x_offset         db ?
last_key         dw ?
shoot_every      db ?
player           dw ?
invaders         dw NUM_INVADERS dup(?)
inv_alive        db ?
inv_dir          db ?
inv_timer        db ?
inv_shoot_timer  db ?
bullet_timer     db ?
bullets_end      dw ?
