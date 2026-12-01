; video.asm - Низкоуровневый видеодрайвер MyOS

video_draw_window:
    mov [win_title_ptr], si
    mov [win_y1], ch
    mov [win_x1], cl
    mov [win_y2], dh
    mov [win_x2], dl
    mov [win_color], bh

    pusha

    mov ch, [win_y1]
    mov cl, [win_x1]
    mov dh, [win_y2]
    mov dl, [win_x2]
    mov bh, [win_color]
    mov ax, 0x0600
    int 0x10

    ; Верхний левый угол
    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y1]
    mov dl, [win_x1]
    int 0x10
    mov al, 0xDA
    call video_print_char

    ; Верхний правый угол
    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y1]
    mov dl, [win_x2]
    int 0x10
    mov al, 0xBF
    call video_print_char

    ; Нижний левый угол
    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y2]
    mov dl, [win_x1]
    int 0x10
    mov al, 0xC0
    call video_print_char

    ; Нижний правый угол
    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y2]
    mov dl, [win_x2]
    int 0x10
    mov al, 0xD9
    call video_print_char

    ; Верхняя и нижняя горизонтальные линии
    mov dl, [win_x1]
    inc dl
.horiz_loop:
    cmp dl, [win_x2]
    jge .vert_init

    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y1]
    int 0x10
    mov al, 0xC4
    call video_print_char

    mov ah, 0x02
    mov bh, 0
    mov dh, [win_y2]
    int 0x10
    mov al, 0xC4
    call video_print_char

    inc dl
    jmp .horiz_loop

.vert_init:
    mov dh, [win_y1]
    inc dh
.vert_loop:
    cmp dh, [win_y2]
    jge .draw_title

    mov ah, 0x02
    mov bh, 0
    mov dl, [win_x1]
    int 0x10
    mov al, 0xB3
    call video_print_char

    mov ah, 0x02
    mov bh, 0
    mov dl, [win_x2]
    int 0x10
    mov al, 0xB3
    call video_print_char

    inc dh
    jmp .vert_loop

.draw_title:
    mov dh, [win_y1]
    mov dl, [win_x1]
    add dl, 3
    mov bl, [win_color]
    mov si, [win_title_ptr]
    call video_print_attr_string

    popa
    ret

video_print_char:
    push ax
    push bx
    push cx
    mov ah, 0x09
    mov bh, 0
    mov bl, [win_color]
    mov cx, 1
    int 0x10
    pop cx
    pop bx
    pop ax
    ret

; Печать строки SI с цветом BL в координатах (DH=строка, DL=колонка)
; Сохраняет и восстанавливает исходную позицию аппаратного курсора
video_print_attr_string:
    pusha
    mov [str_row], dh
    mov [str_col], dl
    mov [str_attr], bl

    ; Сохраняем текущую позицию курсора (в DX: DH=строка, DL=колонка)
    mov ah, 0x03
    mov bh, 0
    int 0x10
    push dx

.loop:
    lodsb
    cmp al, 0
    je .done

    push ax
    mov ah, 0x02
    mov bh, 0
    mov dh, [str_row]
    mov dl, [str_col]
    int 0x10
    pop ax

    mov ah, 0x09
    mov bh, 0
    mov bl, [str_attr]
    mov cx, 1
    int 0x10

    inc byte [str_col]
    jmp .loop

.done:
    ; Восстанавливаем исходную позицию курсора
    pop dx
    mov ah, 0x02
    mov bh, 0
    int 0x10

    popa
    ret

; Вывод телетайпом BIOS
video_print_string:
    push ax
    push bx
    mov ah, 0x0e
    mov bh, 0
.loop:
    lodsb
    cmp al, 0
    je .done
    int 0x10
    jmp .loop
.done:
    pop bx
    pop ax
    ret
