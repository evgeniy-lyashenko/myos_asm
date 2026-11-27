; fs.asm - Модуль файлового менеджера (My Computer, Drive C/D, каталоги)

fs_draw_window:
    pusha
    cmp byte [fs_view], 1
    je .view_drive_c
    cmp byte [fs_view], 2
    je .view_subdir

    ; --- РЕЖИМ 0: [ My Computer ] ---
    mov ch, 5
    mov cl, 20
    mov dh, 18
    mov dl, 60
    mov bh, 0x1F
    mov si, msg_win_title
    call video_draw_window

    ; Строка 0: Drive C: (строка 8, колонка 22, ширина 37 символов)
    mov bl, 0x1F
    cmp byte [drive_sel], 0
    jne .dc_norm
    mov bl, 0x0F
.dc_norm:
    mov dh, 8
    mov dl, 22
    mov si, msg_drive_c
    call video_print_attr_string

    ; Строка 1: Drive D: (строка 10, колонка 22, ширина 37 символов)
    mov bl, 0x1F
    cmp byte [drive_sel], 1
    jne .dd_norm
    mov bl, 0x0F
.dd_norm:
    mov dh, 10
    mov dl, 22
    mov si, msg_drive_d
    call video_print_attr_string

    ; Подсказка внизу окна (строка 16, колонка 22, ширина 37 символов)
    mov dh, 16
    mov dl, 22
    mov bl, 0x17
    mov si, msg_mycomp_hint
    call video_print_attr_string
    jmp .done

.view_drive_c:
    ; --- РЕЖИМ 1: [ Local Disk (C:) ] ---
    mov ch, 5
    mov cl, 20
    mov dh, 18
    mov dl, 60
    mov bh, 0x1F
    mov si, msg_drive_c_title
    call video_draw_window

    ; Используем переменную fs_loop_idx вместо регистра CX
    mov byte [fs_loop_idx], 0
.c_loop:
    mov al, [fs_loop_idx]
    cmp al, 4
    jge .c_hint

    mov bl, 0x1F
    cmp al, [file_sel]
    jne .c_item_norm
    mov bl, 0x0F
.c_item_norm:
    mov dh, 8
    add dh, al
    mov dl, 22

    cmp al, 0
    je .c_str0
    cmp al, 1
    je .c_str1
    cmp al, 2
    je .c_str2
    mov si, msg_c_item3
    jmp .c_print
.c_str0:
    mov si, msg_c_item0
    jmp .c_print
.c_str1:
    mov si, msg_c_item1
    jmp .c_print
.c_str2:
    mov si, msg_c_item2
.c_print:
    call video_print_attr_string
    inc byte [fs_loop_idx]
    jmp .c_loop

.c_hint:
    mov dh, 16
    mov dl, 22
    mov bl, 0x17
    mov si, msg_drive_c_hint
    call video_print_attr_string
    jmp .done

.view_subdir:
    ; --- РЕЖИМ 2: Содержимое каталога [SYSTEM] или [DOCS] ---
    mov ch, 5
    mov cl, 20
    mov dh, 18
    mov dl, 60
    mov bh, 0x1F
    cmp byte [sub_dir], 1
    je .sub_docs_t
    mov si, msg_sys_title
    jmp .sub_draw_box
.sub_docs_t:
    mov si, msg_docs_title
.sub_draw_box:
    call video_draw_window

    mov byte [fs_max_tmp], 3
    cmp byte [sub_dir], 1
    jne .sub_init_loop
    mov byte [fs_max_tmp], 2

.sub_init_loop:
    mov byte [fs_loop_idx], 0
.sub_loop:
    mov al, [fs_loop_idx]
    cmp al, [fs_max_tmp]
    jge .sub_hint

    mov bl, 0x1F
    cmp al, [sub_sel]
    jne .sub_item_norm
    mov bl, 0x0F
.sub_item_norm:
    mov dh, 8
    add dh, al
    mov dl, 22

    cmp byte [sub_dir], 1
    je .sub_docs_items

    cmp al, 0
    je .sys_s0
    cmp al, 1
    je .sys_s1
    mov si, msg_sys_fitem2
    jmp .sub_print
.sys_s0:
    mov si, msg_sys_fitem0
    jmp .sub_print
.sys_s1:
    mov si, msg_sys_fitem1
    jmp .sub_print

.sub_docs_items:
    cmp al, 0
    je .docs_s0
    mov si, msg_docs_fitem1
    jmp .sub_print
.docs_s0:
    mov si, msg_docs_fitem0

.sub_print:
    call video_print_attr_string
    inc byte [fs_loop_idx]
    jmp .sub_loop

.sub_hint:
    mov dh, 16
    mov dl, 22
    mov bl, 0x17
    mov si, msg_subdir_hint
    call video_print_attr_string

.done:
    popa
    ret

; Главный диспетчер клавиш для файлового менеджера
fs_handle_keys:
    cmp byte [fs_view], 1
    je handle_drive_c_keys
    cmp byte [fs_view], 2
    je handle_subdir_keys

handle_my_comp_keys:
    cmp ah, 0x48            ; Up
    je .mc_up
    cmp ah, 0x50            ; Down
    je .mc_down
    cmp al, 13              ; Enter
    je .mc_enter
    jmp desktop_loop

.mc_up:
    cmp byte [drive_sel], 0
    je desktop_loop
    dec byte [drive_sel]
    call fs_draw_window
    jmp desktop_loop

.mc_down:
    cmp byte [drive_sel], 1
    jge desktop_loop
    inc byte [drive_sel]
    call fs_draw_window
    jmp desktop_loop

.mc_enter:
    cmp byte [drive_sel], 0
    jne desktop_loop        ; Drive D демонстрационный
    mov byte [fs_view], 1
    mov byte [file_sel], 0
    call fs_draw_window
    jmp desktop_loop

handle_drive_c_keys:
    cmp ah, 0x0E            ; Backspace (скан-код)
    je .dc_back
    cmp al, 0x08            ; Backspace (ASCII)
    je .dc_back
    cmp al, 0x7F            ; Backspace (DEL)
    je .dc_back
    cmp ah, 0x48            ; Up
    je .dc_up
    cmp ah, 0x50            ; Down
    je .dc_down
    cmp al, 13              ; Enter
    je .dc_enter
    jmp desktop_loop

.dc_back:
    mov byte [fs_view], 0
    call fs_draw_window
    jmp desktop_loop

.dc_up:
    cmp byte [file_sel], 0
    je .dc_up_done
    dec byte [file_sel]
.dc_up_done:
    call fs_draw_window
    jmp desktop_loop

.dc_down:
    cmp byte [file_sel], 3
    jge .dc_dn_done
    inc byte [file_sel]
.dc_dn_done:
    call fs_draw_window
    jmp desktop_loop

.dc_enter:
    cmp byte [file_sel], 0
    je .open_sys_dir
    cmp byte [file_sel], 1
    je .open_docs_dir
    jmp desktop_loop

.open_sys_dir:
    mov byte [sub_dir], 0
    mov byte [sub_sel], 0
    mov byte [fs_view], 2
    call fs_draw_window
    jmp desktop_loop

.open_docs_dir:
    mov byte [sub_dir], 1
    mov byte [sub_sel], 0
    mov byte [fs_view], 2
    call fs_draw_window
    jmp desktop_loop

handle_subdir_keys:
    cmp ah, 0x0E            ; Backspace (скан-код)
    je .sub_back
    cmp al, 0x08            ; Backspace (ASCII)
    je .sub_back
    cmp al, 0x7F            ; Backspace (DEL)
    je .sub_back
    cmp ah, 0x48            ; Up
    je .sub_up
    cmp ah, 0x50            ; Down
    je .sub_down
    jmp desktop_loop

.sub_back:
    mov byte [fs_view], 1
    call fs_draw_window
    jmp desktop_loop

.sub_up:
    cmp byte [sub_sel], 0
    je .sub_up_done
    dec byte [sub_sel]
.sub_up_done:
    call fs_draw_window
    jmp desktop_loop

.sub_down:
    mov bl, 2               ; Макс индекс для [SYSTEM] (3 файла -> 0..2)
    cmp byte [sub_dir], 1
    jne .sub_check_max
    mov bl, 1               ; Макс индекс для [DOCS] (2 файла -> 0..1)
.sub_check_max:
    cmp [sub_sel], bl
    jge .sub_dn_done
    inc byte [sub_sel]
.sub_dn_done:
    call fs_draw_window
    jmp desktop_loop
