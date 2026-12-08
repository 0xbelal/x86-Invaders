; ASM Space Invaders - DOS .COM, split into three files (TASM).
;
;   invaders.asm  the game itself (this file)
;   lib.asm       helpers: input, drawing, movement, bullet list
;   data.asm      constants, texts, tables, variables
;
;   build:  tasm invaders  then  tlink /t invaders   (all three files in the same folder)
;   run:    invaders
;
; Positions are stored like DX: DH = row, DL = column.

.8086
.model tiny
.code
locals                   ; labels starting with @@ are local to the routine above them
jumps
org 100h
entry_point:
    jmp start             ; first instruction at 100h: skip over the data and the helpers

include data.asm
include lib.asm

; ---------------------------------------------------------------- game
start:
    cld

    mov ah, 01h                ; hide the blinking cursor
    mov cx, 2000h
    int 10h

    mov ah, 0Fh                ; AH = number of text columns
    int 10h
    sub ah, 1 + ARENA_W
    sar ah, 1
    mov [x_offset], ah          ; shift needed to center the arena

    call clear_screen           ; intro: wait for SPACE
    mov si, offset intro_window
    call draw_window
    mov bl, ' '
    call wait_for_key

@@again:
    call select_level
    call play                   ; returns SI = the "who won" window
    call draw_window            ; drawn on top of the last frame
    mov bl, 'r'
    call wait_for_key
    jmp @@again

; show the menu, wait for 1/2/3 and store how often the invaders shoot
select_level:
    call clear_screen
    mov si, offset menu_window
    call draw_window
@@wait:
    xor ah, ah
    int 16h
    cmp al, KEY_ESC
    je quit
    sub al, '1'
    cmp al, 2
    ja @@wait                    ; not '1', '2' or '3'
    mov bl, al
    xor bh, bh
    mov al, byte ptr [bx + offset level_table]
    mov [shoot_every], al
    ret

; returns SI = win_window or lose_window
play:
    ; reset the state
    mov word ptr [player], 1401h   ; row 20, column 1
    mov byte ptr [inv_dir], DIR_RIGHT
    mov byte ptr [inv_timer], 0
    mov byte ptr [inv_shoot_timer], 0
    mov byte ptr [inv_alive], NUM_INVADERS
    mov si, offset invader_start
    mov di, offset invaders
    mov cx, NUM_INVADERS
    rep movsw
    mov byte ptr [bullet_timer], 0
    mov word ptr [bullets_end], offset bullets; empty bullet list

@@frame:
    call read_key
    call update_bullets
    call update_player
    call update_invaders

    call clear_screen
    call draw_arena
    call draw_bullets
    call draw_player
    call draw_invaders
    call draw_controls

    cmp word ptr [player], 0        ; player was hit
    je @@lost
    cmp byte ptr [inv_alive], 0     ; all invaders destroyed
    je @@won

    xor cx, cx                  ; wait 5000 microseconds (CX:DX)
    mov dx, 5000
    mov ah, 86h
    int 15h
    jmp @@frame

@@won:
    mov si, offset win_window
    ret
@@lost:
    mov si, offset lose_window
    ret

update_player:
    mov dx, [player]
    mov ax, [last_key]
    cmp ax, KEY_LEFT
    je @@left
    cmp ax, KEY_RIGHT
    je @@right
    cmp al, ' '
    jne @@hit
    mov al, PLAYER_BULLET       ; shoot
    call add_bullet
    jmp @@hit
@@left:
    mov al, DIR_LEFT
    call move_obj
    jmp @@hit
@@right:
    mov al, DIR_RIGHT
    call move_obj
@@hit:
    call hit_test               ; DX = 0 if a bullet hit the player
    mov [player], dx
    ret

draw_player:
    mov dx, [player]
    test dx, dx
    jz @@done
    mov al, 'M'
    mov bl, C_PLAYER
    call draw_at
@@done:
    ret

update_invaders:
    cmp byte ptr [inv_timer], INVADER_EVERY
    je @@act
    inc byte ptr [inv_timer]
    ret
@@act:
    mov byte ptr [inv_timer], 0
    mov si, offset invaders
    mov cx, NUM_INVADERS
@@each:
    mov dx, [si]
    test dx, dx
    jz @@next                    ; already destroyed
    mov al, [inv_dir]
    call move_obj
    call hit_test
    mov [si], dx
    test dx, dx
    jnz @@alive
    dec byte ptr [inv_alive]        ; just got hit
    jmp @@next
@@alive:
    mov al, [inv_shoot_timer]
    cmp al, [shoot_every]
    jne @@next
    mov al, INVADER_BULLET
    call add_bullet
@@next:
    add si, 2
    loop @@each

    ; every (shoot_every + 1) actions all invaders shoot
    mov al, [inv_shoot_timer]
    inc al
    cmp al, [shoot_every]
    jbe @@save_shoot
    xor al, al
@@save_shoot:
    mov [inv_shoot_timer], al

    ; direction cycles: up -> right -> down -> left -> up ...
    mov al, [inv_dir]
    inc al
    and al, 3
    mov [inv_dir], al
    ret

draw_invaders:
    mov si, offset invaders
    mov cx, NUM_INVADERS
@@each:
    mov dx, [si]
    test dx, dx
    jz @@next
    mov al, 'T'
    mov bl, C_YELLOW
    test cl, 1                  ; alternate colors (CL counts 12..1)
    jnz @@draw
    mov bl, C_PURPLE
@@draw:
    call draw_at
@@next:
    add si, 2
    loop @@each
    ret

update_bullets:
    cmp byte ptr [bullet_timer], BULLET_EVERY
    je @@act
    inc byte ptr [bullet_timer]
    ret
@@act:
    mov byte ptr [bullet_timer], 0

    ; 1) remove explosions and bullets that reached the top or bottom row
    mov si, offset bullets
@@check:
    cmp si, [bullets_end]
    je @@move_all
    cmp byte ptr [si], EXPLOSION
    je @@remove
    mov al, [si + 2]            ; row
    test al, al
    jz @@remove
    cmp al, ARENA_H - 1
    je @@remove
    add si, BULLET_SIZE
    jmp @@check
@@remove:
    call remove_bullet          ; next bullet slides into SI, so look at SI again
    jmp @@check

    ; 2) move the rest: player bullets up, invader bullets down
@@move_all:
    mov si, offset bullets
@@move:
    cmp si, [bullets_end]
    je @@done
    mov dx, [si + 1]
    mov al, DIR_UP
    cmp byte ptr [si], PLAYER_BULLET
    je @@step
    mov al, DIR_DOWN
    cmp byte ptr [si], INVADER_BULLET
    jne @@next                   ; explosions stay where they are
@@step:
    call move_obj
    mov [si + 1], dx
@@next:
    add si, BULLET_SIZE
    jmp @@move
@@done:
    ret

draw_bullets:
    mov si, offset bullets
@@next:
    cmp si, [bullets_end]
    je @@done
    mov dx, [si + 1]
    mov al, EXPLOSION
    mov bl, C_EXPLOSION
    cmp byte ptr [si], EXPLOSION
    je @@draw
    mov al, '|'
    mov bl, C_BULLET
    cmp byte ptr [si], PLAYER_BULLET
    jne @@draw
    mov bl, C_MY_BULLET         ; your bullets are white
@@draw:
    call draw_at
    add si, BULLET_SIZE
    jmp @@next
@@done:
    ret

draw_controls:
    mov bl, C_TEXT
    xor dx, dx
    mov si, offset controls
    jmp draw_lines

draw_arena:
    mov al, '#'
    mov bl, C_WALL
    xor dx, dx
@@row:
    mov dl, 0
    call draw_at
    mov dl, ARENA_W
    call draw_at
    inc dh
    cmp dh, ARENA_H
    jb @@row
    ret

; the bullet list grows from here, so this must stay the last thing in the file
bullets          db ?         ; bullet list grows from here

end entry_point
