org 100h 

main:
    ; Initialize Video Mode 12h (640x480 VGA)
    mov ax, 0012h
    int 10h

    ; Set Background to Black
    mov ah, 0Bh
    mov bh, 00h
    mov bl, 00h
    int 10h

    ; Load High Score from file
    call load_highscore

; ------------------------------------------------------------------
; WELCOME SCREEN
; ------------------------------------------------------------------
menu:
    call clrscr             
    call draw_menu_box
    call draw_menu_text
    
menu_anim_loop:
    call draw_tunnel        
    inc byte [tunnel_offset] 

    mov cx, 04000h
delay_menu:
    loop delay_menu

    mov ah, 01h             
    int 16h
    jz menu_anim_loop        

    mov ah, 0                
    int 16h
    
    cmp al, '1'              
    je new_game_start
    cmp al, 0Dh              
    je new_game_start
    cmp al, '3'
    je show_instructions
    cmp al, '5'              
    je exit_game_jump
    cmp ah, 01h              
    je exit_game_jump
    
    jmp menu_anim_loop

exit_game_jump:
    jmp exit_game

new_game_start:
    call sound_start_game   ; SOUND: Start Game
    call reset_game         
    call clrscr
    
    ; --- LEVEL 1 (Normal) ---
    call update_ui_pos      ; Set UI position based on level
    call level_loop
    call level_transition_screen

    ; --- LEVEL 2 (Inverted Screen) ---
    call prepare_next_level 
    call update_ui_pos      ; UI moves to TOP here
    call level_loop
    call level_transition_screen

    ; --- LEVEL 3 (Inverted Controls + Random Bricks) ---
    call prepare_next_level 
    call update_ui_pos      ; UI moves back to BOTTOM
    call level_loop
    
    call clrscr
    call gameover
    jmp menu

show_instructions:
    call clrscr
    call draw_instructions_screen
wait_instr:
    mov ah, 0
    int 16h
    cmp ah, 01h 
    je menu
    cmp al, 0Dh 
    je menu
    jmp wait_instr

; ------------------------------------------------------------------
; LEVEL TRANSITION
; ------------------------------------------------------------------
level_transition_screen:
    call sound_level_complete ; SOUND: Level Complete Fanfare
    call clrscr
    
    ; Draw Thick Light Cyan Border
    mov ah, 06h
    mov al, 0
    mov bh, 0Bh     
    mov ch, 0
    mov cl, 0
    mov dh, 1       
    mov dl, 79
    int 10h
    mov ah, 06h
    mov al, 0
    mov bh, 0Bh
    mov ch, 28
    mov cl, 0
    mov dh, 29      
    mov dl, 79
    int 10h
    mov ah, 06h
    mov al, 0
    mov bh, 0Bh
    mov ch, 0
    mov cl, 0
    mov dh, 29
    mov dl, 2       
    int 10h
    mov ah, 06h
    mov al, 0
    mov bh, 0Bh
    mov ch, 0
    mov cl, 77
    mov dh, 29
    mov dl, 79      
    int 10h

    ; Draw Center Box (Cyan)
    mov ah, 06h
    mov al, 0
    mov bh, 03h     
    mov ch, 10      
    mov cl, 20      
    mov dh, 18      
    mov dl, 60      
    int 10h

    ; Text Strips
    mov ah, 06h
    mov al, 0
    mov bh, 00h     
    mov ch, 12      
    mov cl, 32      
    mov dh, 12      
    mov dl, 48      
    int 10h

    mov byte [cursor_x], 33
    mov byte [cursor_y], 12
    mov si, txt_lvl_comp
    mov bl, 0Eh     
    call print_string_at

    mov ah, 06h
    mov al, 0
    mov bh, 01h     
    mov ch, 15      
    mov cl, 26      
    mov dh, 15      
    mov dl, 54      
    int 10h

    mov byte [cursor_x], 27
    mov byte [cursor_y], 15
    mov si, txt_next_lvl
    mov bl, 0Fh     
    call print_string_at

lt_wait:
    mov ah, 0
    int 16h
    cmp al, ' '
    je lt_exit
    cmp ah, 01h     
    je exit_game_jump
    jmp lt_wait
lt_exit:
    call clrscr     
    ret

; ------------------------------------------------------------------
; FILE I/O
; ------------------------------------------------------------------
load_highscore:
    mov ah, 3Dh
    mov al, 0
    mov dx, filename
    int 21h
    jc load_error
    mov bx, ax
    mov ah, 3Fh
    mov cx, 2
    mov dx, highscore
    int 21h
    mov ah, 3Eh
    int 21h
load_error:
    ret

save_highscore:
    mov ax, [score]
    cmp ax, [highscore]
    jle save_skip
    mov [highscore], ax
    mov ah, 3Ch
    mov cx, 0
    mov dx, filename
    int 21h
    jc save_skip
    mov bx, ax
    mov ah, 40h
    mov cx, 2
    mov dx, highscore
    int 21h
    mov ah, 3Eh
    int 21h
save_skip:
    ret

; ------------------------------------------------------------------
; GAME LOGIC SETUP
; ------------------------------------------------------------------
reset_game:
    mov word [score], 0
    mov byte [lifescore], 0
    mov byte [totalbricks], 28
    mov byte [current_level], 1
    mov byte [is_inverted], 0    ; Normal Screen
    
    ; Level 1 Physics
    mov word [ballx], 320
    mov word [bally], 250
    mov word [ballvel_x], 8   
    mov word [ballvel_y], 8   
    mov word [paddle_speed_w], 24
    mov byte [paddle_speed_b], 3
    
    mov word [start], 1
    
    ; Paddle Position (Bottom Normal)
    mov byte [pdly1], 26
    mov byte [pdly2], 26
    mov byte [pdlx1], 34
    mov byte [pdlx2], 50
    mov word [padx1], 272
    mov word [padx2], 400

    ; Reset Bricks
    mov cx, 7
    mov si, 0
reset_bricks_loop:
    mov byte [checkrow1 + si], 1
    mov byte [checkrow2 + si], 1
    mov byte [checkrow3 + si], 1
    mov byte [checkrow4 + si], 1
    inc si
    loop reset_bricks_loop
    ret

prepare_next_level:
    inc byte [current_level]
    
    ; Reset Ball
    mov word [ballx], 320
    mov word [bally], 250
    mov word [start], 1
    
    ; Reset Bricks
    mov byte [totalbricks], 28
    mov cx, 7
    mov si, 0
prep_reset_loop: 
    mov byte [checkrow1 + si], 1
    mov byte [checkrow2 + si], 1
    mov byte [checkrow3 + si], 1
    mov byte [checkrow4 + si], 1
    inc si
    loop prep_reset_loop

    ; Check Level for Upgrades
    cmp byte [current_level], 2
    je lvl2_setup
    cmp byte [current_level], 3
    je lvl3_setup
    ret

lvl2_setup:
    ; --- LEVEL 2: ROTATE SCREEN ---
    mov byte [is_inverted], 1    ; Enable Inverted Logic
    
    ; Move Paddle to TOP (Row 2 instead of 26)
    mov byte [pdly1], 3
    mov byte [pdly2], 3
    mov word [padx1], 272
    mov word [padx2], 400
    
    ; Increase Speed slightly
    mov word [ballvel_x], 10
    mov word [ballvel_y], 10
    ret

lvl3_setup:
    ; --- LEVEL 3: CRAZY CONTROLS + RANDOM BRICKS ---
    mov byte [is_inverted], 0    ; Screen back to normal
    
    ; Move Paddle back to BOTTOM
    mov byte [pdly1], 26
    mov byte [pdly2], 26
    
    ; Halve Paddle Size
    sub byte [pdlx2], 8
    sub word [padx2], 64
    ret

update_ui_pos:
    ; Set UI Y Position based on level
    cmp byte [current_level], 2
    je set_ui_top
    mov byte [ui_y_pos], 28  ; Bottom
    jmp ui_pos_done
set_ui_top:
    mov byte [ui_y_pos], 1   ; Top
ui_pos_done:
    ret

level_loop:
game_loop_main:
    mov ah, 2Ch
    int 21h
    cmp dl, [previous_position]
    je game_loop_main
    mov [previous_position], dl

    call clrscr
    call drawborder
    call drawpaddle
    call drawbricks   
    call drawball
    
    call check_4_rows
    call checkpaddle
    call showscore
    call show_level_num
    call show_lives     
    call moveball
    call takeinput
    
    cmp byte [totalbricks], 0
    je game_win
    
    cmp byte [lifescore], 3
    jge game_over_logic
    
    jmp game_loop_main

game_win:
    ret

game_over_logic:
    pop ax 
    call sound_game_over_tune ; SOUND: Game Over
    jmp gameover

; ------------------------------------------------------------------
; DRAWING
; ------------------------------------------------------------------
draw_tunnel:
    mov cx, 0 
    mov word [tx1], 0
    mov word [ty1], 0
    mov word [tx2], 639
    mov word [ty2], 479
draw_tunnel_loop:
    push cx
    mov ax, cx
    add al, [tunnel_offset]
    and al, 0Fh 
    cmp al, 0
    jnz set_tunnel_col
    mov al, 1 
set_tunnel_col:
    mov [col], al
    call draw_thick_rect
    add word [tx1], 20
    add word [ty1], 15
    sub word [tx2], 20
    sub word [ty2], 15
    pop cx
    inc cx
    cmp cx, 8
    jne draw_tunnel_loop
    ret

draw_thick_rect:
    mov ah, 0Ch
    mov al, [col]
    mov cx, [tx1]
    mov dx, [ty1]
rect_top: 
    int 10h
    inc dx      
    int 10h
    sub dx, 1
    inc cx
    cmp cx, [tx2]
    jne rect_top
    mov cx, [tx1]
    mov dx, [ty2]
rect_bot: 
    int 10h
    inc dx
    int 10h
    sub dx, 1
    inc cx
    cmp cx, [tx2]
    jne rect_bot
    mov cx, [tx1]
    mov dx, [ty1]
rect_left: 
    int 10h
    inc cx      
    int 10h
    sub cx, 1
    inc dx
    cmp dx, [ty2]
    jne rect_left
    mov cx, [tx2]
    mov dx, [ty1]
rect_right: 
    int 10h
    inc cx
    int 10h
    sub cx, 1
    inc dx
    cmp dx, [ty2]
    jne rect_right
    ret

draw_menu_box:
    mov ah, 6
    mov al, 0
    mov bh, 00h     
    mov ch, 8       
    mov cl, 20      
    mov dh, 22      
    mov dl, 60      
    int 10h
    mov ah, 6
    mov al, 0
    mov bh, 0Fh     
    mov ch, 8
    mov cl, 20
    mov dh, 8
    mov dl, 60
    int 10h 
    mov ah, 6
    mov al, 0
    mov bh, 0Fh
    mov ch, 22
    mov cl, 20
    mov dh, 22
    mov dl, 60
    int 10h 
    ret

draw_menu_text:
    mov byte [cursor_x], 30
    mov byte [cursor_y], 10
    mov si, arr1
    mov bl, 0Eh 
    call print_string_at
    mov byte [cursor_x], 25
    mov byte [cursor_y], 13
    mov si, arr4 
    mov bl, 0Ah 
    call print_string_at
    mov byte [cursor_x], 25
    mov byte [cursor_y], 15
    mov si, arr6 
    mov bl, 0Fh
    call print_string_at
    mov byte [cursor_x], 25
    mov byte [cursor_y], 17
    mov si, arr8 
    mov bl, 0Fh
    call print_string_at
    ret

draw_instructions_screen:
    call drawborder
    mov byte [cursor_x], 30
    mov byte [cursor_y], 4
    mov si, arr6
    mov bl, 0Eh
    call print_string_at
    mov byte [cursor_x], 15
    mov byte [cursor_y], 8
    mov si, rule1
    mov bl, 0Fh
    call print_string_at
    mov byte [cursor_x], 15
    mov byte [cursor_y], 10
    mov si, rule2
    mov bl, 0Fh
    call print_string_at
    mov byte [cursor_x], 15
    mov byte [cursor_y], 12
    mov si, rule3
    mov bl, 0Fh
    call print_string_at
    mov byte [cursor_x], 15
    mov byte [cursor_y], 14
    mov si, rule4
    mov bl, 0Fh
    call print_string_at
    mov byte [cursor_x], 15
    mov byte [cursor_y], 18
    mov si, rule_esc
    mov bl, 0Ch
    call print_string_at
    ret

print_string_at:
print_str_loop:
    mov ah, 02h
    mov bh, 00h 
    mov dh, [cursor_y]
    mov dl, [cursor_x]
    int 10h
    mov al, [si]
    cmp al, '$'     
    je print_str_done
    cmp al, 0       
    je print_str_done
    push bx         
    mov bh, 00h 
    mov cx, 1       
    mov ah, 09h 
    int 10h
    pop bx          
    inc si
    inc byte [cursor_x]
    jmp print_str_loop
print_str_done:
    ret

drawpaddle:
    mov ah, 6
    mov al, 0
    mov bh, 09h      
    mov ch, [pdly1]
    mov cl, [pdlx1]
    mov dh, [pdly2]
    mov dl, [pdlx2]
    int 10h
    ret

; ------------------------------------------------------------------
; DRAW BRICKS WITH SHAPES & ROTATION SUPPORT
; ------------------------------------------------------------------
drawbricks:
    ; Set Offset if Level 2 (Inverted Screen)
    mov byte [brick_offset_y], 0
    cmp byte [is_inverted], 1
    jne start_drawing_bricks
    mov byte [brick_offset_y], 20 ; Move bricks to bottom (Rows 22-28 approx)

start_drawing_bricks:
    ; Row 1 (Red) - SHAPE: Dot
    mov cx, 7
    mov si, 0
    mov byte [col], 0Ch 
draw_r1:
    mov [temp], cx
    cmp byte [checkrow1 + si], 1
    jge draw_c1
    mov bh, 00h
    jmp draw_s1
draw_c1: mov bh, [col]
draw_s1:
    mov ch, [br1y1]
    add ch, [brick_offset_y]
    mov cl, [br1x1 + si]
    mov dh, [br1y2]
    add dh, [brick_offset_y]
    mov dl, [br1x2 + si]
    call apply_level_modifiers 
    mov ah, 6
    mov al, 0
    int 10h     
    
    ; Draw Shape (Dot) if brick exists
    cmp byte [checkrow1 + si], 1
    jl skip_shape1
    mov al, 1 ; Shape type 1
    call draw_brick_shape
skip_shape1:
    inc si
    mov cx, [temp]
    loop draw_r1
    
    ; Row 2 (Yellow) - SHAPE: Horizontal Line
    mov cx, 7
    mov si, 0
    mov byte [col], 0Eh 
draw_r2:
    mov [temp], cx
    cmp byte [checkrow2 + si], 1
    jge draw_c2
    mov bh, 00h
    jmp draw_s2
draw_c2: 
    cmp byte [current_level], 1
    jne set_std_yellow
    cmp si, 3
    jne set_std_yellow
    mov bh, 0Bh     
    jmp draw_s2
set_std_yellow:
    mov bh, [col]   
draw_s2:
    mov ch, [br2y1]
    add ch, [brick_offset_y]
    mov cl, [br2x1 + si]
    mov dh, [br2y2]
    add dh, [brick_offset_y]
    mov dl, [br2x2 + si]
    call apply_level_modifiers
    mov ah, 6
    mov al, 0
    int 10h     

    cmp byte [checkrow2 + si], 1
    jl skip_shape2
    mov al, 2 ; Shape type 2
    call draw_brick_shape
skip_shape2:
    inc si
    mov cx, [temp]
    loop draw_r2
    
    ; Row 3 (Green) - SHAPE: Vertical Line
    mov cx, 7
    mov si, 0
    mov byte [col], 0Ah 
draw_r3:
    mov [temp], cx
    cmp byte [checkrow3 + si], 1
    jge draw_c3
    mov bh, 00h
    jmp draw_s3
draw_c3: mov bh, [col]
draw_s3:
    mov ch, [br3y1]
    add ch, [brick_offset_y]
    mov cl, [br3x1 + si]
    mov dh, [br3y2]
    add dh, [brick_offset_y]
    mov dl, [br3x2 + si]
    call apply_level_modifiers
    mov ah, 6
    mov al, 0
    int 10h     

    cmp byte [checkrow3 + si], 1
    jl skip_shape3
    mov al, 3 ; Shape type 3
    call draw_brick_shape
skip_shape3:
    inc si
    mov cx, [temp]
    loop draw_r3
    
    ; Row 4 (Blue) - SHAPE: Box
    mov cx, 7
    mov si, 0
    mov byte [col], 09h 
draw_r4:
    mov [temp], cx
    cmp byte [checkrow4 + si], 1
    jge draw_c4
    mov bh, 00h
    jmp draw_s4
draw_c4: mov bh, [col]
draw_s4:
    mov ch, [br4y1]
    add ch, [brick_offset_y]
    mov cl, [br4x1 + si]
    mov dh, [br4y2]
    add dh, [brick_offset_y]
    mov dl, [br4x2 + si]
    call apply_level_modifiers
    mov ah, 6
    mov al, 0
    int 10h     

    cmp byte [checkrow4 + si], 1
    jl skip_shape4
    mov al, 4 ; Shape type 4
    call draw_brick_shape
skip_shape4:
    inc si
    mov cx, [temp]
    loop draw_r4
    ret

; Subroutine to draw shapes inside bricks
; AL = Shape Type (1=Dot, 2=H-Line, 3=V-Line, 4=Box)
; CL, CH, DL, DH contain brick char coordinates
draw_brick_shape:
    push ax
    push bx
    push cx
    push dx
    
    ; Calculate Center Pixel roughly
    ; Pixel X = (CL + 2) * 8
    ; Pixel Y = (CH) * 16 + 8
    xor ax, ax
    mov al, cl
    add al, 2
    mov bl, 8
    mul bl
    mov word [pxlx], ax ; Center X
    
    xor ax, ax
    mov al, ch
    mov bl, 16
    mul bl
    add ax, 8
    mov word [pxly], ax ; Center Y

    pop dx 
    pop cx
    push cx 
    push dx
    push ax 
    
    mov ah, 0Ch
    mov al, 0Fh ; White
    mov bh, 00h
    mov cx, [pxlx]
    mov dx, [pxly]
    int 10h ; Draw Center Dot (All shapes have center)
    
    ; Shape Logic
    pop ax 
    
    cmp byte [col], 0Ch ; Red - Dot
    je shape_done
    
    cmp byte [col], 0Eh ; Yellow - H-Line
    je draw_h_line
    
    cmp byte [col], 0Ah ; Green - V-Line
    je draw_v_line
    
    cmp byte [col], 09h ; Blue - Box
    je draw_box
    jmp shape_done

draw_h_line:
    dec cx
    int 10h
    add cx, 2
    int 10h
    jmp shape_done

draw_v_line:
    dec dx
    int 10h
    add dx, 2
    int 10h
    jmp shape_done

draw_box:
    dec cx
    int 10h
    inc cx
    inc cx
    int 10h
    dec cx
    dec dx
    int 10h
    inc dx
    inc dx
    int 10h
    jmp shape_done

shape_done:
    pop bx 
    pop cx
    pop dx
    pop ax
    ret


apply_level_modifiers:
    push ax
    cmp byte [current_level], 2
    je mod_lvl2
    cmp byte [current_level], 3
    je mod_lvl3
    jmp mod_exit

mod_lvl2:
    ; No Width modifier for Level 2, just position (handled in loop)
    jmp mod_exit

mod_lvl3:
    ; Random Size
    mov ax, si
    and ax, 03h 
    sub dl, al  
    jmp mod_exit

mod_exit:
    pop ax
    ret

drawball:
    mov cx, [ballx]
    mov dx, [bally]
ball_horiz_loop:
    mov ah, 0Ch 
    mov al, 0Fh 
    mov bh, 00h 
    int 10h
    inc cx
    mov ax, cx
    sub ax, [ballx]
    cmp ax, [ballsize]
    jng ball_horiz_loop 
    mov cx, [ballx]
    inc dx
    mov ax, dx
    sub ax, [bally]
    cmp ax, [ballsize]
    jng ball_horiz_loop
    ret

; ------------------------------------------------------------------
; PHYSICS & COLLISION
; ------------------------------------------------------------------
check_4_rows:
    ; Variables to hold Brick Collision Y bounds
    ; Normal: Top rows ~33 to 145
    ; Inverted: Bottom rows ~350 to 465
    
    cmp byte [is_inverted], 1
    je check_rows_inverted
    
    ; --- NORMAL CHECK ---
    ; Row 1
    mov byte [brick_type], 0
    mov byte [points_to_add], 7 
    mov si, checkrow1
    mov di, 33 
    mov bp, 50 
    call checkbrick_generic
    ; Row 2
    mov byte [brick_type], 0
    mov byte [points_to_add], 5 
    mov si, checkrow2
    mov di, 61
    mov bp, 88
    call checkbrick_generic
    ; Row 3
    mov byte [brick_type], 0
    mov byte [points_to_add], 3 
    mov si, checkrow3
    mov di, 97
    mov bp, 115
    call checkbrick_generic
    ; Row 4
    mov byte [brick_type], 1    
    mov byte [points_to_add], 1 
    mov si, checkrow4
    mov di, 120 
    mov bp, 145
    call checkbrick_generic
    ret

check_rows_inverted:
    ; --- INVERTED CHECK (Add 320 to Y coords roughly) ---
    ; Row 1
    mov byte [brick_type], 0
    mov byte [points_to_add], 7 
    mov si, checkrow1
    mov di, 353 
    mov bp, 370 
    call checkbrick_generic
    ; Row 2
    mov byte [brick_type], 0
    mov byte [points_to_add], 5 
    mov si, checkrow2
    mov di, 381
    mov bp, 408
    call checkbrick_generic
    ; Row 3
    mov byte [brick_type], 0
    mov byte [points_to_add], 3 
    mov si, checkrow3
    mov di, 417
    mov bp, 435
    call checkbrick_generic
    ; Row 4
    mov byte [brick_type], 1    
    mov byte [points_to_add], 1 
    mov si, checkrow4
    mov di, 440 
    mov bp, 465
    call checkbrick_generic
    ret

checkbrick_generic:
    mov ax, [ballx]
    mov bx, [bally]
    cmp bx, di
    jl generic_ret
    cmp bx, bp
    jg generic_ret
    jmp generic_check
generic_ret:
    ret
generic_check:
    push si
    mov cx, 0
    cmp ax, 40
    jle check_next1
    cmp ax, 104
    jge check_next1
    call hit_brick_logic
    pop si
    ret
check_next1:
    inc si
    cmp ax, 120
    jle check_next2
    cmp ax, 184
    jge check_next2
    call hit_brick_logic
    pop si
    ret
check_next2:
    inc si
    cmp ax, 200
    jle check_next3
    cmp ax, 264
    jge check_next3
    call hit_brick_logic
    pop si
    ret
check_next3:
    inc si
    cmp ax, 280
    jle check_next4
    cmp ax, 344
    jge check_next4
    call hit_brick_logic
    pop si
    ret
check_next4:
    inc si
    cmp ax, 360
    jle check_next5
    cmp ax, 424
    jge check_next5
    call hit_brick_logic
    pop si
    ret
check_next5:
    inc si
    cmp ax, 440
    jle check_next6
    cmp ax, 504
    jge check_next6
    call hit_brick_logic
    pop si
    ret
check_next6:
    inc si
    cmp ax, 520
    jle check_next7
    cmp ax, 584
    jge check_next7
    call hit_brick_logic
    pop si
    ret
check_next7:
    pop si
    ret

hit_brick_logic:
    cmp byte [si], 0
    jle hit_none
    call sound_brick    ; SOUND: Brick Hit
    neg word [ballvel_y]
    dec byte [totalbricks]
    
    mov ax, 0
    mov al, [points_to_add]
    add word [score], ax
    dec byte [si]
    
    cmp byte [current_level], 1
    jne check_std_powerup
    
    lea ax, [checkrow2 + 3] 
    cmp si, ax              
    je apply_expand_paddle
    
check_std_powerup:
    cmp byte [brick_type], 1
    je apply_powerup_pad
    jmp hit_none

apply_expand_paddle:
    add byte [pdlx2], 6     
    add word [padx2], 48    
    call sound_powerup        
    jmp hit_none

apply_powerup_pad:
    test byte [totalbricks], 1
    jz hit_none
    add word [paddle_speed_w], 8
    add byte [paddle_speed_b], 1
    jmp hit_none

hit_none:
    ret

checkpaddle:
    mov ax, [ballx]
    mov bx, [bally]
    
    cmp byte [is_inverted], 1
    je checkpaddle_inverted
    
    ; Normal Paddle Check (Bottom)
    cmp word [ballvel_y], 0
    jle paddle_check_ret
    cmp bx, 416
    jge paddle_check_ret
    cmp bx, 400
    jle paddle_check_ret
    
    ; X collision
    mov cx, [padx2]
    add cx, 5
    cmp ax, cx
    jge paddle_check_ret
    mov cx, [padx1]
    sub cx, 5
    cmp ax, cx
    jle paddle_check_ret
    
    call sound_paddle       ; SOUND: Paddle Hit
    neg word [ballvel_y]
    mov word [bally], 400
    ret

checkpaddle_inverted:
    ; Inverted Paddle Check (Top)
    cmp word [ballvel_y], 0
    jge paddle_check_ret ; If moving down, don't check top paddle
    
    cmp bx, 64   ; Paddle is at Row 3 (~48px)
    jle paddle_inv_hit
    jmp paddle_check_ret
    
paddle_inv_hit:
    cmp bx, 48
    jl paddle_check_ret ; Too far up
    
    ; X collision
    mov cx, [padx2]
    add cx, 5
    cmp ax, cx
    jge paddle_check_ret
    mov cx, [padx1]
    sub cx, 5
    cmp ax, cx
    jle paddle_check_ret
    
    call sound_paddle       ; SOUND: Paddle Hit
    neg word [ballvel_y] ; Bounce Down
    mov word [bally], 65
paddle_check_ret:
    ret

moveball:
    cmp word [start], 1
    jne move_ret_imm
    mov ax, [ballvel_x]
    add [ballx], ax
    mov ax, [border_boundx]
    cmp [ballx], ax
    jl negate_x
    mov ax, [border_x]
    sub ax, [ballsize]
    cmp [ballx], ax
    jg negate_x
    mov ax, [ballvel_y]
    add [bally], ax
    
    ; Y Collision
    cmp byte [is_inverted], 1
    je moveball_inverted
    
    ; Normal Y Collision
    mov ax, [border_boundy]
    cmp [bally], ax
    jl negate_y
    mov ax, [border_y]
    sub ax, [ballsize]
    cmp [bally], ax
    jg handle_life_loss
    ret

moveball_inverted:
    ; Inverted Y Collision (Death at top, bounce at bottom)
    mov ax, 460 ; Bottom Boundary
    cmp [bally], ax
    jg negate_y ; Hit floor, bounce up
    
    mov ax, 20 ; Top Boundary (Death)
    cmp [bally], ax
    jl handle_life_loss
    ret

move_ret_imm:
    ret

handle_life_loss:
    inc byte [lifescore]
    call sound_lose_life    ; SOUND: Life Lost
    mov word [ballx], 320
    mov word [bally], 250
    mov word [start], 1
    mov word [ballvel_y], 6
    ret

negate_x:
    call sound_wall         ; SOUND: Wall Hit
    neg word [ballvel_x]
    ret
negate_y:
    call sound_wall         ; SOUND: Wall Hit
    neg word [ballvel_y]
    ret

; ------------------------------------------------------------------
; INPUT
; ------------------------------------------------------------------
takeinput:
    cmp word [start], 1
    je inp_setup
inp_wait:
    mov ah, 1
    int 16h
    jz inp_setup
    mov ah, 0
    int 16h
    cmp al, ' '
    jne inp_setup
    mov word [start], 1
inp_setup:
    xor bx, bx          
inp_drain:
    mov ah, 1
    int 16h
    jz inp_exec     
    mov ah, 0
    int 16h             
    cmp ah, 01h         
    je inp_exit
    cmp al, '5'         
    je inp_exit
    cmp al, 'p'         
    je inp_pause
    cmp al, 'P'
    je inp_pause
    cmp ah, 4Dh         
    je inp_right
    cmp ah, 4Bh         
    je inp_left
    jmp inp_drain
inp_right:
    mov bx, 1
    jmp inp_drain
inp_left:
    mov bx, 2
    jmp inp_drain
inp_pause:
    call pause_game
    xor bx, bx
    jmp inp_drain
inp_exit:
    jmp exit_game
inp_exec:
    cmp bx, 0
    je inp_ret
    
    ; --- LEVEL 3: INVERT CONTROLS ---
    cmp byte [current_level], 3
    je invert_controls
    
    ; Normal
    cmp bx, 1
    je do_call_right
    cmp bx, 2
    je do_call_left
    jmp inp_ret

invert_controls:
    ; Swap inputs
    cmp bx, 1
    je do_call_left
    cmp bx, 2
    je do_call_right
    jmp inp_ret
    
inp_ret:
    ret
do_call_right:
    call paddlerigth
    ret
do_call_left:
    call paddleft
    ret

paddlerigth:
    cmp byte [pdlx2], 76 
    jge pad_r_exit
    mov ax, [paddle_speed_w]
    add word [padx1], ax      
    add word [padx2], ax
    mov al, [paddle_speed_b]
    add byte [pdlx1], al      
    add byte [pdlx2], al      
pad_r_exit:
    ret 

paddleft:
    mov al, [paddle_speed_b]
    mov bl, [pdlx1]
    sub bl, al
    cmp bl, 2
    jl pad_snap
    
    mov ax, [paddle_speed_w]
    sub word [padx1], ax      
    sub word [padx2], ax
    mov al, [paddle_speed_b]
    sub byte [pdlx1], al      
    sub byte [pdlx2], al      
    ret

pad_snap:
    cmp byte [current_level], 3
    je pad_snap_s
    mov byte [pdlx1], 2
    mov byte [pdlx2], 18
    mov word [padx1], 16
    mov word [padx2], 144
    ret
pad_snap_s:
    mov byte [pdlx1], 2
    mov byte [pdlx2], 10
    mov word [padx1], 16
    mov word [padx2], 80
    ret

pad_l_exit:
    ret 

pause_game:
    call printpause
    mov ax, 0
    int 16h
    cmp al, 'P'
    je resume_game
    cmp al, 'p'
    je resume_game
    cmp al, 'S'
    je resume_game
    cmp al, 's'
    je resume_game
    jmp pause_game
resume_game:
    ret

printpause:
    mov ah, 02h
    mov bh, 00h
    mov dh, 10h
    mov dl, 10h
    int 10h
    mov ah, 09h
    mov dx, pausegame
    int 21h
    ret

; ------------------------------------------------------------------
; UTILS - SOUND ENGINEERING
; ------------------------------------------------------------------
makesound:
    push ax
    push bx
    push cx
    push dx
    mov al, 0B6h
    out 43h, al
    mov ax, di
    out 42h, al
    mov al, ah
    out 42h, al
    in al, 61h
    mov bl, al
    or al, 03h
    out 61h, al
sound_delay:
    nop
    nop
    nop
    dec cx
    jnz sound_delay
    mov al, bl
    out 61h, al
    pop dx
    pop cx
    pop bx
    pop ax
    ret

; START: Rising Slide
sound_start_game:
    mov di, 4000
    mov cx, 500
start_loop:
    call makesound
    sub di, 100
    cmp di, 1000
    jg start_loop
    ret

; GAME OVER: Falling Slide (Sad)
sound_game_over_tune:
    mov di, 1000
    mov cx, 1000
go_loop:
    call makesound
    add di, 50
    cmp di, 6000
    jl go_loop
    ret

; LEVEL COMPLETE: Fanfare (3 distinct notes)
sound_level_complete:
    mov di, 3000
    mov cx, 08000h
    call makesound
    mov di, 2500
    mov cx, 08000h
    call makesound
    mov di, 2000
    mov cx, 0FFFFh
    call makesound
    ret

; BRICK: High Pitch 'Blip'
sound_brick:
    push di
    push cx
    mov di, 1800  ; Higher pitch
    mov cx, 0300h ; Very Short
    call makesound
    pop cx
    pop di
    ret

; PADDLE: Medium Pitch 'Ping'
sound_paddle:
    push di
    push cx
    mov di, 2500
    mov cx, 0400h
    call makesound
    pop cx
    pop di
    ret

; WALL: Low Pitch 'Thud'
sound_wall:
    push di
    push cx
    mov di, 5000  ; Low pitch
    mov cx, 0400h
    call makesound
    pop cx
    pop di
    ret

; POWERUP: Positive Beep
sound_powerup:
    push di
    push cx
    mov di, 1000
    mov cx, 05000h
    call makesound
    pop cx
    pop di
    ret

; LIFE LOST: Falling 'Zip'
sound_lose_life:
    push di
    push cx
    mov di, 2000
    mov cx, 0800h
lose_loop:
    call makesound
    add di, 200
    cmp di, 6000
    jl lose_loop
    pop cx
    pop di
    ret

clrscr:
    mov ah, 06h
    mov al, 0        
    mov bh, 00h      
    mov ch, 0        
    mov cl, 0        
    mov dh, 29       
    mov dl, 79       
    int 10h
    ret

drawborder:
    ; Top Border
    mov ah, 06h
    mov al, 0
    mov bh, 01h      
    mov ch, 0        
    mov cl, 0        
    mov dh, 1        
    mov dl, 79       
    int 10h
    
    ; Left Border
    mov ah, 06h
    mov al, 0
    mov bh, 01h      
    mov ch, 0
    mov cl, 0
    mov dh, 29
    mov dl, 1        
    int 10h
    
    ; Right Border
    mov ah, 06h
    mov al, 0
    mov bh, 01h      
    mov ch, 0
    mov cl, 78       
    mov dh, 29
    mov dl, 79
    int 10h
    ret

show_lives:
    mov byte [cursor_x], 50
    mov al, [ui_y_pos]   ; USE DYNAMIC Y POS
    mov byte [cursor_y], al
    
    mov si, txt_lives
    mov bl, 0Fh
    call print_string_at

    mov al, 3
    sub al, [lifescore]
    add al, 48       
    
    mov ah, 02h
    mov bh, 00h
    mov dh, [ui_y_pos]   ; USE DYNAMIC Y POS
    mov dl, 57       
    int 10h
    
    mov ah, 09h      
    mov bl, 0Ch      
    mov cx, 1
    int 10h
    ret

showscore:
    mov ah, [scrx]
    ; SET SCRY based on Dynamic Variable
    mov al, [ui_y_pos]
    mov [scry], al
    
    mov [tempx1], ah
    mov [tempy1], al
    mov si, 0
    mov cx, 9
score_loop:
    mov [temp], cx
    mov ah, 2
    mov dh, [scry]
    mov dl, [scrx]
    int 10h
    mov al, [arr13 + si]
    mov bx, 0
    mov bl, 0Fh
    mov cx, 1
    mov ah, 09h
    int 10h
    inc si
    inc byte [scrx]
    mov cx, [temp]
    loop score_loop
    call scoredigit
    mov ah, [tempx1]
    mov al, [tempy1]
    mov [scrx], ah
    mov [scry], al
    mov byte [cursor_x], 60
    
    mov al, [ui_y_pos]   ; USE DYNAMIC Y POS
    mov byte [cursor_y], al
    
    mov si, txt_hi
    mov bl, 0Ah 
    call print_string_at
    mov dh, [ui_y_pos]
    mov dl, 64
    mov ax, [highscore]
    call print_num_at
    ret

show_level_num:
    mov byte [cursor_x], 35
    mov al, [ui_y_pos]   ; USE DYNAMIC Y POS
    mov byte [cursor_y], al
    
    mov si, txt_level
    mov bl, 0Fh
    call print_string_at
    mov dh, [ui_y_pos]
    mov dl, 42
    mov al, [current_level]
    mov ah, 0
    call print_num_at
    ret

print_num_at:
    push ax
    mov [tempy1], dh
    mov [tempx1], dl
    mov ah, 2
    int 10h
    pop ax
    mov dx, 0
    mov bx, 10
    mov cx, 0 
num_div_loop:
    div bx
    push dx
    inc cx
    mov dx, 0
    cmp ax, 0
    jne num_div_loop
num_disp_loop:
    pop dx
    add dl, 48
    mov ah, 02h
    int 21h
    loop num_disp_loop
    ret

scoredigit:
    mov ah, 2
    mov dh, [scry]
    mov dl, [scrx]
    int 10h
    mov dx, 0
    mov ax, [score]
    mov bx, 10
score_div_loop:
    mov dx, 0
    cmp ax, 0
    je score_disp_loop
    div bx
    push dx
    inc byte [counter]
    jmp score_div_loop
score_disp_loop:
    cmp byte [counter], 0
    je score_exit
    pop dx
    add dl, 48
    mov ah, 02h
    int 21h
    dec byte [counter]
    jmp score_disp_loop
score_exit:
    ret

gameover:
    call clrscr
    call save_highscore
    
    mov ah, 06h
    mov al, 0
    mov bh, 40h     
    mov ch, 8       
    mov cl, 20      
    mov dh, 22      
    mov dl, 60      
    int 10h
    
    mov byte [cursor_x], 35
    mov byte [cursor_y], 10
    mov si, txt_go
    mov bl, 4Eh     
    call print_string_at
    
    mov byte [cursor_x], 28
    mov byte [cursor_y], 13
    mov si, txt_final
    mov bl, 4Fh     
    call print_string_at
    
    mov dh, 13
    mov dl, 42
    mov ax, [score]
    call print_num_at
    
    mov byte [cursor_x], 28
    mov byte [cursor_y], 15
    mov si, txt_hi_final
    mov bl, 4Fh
    call print_string_at
    
    mov dh, 15
    mov dl, 42
    mov ax, [highscore]
    call print_num_at
    
    mov byte [cursor_x], 30
    mov byte [cursor_y], 19
    mov si, txt_ret_menu
    mov bl, 4Eh     
    call print_string_at
    
go_wait:
    mov ah, 0
    int 16h
    cmp al, ' '
    je go_to_menu
    cmp ah, 01h 
    je go_to_exit
    jmp go_wait

go_to_menu:
    jmp menu

go_to_exit:
    jmp exit_game

exit_game:
    call clrscr
    mov dx, strbs
    mov ah, 9
    int 21h
    mov ah, 4Ch
    int 21h

; ------------------------------------------------------------------
; DATA SECTION
; ------------------------------------------------------------------
section .data

tunnel_offset db 0 
tx1 dw 0
ty1 dw 0
tx2 dw 0
ty2 dw 0
cursor_x db 0
cursor_y db 0
is_inverted db 0
brick_offset_y db 0
ui_y_pos db 28 ; Variable to hold the Y row of score line

strbs db "Backspace Key is pressed", "$"
arr1 db "BRICK BREAKER GAME", "$"
arr4 db "1. NEW GAME (ENTER)", "$"
arr6 db "3. INSTRUCTIONS", "$"
arr8 db "5. EXIT (ESC)", "$"

rule1 db "1. Use LEFT/RIGHT arrows to move.", "$"
rule2 db "2. Break bricks to score points.", "$"
rule3 db "3. Don't let the ball drop!", "$"
rule4 db "4. You have 3 Lives.", "$"
rule_esc db "Press ENTER/ESC to Return", "$"

scr13 db "Score : ", "$"
arr13 db " Score : "
txt_hi db "HI:", "$"
txt_level db "Level: ", "$"
txt_lives db "Lives: ", "$"

pausegame db 'PAUSED - Press P to Resume', '$'
pressS db 'Press S to start the game', '$'

; Game Over Strings
txt_go db "GAME OVER", "$"
txt_final db "Final Score:", "$"
txt_hi_final db "High Score :", "$"
txt_ret_menu db "Press SPACE for Menu", "$"

; Level Complete Strings
txt_lvl_comp db "LEVEL COMPLETE!", "$"
txt_next_lvl db "Press SPACE for Next Level", "$"

lifescore db 0
rem db 0
var1 dw 0
lives db "Lives: "
lx1 db 40
ly1 db 28
lifescore_b db 0
gameoverstr db "GAME OVER"

tx2_temp dw 0
ty2_temp dw 0
temp dw 0
index dw 0

ix1 db 30
iy1 db 8
sx1 db 12
sy1 db 28
gx1 db 25
gy1 db 8

tempx1 db 0
tempy1 db 0
cx1 db 20
cy1 db 10

pdly1 db 26
pdlx1 db 34
pdly2 db 26
pdlx2 db 50

padx1 dw 272
padx2 dw 400

btmy1 db 27
btmx1 db 0
btmy2 db 29
btmx2 db 80

temp1 dw 0

ballx dw 320
bally dw 250
ballsize dw 05h
previous_position db 0
ballvel_x dw 05h
ballvel_y dw 09h
border_x dw 624       
border_y dw 460 ; Ball off-screen limit
border_boundx dw 16   
border_boundy dw 32   

col db 0

; 4 Rows of Bricks
br1y1 db 2
br1x1 db 5,15,25,35,45,55,65
br1y2 db 2
br1x2 db 13,23,33,43,53,63,73
checkrow1 db 1,1,1,1,1,1,1

br2y1 db 4
br2x1 db 5,15,25,35,45,55,65
br2y2 db 4
br2x2 db 13,23,33,43,53,63,73
checkrow2 db 1,1,1,1,1,1,1

br3y1 db 6
br3x1 db 5,15,25,35,45,55,65
br3y2 db 6
br3x2 db 13,23,33,43,53,63,73
checkrow3 db 1,1,1,1,1,1,1

br4y1 db 8
br4x1 db 5,15,25,35,45,55,65
br4y2 db 8
br4x2 db 13,23,33,43,53,63,73
checkrow4 db 1,1,1,1,1,1,1

hrx1 dw 480
hry1 dw 450

pxlx dw 480
pxly dw 450
pxlsize dw 04h

hrx2 dw 530
hry2 dw 450

hrx3 dw 580
hry3 dw 450

hrtempx dw 0
hrtempy dw 0

totalbricks db 28
score dw 0
highscore dw 0
filename db "hi.txt", 0

scrx db 10
scry db 28

counter db 0
start dw 0

; Bonus Variables
points_to_add db 0
brick_type db 0
paddle_speed_w dw 24
paddle_speed_b db 3
current_level db 1

section .bss
mystr resb 50
char resb 1