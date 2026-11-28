; editor.asm - Текстовый просмотрщик и редактор MyOS (.TXT)

; Вход: AL = индекс файла в vfs_table, DI = адрес дескриптора файла
editor_open:
    pusha
    mov [ed_file_idx], al
    mov [ed_entry_ptr], di
    mov byte [editor_active], 1

    ; Загружаем размер файла (ограничиваем максимум 255 байт)
    mov ax, [di + 14]
    cmp ax, 255
    jbe .size_ok
    mov ax, 255
.size_ok:
    mov [ed_len], ax

    ; Очищаем рабочий буфер редактора
    push di
    mov di, ed_buffer
    mov cx, 256
    xor al, al
    rep stosb
    pop di

    ; Копируем содержимое файла из vfs_pool в ed_buffer
    mov si, [di + 16]           ; Указатель на пул данных файла
    mov di, ed_buffer
    mov cx, [ed_len]
    rep movsb

    ; Ставим курсор в конец текста
    mov ax, [ed_len]
    mov [ed_cursor], ax

    ; Формируем заголовок окна "[ Editor: FILENAME.TXT ]"
    call editor_build_title

    ; Включаем мигающий текстовый курсор
    mov ah, 0x01
    mov cx, 0x0607
    int 0x10

    call editor_redraw
    popa
    ret

; Формирует заголовок редактора в ed_title_buf
editor_build_title:
    pusha
    mov si, msg_ed_prefix
    mov di, ed_title_buf
.copy_pref:
    lodsb
    cmp al, 0
    je .copy_fname
    stosb
    jmp .copy_pref

.copy_fname:
    mov si, [ed_entry_ptr]
.fname_loop:
    lodsb
    cmp al, 0
    je .copy_suff
    stosb
    jmp .fname_loop

.copy_suff:
    mov si, msg_ed_suffix
.suff_loop:
    lodsb
    stosb
    cmp al, 0
    jne .suff_loop

    popa
    ret

; Полная перерисовка окна редактора, текста и аппаратного курсора
editor_redraw:
    pusha

    ; 1. Рисуем окно редактора поверх рабочего стола (строки 2..22, колонки 4..75)
    mov ch, 2
    mov cl, 4
    mov dh, 22
    mov dl, 75
    mov bh, 0x1F                ; Синий фон, ярко-белый текст
    mov si, ed_title_buf
    call video_draw_window

    ; 2. Рисуем строку подсказки управления внутри окна (строка 21, колонка 6)
    mov dh, 21
    mov dl, 6
    mov bl, 0x1E                ; Синий фон, желтый текст
    mov si, msg_ed_hint
    call video_print_attr_string

    ; 3. Отрисовка текста из ed_buffer (область текста: строки 4..19, колонки 6..73)
    mov byte [ed_draw_row], 4
    mov byte [ed_draw_col], 6
    mov byte [ed_cur_scr_y], 4
    mov byte [ed_cur_scr_x], 6

    xor bx, bx                  ; BX = текущий индекс байта в ed_buffer

.text_loop:
    ; Проверяем, не совпадает ли текущий индекс с позицией курсора
    cmp bx, [ed_cursor]
    jne .not_cursor_here
    mov al, [ed_draw_row]
    mov [ed_cur_scr_y], al
    mov al, [ed_draw_col]
    mov [ed_cur_scr_x], al

.not_cursor_here:
    cmp bx, [ed_len]
    jge .text_done

    mov al, [ed_buffer + bx]

    ; Обработка CR (13) — пропускаем
    cmp al, 13
    je .next_char

    ; Обработка LF (10) — перевод на новую строку
    cmp al, 10
    je .do_newline

    ; Ограничение по высоте окна (строка <= 19)
    cmp byte [ed_draw_row], 19
    jg .text_done

    ; Выводим символ в текущие координаты
    push bx
    mov ah, 0x02
    mov bh, 0
    mov dh, [ed_draw_row]
    mov dl, [ed_draw_col]
    int 0x10

    mov ah, 0x09
    mov bh, 0
    mov bl, 0x1F
    mov cx, 1
    int 0x10
    pop bx

    inc byte [ed_draw_col]
    cmp byte [ed_draw_col], 74  ; Перенос строки при достижении правой границы (73)
    jl .next_char

.do_newline:
    inc byte [ed_draw_row]
    mov byte [ed_draw_col], 6

.next_char:
    inc bx
    jmp .text_loop

.text_done:
    ; Если курсор стоит в самом конце текста (ed_cursor == ed_len)
    cmp bx, [ed_cursor]
    jne .set_hw_cursor
    mov al, [ed_draw_row]
    mov [ed_cur_scr_y], al
    mov al, [ed_draw_col]
    mov [ed_cur_scr_x], al

.set_hw_cursor:
    ; Ограничиваем экранный курсор пределами текстовой области
    cmp byte [ed_cur_scr_y], 19
    jle .y_ok
    mov byte [ed_cur_scr_y], 19
.y_ok:
    mov ah, 0x02
    mov bh, 0
    mov dh, [ed_cur_scr_y]
    mov dl, [ed_cur_scr_x]
    int 0x10

    popa
    ret

; ==========================================
; ОБРАБОТКА КЛАВИШ В РЕДАКТОРЕ
; ==========================================
editor_handle_keys:
    ; ESC -> Выйти без сохранения
    cmp al, 27
    je .exit_no_save

    ; F2 (скан-код 0x3C) -> Сохранить и выйти
    cmp ah, 0x3C
    je .save_and_exit

    ; Стрелка Влево (0x4B)
    cmp ah, 0x4B
    je .move_left

    ; Стрелка Вправо (0x4D)
    cmp ah, 0x4D
    je .move_right

    ; Backspace (скан-код 0x0E или ASCII 0x08 / 0x7F)
    cmp ah, 0x0E
    je .do_backspace
    cmp al, 0x08
    je .do_backspace
    cmp al, 0x7F
    je .do_backspace

    ; Enter (ASCII 13) -> Вставляем перевод строки LF (10)
    cmp al, 13
    je .insert_newline

    ; Обычные печатаемые ASCII-символы (32..126)
    cmp al, 32
    jb desktop_loop
    cmp al, 126
    ja desktop_loop
    jmp .insert_char

; --- Перемещение курсора влево ---
.move_left:
    cmp word [ed_cursor], 0
    je desktop_loop
    dec word [ed_cursor]
    ; Если попали на CR (13), перешагиваем еще на 1 символ влево
    mov bx, [ed_cursor]
    cmp byte [ed_buffer + bx], 13
    jne .left_done
    cmp word [ed_cursor], 0
    je .left_done
    dec word [ed_cursor]
.left_done:
    call editor_redraw
    jmp desktop_loop

; --- Перемещение курсора вправо ---
.move_right:
    mov ax, [ed_cursor]
    cmp ax, [ed_len]
    jge desktop_loop
    inc word [ed_cursor]
    ; Если попали на CR (13), перешагиваем через него
    mov bx, [ed_cursor]
    cmp bx, [ed_len]
    jge .right_done
    cmp byte [ed_buffer + bx], 13
    jne .right_done
    inc word [ed_cursor]
.right_done:
    call editor_redraw
    jmp desktop_loop

; --- Вставка символа в позицию курсора ---
.insert_newline:
    mov al, 10                  ; Символ перевода строки LF

.insert_char:
    cmp word [ed_len], 254      ; Проверка переполнения буфера (макс 255 байт)
    jge desktop_loop

    ; Сдвигаем хвост буфера от ed_len до ed_cursor вправо на 1 байт
    mov cx, [ed_len]
    sub cx, [ed_cursor]         ; Сколько байт нужно сдвинуть
    mov si, ed_buffer
    add si, [ed_len]            ; SI = конец текста (ed_buffer + ed_len)
    mov di, si
    inc di                      ; DI = SI + 1

    std                         ; Копируем с конца в начало (DF=1)
    inc cx                      ; Включая завершающий 0
    rep movsb
    cld                         ; Обязательно возвращаем DF=0!

    ; Записываем новый символ на место курсора
    mov bx, [ed_cursor]
    mov [ed_buffer + bx], al
    inc word [ed_len]
    inc word [ed_cursor]

    call editor_redraw
    jmp desktop_loop

; --- Удаление символа перед курсором (Backspace) ---
.do_backspace:
    cmp word [ed_cursor], 0
    je desktop_loop

    ; Сдвигаем хвост от ed_cursor до ed_len влево на 1 байт
    mov cx, [ed_len]
    sub cx, [ed_cursor]
    inc cx                      ; Включая завершающий 0

    mov di, ed_buffer
    add di, [ed_cursor]
    dec di                      ; DI = ed_cursor - 1
    mov si, di
    inc si                      ; SI = ed_cursor

    cld
    rep movsb

    dec word [ed_len]
    dec word [ed_cursor]

    call editor_redraw
    jmp desktop_loop

; --- Сохранение файла в пул VFS и выход ---
.save_and_exit:
    mov di, [ed_entry_ptr]

    ; 1. Обновляем размер файла в таблице дескрипторов
    mov ax, [ed_len]
    mov [di + 14], ax

    ; 2. Копируем содержимое из ed_buffer обратно в vfs_pool
    mov di, [di + 16]           ; Адрес слота файла в vfs_pool
    mov si, ed_buffer
    mov cx, 256
    cld
    rep movsb

; --- Выход из редактора на рабочий стол ---
.exit_no_save:
    mov byte [editor_active], 0

    ; Скрываем мигающий курсор обратно для рабочего стола
    mov ah, 0x01
    mov ch, 0x32
    int 0x10

    call ui_draw_desktop
    jmp desktop_loop
