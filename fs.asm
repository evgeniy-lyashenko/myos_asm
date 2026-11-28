; fs.asm - Динамический файловый менеджер MyOS (VFS)

fs_draw_window:
    pusha
    cmp byte [fs_view], 0
    jne .draw_vfs_dir

    ; ==========================================
    ; РЕЖИМ 0: [ My Computer ]
    ; ==========================================
    mov ch, 5
    mov cl, 20
    mov dh, 18
    mov dl, 60
    mov bh, 0x1F
    mov si, msg_win_title
    call video_draw_window

    ; Drive C:
    mov bl, 0x1F
    cmp byte [drive_sel], 0
    jne .dc_norm
    mov bl, 0x0F
.dc_norm:
    mov dh, 8
    mov dl, 22
    mov si, msg_drive_c
    call video_print_attr_string

    ; Drive D:
    mov bl, 0x1F
    cmp byte [drive_sel], 1
    jne .dd_norm
    mov bl, 0x0F
.dd_norm:
    mov dh, 10
    mov dl, 22
    mov si, msg_drive_d
    call video_print_attr_string

    ; Подсказка
    mov dh, 16
    mov dl, 22
    mov bl, 0x17
    mov si, msg_mycomp_hint
    call video_print_attr_string
    jmp .done

    ; ==========================================
    ; РЕЖИМ 1: Динамический просмотр директории
    ; ==========================================
.draw_vfs_dir:
    call fs_build_title         ; Формируем заголовок окна в fs_title_buf

    mov ch, 5
    mov cl, 20
    mov dh, 18
    mov dl, 60
    mov bh, 0x1F
    mov si, fs_title_buf
    call video_draw_window

    mov byte [fs_scan_idx], 0
    mov byte [fs_match_idx], 0

.scan_loop:
    mov al, [fs_scan_idx]
    cmp al, VFS_MAX_ENTRIES
    jge .scan_done

    call fs_get_entry_ptr       ; DI = адрес записи в vfs_table

    ; Проверяем, активна ли запись (тип != 0)
    cmp byte [di + 12], 0
    je .next_entry

    ; Проверяем совпадение родительской папки
    mov al, [cur_dir_id]
    cmp [di + 13], al
    jne .next_entry

    ; Ограничение вывода на экран (максимум 7 строк в окне)
    mov al, [fs_match_idx]
    cmp al, 7
    jge .next_entry

    ; Форматируем строку в fs_row_buf (Имя + <DIR> или размер)
    call fs_format_row

    ; Определяем цвет выделения
    mov bl, 0x1F
    mov al, [fs_match_idx]
    cmp al, [fs_sel]
    jne .row_norm
    mov bl, 0x0F
.row_norm:
    mov dh, 8
    add dh, [fs_match_idx]
    mov dl, 22
    mov si, fs_row_buf
    call video_print_attr_string

    inc byte [fs_match_idx]

.next_entry:
    inc byte [fs_scan_idx]
    jmp .scan_loop

.scan_done:
    mov al, [fs_match_idx]
    mov [fs_count], al          ; Сохраняем актуальное число элементов в папке

    ; Подсказка внизу окна
    mov dh, 16
    mov dl, 22
    mov bl, 0x17
    mov si, msg_fs_hint
    call video_print_attr_string

.done:
    popa
    ret

; ==========================================
; ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ VFS
; ==========================================

; Вход: AL = индекс записи (0..15) -> Выход: DI = адрес в vfs_table
fs_get_entry_ptr:
    push ax
    push bx
    xor ah, ah
    mov bl, VFS_ENTRY_SIZE
    mul bl
    mov di, vfs_table
    add di, ax
    pop bx
    pop ax
    ret

; Находит запись по номеру в текущем списке (fs_sel) -> Выход: AL = индекс в vfs_table, DI = адрес, CF=1 если не найдено
fs_get_selected_entry:
    push bx
    push cx
    xor cl, cl                  ; Счетчик в таблице (0..15)
    xor bl, bl                  ; Счетчик совпадений в текущей папке
.loop:
    cmp cl, VFS_MAX_ENTRIES
    jge .not_found

    mov al, cl
    call fs_get_entry_ptr
    cmp byte [di + 12], 0
    je .next
    mov al, [cur_dir_id]
    cmp [di + 13], al
    jne .next

    cmp bl, [fs_sel]
    je .found
    inc bl
.next:
    inc cl
    jmp .loop

.found:
    mov al, cl
    clc
    pop cx
    pop bx
    ret

.not_found:
    stc
    pop cx
    pop bx
    ret

; Проверяет, оканчивается ли имя файла в [DI] на ".TXT"
; Выход: CF=0 если .TXT, CF=1 если другое расширение
fs_is_txt_file:
    push ax
    push si
    mov si, di
.find_end:
    lodsb
    cmp al, 0
    jne .find_end
    ; SI указывает на байт после 0, имя должно быть минимум 4 символа (".TXT")
    sub si, 5
    cmp si, di
    jb .not_txt

    cmp byte [si], '.'
    jne .not_txt
    cmp byte [si+1], 'T'
    jne .not_txt
    cmp byte [si+2], 'X'
    jne .not_txt
    cmp byte [si+3], 'T'
    jne .not_txt

    clc
    pop si
    pop ax
    ret

.not_txt:
    stc
    pop si
    pop ax
    ret

; Формирует заголовок окна в fs_title_buf
fs_build_title:
    pusha
    mov al, [cur_dir_id]
    cmp al, 0xFF
    jne .sub_title

    ; Корень диска C:
    mov si, msg_drive_c_title
    mov di, fs_title_buf
.copy_root:
    lodsb
    stosb
    cmp al, 0
    jne .copy_root
    popa
    ret

.sub_title:
    ; Заголовок вида "[ C:\ИМЯ_ПАПКИ ]"
    call fs_get_entry_ptr       ; DI = дескриптор текущей папки
    mov si, di
    mov di, fs_title_buf

    mov byte [di], '['
    mov byte [di+1], ' '
    mov byte [di+2], 'C'
    mov byte [di+3], ':'
    mov byte [di+4], ''
    add di, 5

.copy_name:
    lodsb
    cmp al, 0
    je .finish_title
    stosb
    jmp .copy_name

.finish_title:
    mov byte [di], ' '
    mov byte [di+1], ']'
    mov byte [di+2], 0
    popa
    ret

; Форматирует запись DI в 37-символьную строку fs_row_buf
fs_format_row:
    pusha
    push di                     ; Сохраняем указатель на дескриптор

    ; 1. Заполняем буфер 37 пробелами и ставим 0 в конце
    mov di, fs_row_buf
    mov cx, 37
    mov al, ' '
    rep stosb
    mov byte [di], 0

    pop si                      ; SI = указатель на дескриптор
    push si

    ; 2. Копируем имя (если папка — обрамляем в [ИМЯ])
    mov di, fs_row_buf
    cmp byte [si + 12], 2
    jne .copy_file_name

    mov byte [di], '['
    inc di
.copy_dir_name:
    lodsb
    cmp al, 0
    je .close_dir_bracket
    stosb
    jmp .copy_dir_name
.close_dir_bracket:
    mov byte [di], ']'
    jmp .format_meta

.copy_file_name:
    lodsb
    cmp al, 0
    je .format_meta
    stosb
    jmp .copy_file_name

    ; 3. Записываем <DIR> или размер в колонку 27 буфера
.format_meta:
    pop si                      ; Восстанавливаем указатель на дескриптор
    cmp byte [si + 12], 2
    jne .print_file_size

    ; Это папка -> пишем <DIR>
    mov di, fs_row_buf + 27
    mov si, msg_tag_dir
    mov cx, 5
    rep movsb
    jmp .fmt_done

.print_file_size:
    ; Это файл -> выводим размер из [SI + 14]
    mov ax, [si + 14]
    mov di, fs_row_buf + 27
    call fs_int_to_str          ; Запишет число и сдвинет DI
    mov byte [di], ' '
    mov byte [di+1], 'B'

.fmt_done:
    popa
    ret

; Переводит беззнаковое число AX в ASCII и записывает по адресу DI (DI сдвигается)
fs_int_to_str:
    push ax
    push bx
    push cx
    push dx

    mov bx, 10
    xor cx, cx
.div_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    test ax, ax
    jnz .div_loop

.write_loop:
    pop ax
    add al, '0'
    stosb
    loop .write_loop

    pop dx
    pop cx
    pop bx
    pop ax
    ret

; ==========================================
; ОБРАБОТКА КЛАВИШ ФАЙЛОВОГО МЕНЕДЖЕРА
; ==========================================
fs_handle_keys:
    cmp byte [fs_view], 0
    jne handle_vfs_keys

    ; --- Клавиши в [ My Computer ] ---
    cmp ah, 0x48                ; Up
    je .mc_up
    cmp ah, 0x50                ; Down
    je .mc_down
    cmp al, 13                  ; Enter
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
    jne desktop_loop            ; Drive D: демонстрационный
    mov byte [fs_view], 1
    mov byte [cur_dir_id], 0xFF ; Открываем корень диска C:
    mov byte [fs_sel], 0
    call fs_draw_window
    jmp desktop_loop

    ; --- Клавиши внутри диска C: и подкаталогов ---
handle_vfs_keys:
    cmp ah, 0x0E                ; Backspace (скан-код)
    je .vfs_back
    cmp al, 0x08                ; Backspace (ASCII)
    je .vfs_back
    cmp al, 0x7F                ; Backspace (DEL)
    je .vfs_back
    cmp ah, 0x48                ; Up
    je .vfs_up
    cmp ah, 0x50                ; Down
    je .vfs_down
    cmp al, 13                  ; Enter
    je .vfs_enter
    jmp desktop_loop

.vfs_back:
    mov al, [cur_dir_id]
    cmp al, 0xFF
    je .to_my_computer          ; Из корня C: возвращаемся в My Computer

    ; Поднимаемся на уровень вверх через Parent ID текущей папки
    call fs_get_entry_ptr       ; DI = запись текущей папки
    mov al, [di + 13]           ; Берем ее Parent ID
    mov [cur_dir_id], al
    mov byte [fs_sel], 0
    call fs_draw_window
    jmp desktop_loop

.to_my_computer:
    mov byte [fs_view], 0
    call fs_draw_window
    jmp desktop_loop

.vfs_up:
    cmp byte [fs_sel], 0
    je desktop_loop
    dec byte [fs_sel]
    call fs_draw_window
    jmp desktop_loop

.vfs_down:
    mov al, [fs_count]
    cmp al, 0
    je desktop_loop
    dec al                      ; Макс. индекс = fs_count - 1
    cmp [fs_sel], al
    jge desktop_loop
    inc byte [fs_sel]
    call fs_draw_window
    jmp desktop_loop

.vfs_enter:
    cmp byte [fs_count], 0
    je desktop_loop

    call fs_get_selected_entry  ; AL = индекс в vfs_table, DI = адрес записи
    jc desktop_loop

    ; Если выбрана папка (тип == 2) — проваливаемся в нее
    cmp byte [di + 12], 2
    je .enter_dir

    ; Если выбран файл (тип == 1) — проверяем расширение .TXT
    cmp byte [di + 12], 1
    jne desktop_loop

    call fs_is_txt_file
    jc desktop_loop             ; Если не .TXT (например .SYS / .BIN) — не открываем

    call editor_open            ; AL = индекс файла, DI = дескриптор
    jmp desktop_loop

.enter_dir:
    mov [cur_dir_id], al        ; Новый cur_dir_id = индекс открытой папки
    mov byte [fs_sel], 0
    call fs_draw_window
    jmp desktop_loop
