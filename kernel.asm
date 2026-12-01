; kernel.asm - Ядро MyOS (Главный модуль)
[org 0x1000]

TZ_OFFSET equ 3             ; Часовой пояс (UTC+3 / MSK)

start:
    cli
    cld                     ; Гарантируем чтение строк вперед (DF=0)
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00          ; Безопасный стек
    sti                     ; Обязательно разрешаем аппаратные прерывания (IRQ0, IRQ1)

    ; Очистка буфера клавиатуры BIOS после старта/перезагрузки
.flush_kbd:
    mov ah, 0x01
    int 0x16
    jz .kbd_ready
    mov ah, 0x00
    int 0x16
    jmp .flush_kbd
.kbd_ready:

    ; Включаем стандартный текстовый режим 80x25 и очищаем экран
    mov ax, 0x0003
    int 0x10

    ; Сразу переходим к экрану приветствия
    jmp welcome_screen

welcome_screen:
    ; Включаем стандартный мигающий курсор
    mov ah, 0x01
    mov cx, 0x0607
    int 0x10

    ; 1. Очистка экрана и установка желтого фона с белым текстом (0x6F)
    mov ax, 0x0600
    mov bh, 0x6F
    mov cx, 0x0000
    mov dx, 0x174F          ; Оставляем нижнюю строку (24) для панели
    int 0x10

    ; 2. Отрисовка панели навигации на строке 24 (0x70 - серый фон, черный текст)
    mov ax, 0x0600
    mov bh, 0x70
    mov cx, 0x1800
    mov dx, 0x184F
    int 0x10

    ; 3. Вывод текста приветствия в центре экрана
    mov ah, 0x02
    mov bh, 0
    mov dh, 11
    mov dl, 32
    int 0x10

    mov si, msg_welcome
    call video_print_string

    ; 4. Вывод подсказки на панели навигации (строка 24, колонка 8)
    mov ah, 0x02
    mov bh, 0
    mov dh, 24
    mov dl, 8
    int 0x10

    mov si, msg_navbar
    call video_print_string

    ; 5. Вычисляем время окончания 5-секундного ожидания (91 тик BIOS ~ 5.0 сек)
    mov ah, 0x00
    int 0x1A                ; CX:DX = текущее число тиков с полуночи (18.2 тика/сек)
    add dx, 91
    adc cx, 0
    mov [welcome_end_lo], dx
    mov [welcome_end_hi], cx

.key_loop:
    ; Проверяем системный таймер BIOS (int 0x1A / AH=00h)
    mov ah, 0x00
    int 0x1A
    cmp cx, [welcome_end_hi]
    ja init_desktop         ; Старшее слово больше -> 5 секунд прошло
    jb .check_key
    cmp dx, [welcome_end_lo]
    jae init_desktop        ; Младшее слово достигло цели -> 5 секунд прошло

.check_key:
    ; Неблокирующая проверка нажатия клавиши
    mov ah, 0x01
    int 0x16
    jz .key_loop

    mov ah, 0x00
    int 0x16
    cmp al, 27              ; ESC -> немедленная перезагрузка
    je reboot
    cmp al, 13              ; Enter -> немедленный переход на Рабочий Стол
    je init_desktop
    jmp .key_loop

; ==========================================
; ИНИЦИАЛИЗАЦИЯ И ЦИКЛ РАБОЧЕГО СТОЛА
; ==========================================
init_desktop:
    ; Скрываем мигающий текстовый курсор на рабочем столе
    mov ah, 0x01
    mov ch, 0x32
    int 0x10

    mov byte [active_menu], 0
    mov byte [menu_sel], 0
    mov byte [modal_open], 0
    mov byte [editor_active], 0
    mov byte [newfile_active], 0
    mov byte [delfile_active], 0
    mov byte [fs_view], 0
    mov byte [drive_sel], 0
    mov byte [cur_dir_id], 0xFF
    mov byte [fs_sel], 0
    mov byte [fs_count], 0

    call ui_draw_desktop

desktop_loop:
    ; Обновляем часы реального времени в правом верхнем углу
    call clock_update

    ; Неблокирующая проверка нажатия клавиши
    mov ah, 0x01
    int 0x16
    jz desktop_loop         ; Если клавиша не нажата, продолжаем обновлять часы

    ; Считываем нажатую клавишу из буфера
    mov ah, 0x00
    int 0x16

    ; 0. Если открыт текстовый редактор
    cmp byte [editor_active], 1
    jne .check_newfile
    jmp editor_handle_keys

.check_newfile:
    ; 0.5. Если открыт диалог создания файла (F3)
    cmp byte [newfile_active], 1
    jne .check_delfile
    jmp newfile_handle_keys

.check_delfile:
    ; 0.6. Если открыт диалог подтверждения удаления файла (Delete)
    cmp byte [delfile_active], 1
    jne .check_modal
    jmp delfile_handle_keys

.check_modal:
    ; 1. Если открыто модальное окно "About MyOS"
    cmp byte [modal_open], 1
    jne .check_menu
    jmp handle_modal_keys

.check_menu:
    ; 2. Если открыто выпадающее меню (File или System)
    cmp byte [active_menu], 0
    je .check_hotkeys
    jmp handle_menu_keys

.check_hotkeys:
    ; 3. Базовые горячие клавиши рабочего стола
    cmp ah, 0x3B            ; F1 -> Меню File
    jne .not_f1
    jmp open_file_menu
.not_f1:
    cmp ah, 0x3C            ; F2 -> Меню System
    jne .not_f2
    jmp open_sys_menu
.not_f2:
    cmp al, 27              ; ESC -> Перезагрузка
    jne .pass_to_fs
    jmp reboot

.pass_to_fs:
    ; 4. Передаем управление модулю файловой системы
    jmp fs_handle_keys

; --- Обработка клавиш в модальном окно ---
handle_modal_keys:
    cmp al, 13              ; Enter закрывает окно
    je .close_modal
    cmp al, 27              ; ESC закрывает окно
    je .close_modal
    jmp desktop_loop

.close_modal:
    mov byte [modal_open], 0
    call ui_draw_desktop
    jmp desktop_loop

; --- Открытие меню ---
open_file_menu:
    mov byte [active_menu], 1
    mov byte [menu_sel], 0
    call ui_draw_top_bar
    call ui_draw_dropdown
    jmp desktop_loop

open_sys_menu:
    mov byte [active_menu], 2
    mov byte [menu_sel], 0
    call ui_draw_top_bar
    call ui_draw_dropdown
    jmp desktop_loop

; --- Обработка навигации внутри открытого меню ---
handle_menu_keys:
    cmp al, 27              ; ESC закрывает меню
    je .close_menu
    cmp ah, 0x3B            ; Повторное F1 закрывает меню
    je .close_menu
    cmp ah, 0x3C            ; Повторное F2 закрывает меню
    je .close_menu

    cmp ah, 0x48            ; Стрелка Вверх
    je .menu_up
    cmp ah, 0x50            ; Стрелка Вниз
    je .menu_down
    cmp ah, 0x4B            ; Стрелка Влево
    je .menu_switch
    cmp ah, 0x4D            ; Стрелка Вправо
    je .menu_switch
    cmp al, 13              ; Enter -> Выполнить выбранный пункт
    je .menu_exec
    jmp desktop_loop

.close_menu:
    mov byte [active_menu], 0
    call ui_draw_desktop
    jmp desktop_loop

.menu_up:
    cmp byte [menu_sel], 0
    je .set_sel_1
    mov byte [menu_sel], 0
    jmp .redraw_items
.set_sel_1:
    mov byte [menu_sel], 1
    jmp .redraw_items

.menu_down:
    cmp byte [menu_sel], 1
    je .set_sel_0
    mov byte [menu_sel], 1
    jmp .redraw_items
.set_sel_0:
    mov byte [menu_sel], 0

.redraw_items:
    call ui_draw_menu_items
    jmp desktop_loop

.menu_switch:
    cmp byte [active_menu], 1
    je .to_sys
    mov byte [active_menu], 1
    jmp .switched
.to_sys:
    mov byte [active_menu], 2
.switched:
    mov byte [menu_sel], 0
    call ui_draw_desktop
    call ui_draw_dropdown
    jmp desktop_loop

.menu_exec:
    cmp byte [active_menu], 1
    je .exec_file
    jmp .exec_sys

.exec_file:
    cmp byte [menu_sel], 0
    je .do_refresh
    mov byte [active_menu], 0
    jmp welcome_screen

.do_refresh:
    mov byte [active_menu], 0
    call ui_draw_desktop
    jmp desktop_loop

.exec_sys:
    cmp byte [menu_sel], 0
    je .do_about
    jmp reboot

.do_about:
    mov byte [active_menu], 0
    mov byte [modal_open], 1
    call ui_draw_desktop
    call ui_draw_about_modal
    jmp desktop_loop

reboot:
    cli
    ; Сбрасываем контроллер клавиатуры 8042 (аппаратный сброс CPU)
.wait_8042:
    in al, 0x64
    test al, 0x02
    jnz .wait_8042
    mov al, 0xFE
    out 0x64, al
    ; Резервный вектор перезагрузки BIOS
    mov ax, 0x0040
    mov ds, ax
    mov word [0x0072], 0x1234
    jmp 0xFFFF:0x0000

; ==========================================
; ПОДКЛЮЧЕНИЕ МОДУЛЕЙ СИСТЕМЫ
; ==========================================
%include "video.asm"
%include "clock.asm"
%include "ui.asm"
%include "fs.asm"
%include "editor.asm"
%include "data.asm"

; Выравнивание под размер 20 секторов (10240 байт)
times 10240-($-$$) db 0
