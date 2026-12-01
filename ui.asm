; ui.asm - Интерфейс рабочего стола, панелей и меню MyOS

ui_draw_desktop:
    pusha
    ; 1. Синий фон рабочего стола
    mov ax, 0x0600
    mov bh, 0x17
    mov cx, 0x0000
    mov dx, 0x184F
    int 0x10

    ; 2. Верхняя панель и принудительное обновление часов
    mov byte [last_second], 0xFF
    call ui_draw_top_bar

    ; 3. Окно файлового менеджера
    call fs_draw_window

    ; 4. Нижняя панель задач
    mov ax, 0x0600
    mov bh, 0x70
    mov cx, 0x1800
    mov dx, 0x184F
    int 0x10

    mov dh, 24
    mov dl, 2
    mov bl, 0x70
    mov si, msg_desktop_nav
    call video_print_attr_string

    ; 5. Поверх рисуем активное модальное окно или выпадающее меню
    cmp byte [newfile_active], 1
    jne .check_delfile
    call fs_draw_newfile_modal
    jmp .done

.check_delfile:
    cmp byte [delfile_active], 1
    jne .check_modal
    call fs_draw_delfile_modal
    jmp .done

.check_modal:
    cmp byte [modal_open], 1
    jne .check_menu
    call ui_draw_about_modal
    jmp .done

.check_menu:
    cmp byte [active_menu], 0
    je .done
    call ui_draw_dropdown

.done:
    popa
    ret

ui_draw_top_bar:
    pusha
    ; Очищаем левую и центральную часть верхней панели (колонки 0..65)
    mov ax, 0x0600
    mov bh, 0x70
    mov cx, 0x0000
    mov dx, 0x0041
    int 0x10

    ; Вкладка File (колонка 2)
    mov bl, 0x70
    cmp byte [active_menu], 1
    jne .file_normal
    mov bl, 0x0F
.file_normal:
    mov dh, 0
    mov dl, 2
    mov si, msg_menu_file
    call video_print_attr_string

    ; Вкладка System (колонка 11)
    mov bl, 0x70
    cmp byte [active_menu], 2
    jne .sys_normal
    mov bl, 0x0F
.sys_normal:
    mov dh, 0
    mov dl, 11
    mov si, msg_menu_system
    call video_print_attr_string

    ; Отрисовка часов в правой части (колонки 66..79)
    mov ax, 0x0600
    mov bh, 0x70
    mov cx, 0x0042
    mov dx, 0x004F
    int 0x10

    mov byte [last_second], 0xFF
    call clock_update
    popa
    ret

ui_draw_dropdown:
    pusha
    cmp byte [active_menu], 2
    je .sys_box

    ; Рамка меню File (строки 1..4, колонки 1..19)
    mov ch, 1
    mov cl, 1
    mov dh, 4
    mov dl, 19
    mov bh, 0x70
    mov si, msg_empty
    call video_draw_window
    jmp .draw_items

.sys_box:
    ; Рамка меню System (строки 1..4, колонки 10..28)
    mov ch, 1
    mov cl, 10
    mov dh, 4
    mov dl, 28
    mov bh, 0x70
    mov si, msg_empty
    call video_draw_window

.draw_items:
    call ui_draw_menu_items
    popa
    ret

ui_draw_menu_items:
    pusha
    cmp byte [active_menu], 2
    je .sys_items

    ; Пункт 0 меню File
    mov bl, 0x70
    cmp byte [menu_sel], 0
    jne .f0_norm
    mov bl, 0x0F
.f0_norm:
    mov dh, 2
    mov dl, 2
    mov si, msg_file_mitem0
    call video_print_attr_string

    ; Пункт 1 меню File
    mov bl, 0x70
    cmp byte [menu_sel], 1
    jne .f1_norm
    mov bl, 0x0F
.f1_norm:
    mov dh, 3
    mov dl, 2
    mov si, msg_file_mitem1
    call video_print_attr_string
    jmp .done

.sys_items:
    ; Пункт 0 меню System
    mov bl, 0x70
    cmp byte [menu_sel], 0
    jne .s0_norm
    mov bl, 0x0F
.s0_norm:
    mov dh, 2
    mov dl, 11
    mov si, msg_sys_mitem0
    call video_print_attr_string

    ; Пункт 1 меню System
    mov bl, 0x70
    cmp byte [menu_sel], 1
    jne .s1_norm
    mov bl, 0x0F
.s1_norm:
    mov dh, 3
    mov dl, 11
    mov si, msg_sys_mitem1
    call video_print_attr_string

.done:
    popa
    ret

ui_draw_about_modal:
    pusha
    mov ch, 7
    mov cl, 22
    mov dh, 15
    mov dl, 58
    mov bh, 0x70
    mov si, msg_about_title
    call video_draw_window

    mov dh, 9
    mov dl, 25
    mov bl, 0x70
    mov si, msg_about_line1
    call video_print_attr_string

    mov dh, 11
    mov dl, 25
    mov bl, 0x70
    mov si, msg_about_line2
    call video_print_attr_string

    mov dh, 13
    mov dl, 33
    mov bl, 0x0F
    mov si, msg_about_btn
    call video_print_attr_string
    popa
    ret
