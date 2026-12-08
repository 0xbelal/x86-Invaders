; lib.asm - helper routines shared by the whole game (input, drawing, movement, bullet list).
; Included by invaders.asm. Nothing here is specific to one screen of the game.

; ---------------------------------------------------------------- input / exit
; wait until the key in BL is pressed
wait_for_key:
    xor ah, ah
    int 16h
    cmp al, KEY_ESC
    je quit
    cmp al, bl
    jne wait_for_key
    ret

; non-blocking read: last_key = pressed key (AX from BIOS), or 0 if there is none
read_key:
    mov ah, 01h
    int 16h
    jz @@none
    xor ah, ah
    int 16h
    cmp al, KEY_ESC
    je quit
    mov [last_key], ax
    ret
@@none:
    mov word ptr [last_key], 0
    ret

; leave the game: clear the screen, bring the cursor back and return to DOS
quit:
    call clear_screen
    mov ah, 01h                ; show the cursor again
    mov cx, 0607h
    int 10h
    mov ah, 02h                ; cursor to the top-left corner
    xor bh, bh
    xor dx, dx
    int 10h
    mov ax, 4C00h              ; DOS: exit program
    int 21h

; ---------------------------------------------------------------- movement and bullet list
; move the object in DX one step in direction AL (clamped to the arena)
move_obj:
    cmp al, DIR_RIGHT
    je @@right
    cmp al, DIR_DOWN
    je @@down
    cmp al, DIR_LEFT
    je @@left
    test dh, dh                 ; up
    jz @@done
    dec dh
    ret
@@down:
    cmp dh, ARENA_H - 1
    jae @@done
    inc dh
    ret
@@left:
    cmp dl, 1
    jbe @@done
    dec dl
    ret
@@right:
    cmp dl, ARENA_W - 1
    jae @@done
    inc dl
@@done:
    ret

; add a bullet (status in AL) next to the shooter at DX
add_bullet:
    push dx
    push di
    cmp al, PLAYER_BULLET
    jne @@down
    dec dh                      ; player bullets start above the shooter
    jmp @@store
@@down:
    inc dh                      ; invader bullets start below it
@@store:
    mov di, [bullets_end]
    mov [di], al
    mov [di + 1], dx
    add di, BULLET_SIZE
    mov [bullets_end], di
    pop di
    pop dx
    ret

; remove the bullet at SI (the following bullets shift down into its slot)
remove_bullet:
    push si
    push di
    push cx
    mov di, si
    add si, BULLET_SIZE
    mov cx, [bullets_end]
    sub cx, si
    rep movsb
    sub word ptr [bullets_end], BULLET_SIZE
    pop cx
    pop di
    pop si
    ret

; if a bullet is at position DX: that bullet explodes and DX becomes 0 (= destroyed)
hit_test:
    push si
    mov si, offset bullets
@@next:
    cmp si, [bullets_end]
    je @@done
    cmp [si + 1], dx
    jne @@skip
    xor dx, dx
    mov byte ptr [si], EXPLOSION
@@skip:
    add si, BULLET_SIZE
    jmp @@next
@@done:
    pop si
    ret

; ---------------------------------------------------------------- drawing
clear_screen:
    mov ax, 0700h              ; scroll window up by 0 lines = clear
    mov bh, 0Fh
    xor cx, cx
    mov dx, 1950h
    int 10h
    ret

; put character AL with color BL at screen position DX
put_char:
    push ax
    push cx
    mov ah, 02h                ; move cursor
    xor bh, bh
    int 10h
    mov ah, 09h                ; write character + color at the cursor
    mov cx, 1
    int 10h
    pop cx
    pop ax
    ret

; put character AL with color BL at arena position DX (shifted to the centered arena)
draw_at:
    add dl, [x_offset]
    call put_char
    sub dl, [x_offset]
    ret

; print the 0-terminated string at SI starting at screen position DX; SI ends after the 0
print_string:
    push dx
@@char:
    lodsb
    test al, al
    jz @@done
    call put_char
    inc dl
    jmp @@char
@@done:
    pop dx
    ret

; print consecutive strings, one per row, starting at DX (list ends with an extra 0 byte)
draw_lines:
    cmp byte ptr [si], 0
    je @@done
    call print_string
    inc dh
    jmp draw_lines
@@done:
    ret

; draw a text window (list of strings at SI) in the middle of the screen
draw_window:
    mov bl, C_TEXT
    mov dh, 5
    mov dl, [x_offset]
    add dl, 3
    jmp draw_lines
