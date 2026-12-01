; data.asm - Глобальные переменные состояния, строки и VFS MyOS

; --- Переменные видеодрайвера ---
win_y1:        db 0
win_x1:        db 0
win_y2:        db 0
win_x2:        db 0
win_color:     db 0
win_title_ptr: dw 0

str_row:       db 0
str_col:       db 0
str_attr:      db 0

; --- Переменные часов ---
last_second:   db 0xFF
tmp_min:       db 0
tmp_sec:       db 0
clock_str:     db '00:00:00 MSK', 0

; --- Переменные таймера экрана приветствия ---
welcome_end_lo: dw 0
welcome_end_hi: dw 0

; --- Переменные интерфейса и меню ---
active_menu:   db 0
menu_sel:      db 0
modal_open:    db 0

; --- Переменные динамического файлового менеджера ---
fs_view:        db 0            ; 0 = My Computer, 1 = Просмотр диска C: / папок
drive_sel:      db 0            ; 0 = C:, 1 = D:
cur_dir_id:     db 0xFF         ; 0xFF = корень C:, иначе индекс папки в vfs_table
fs_sel:         db 0            ; Индекс выбранного элемента в текущем окне (0..fs_count-1)
fs_count:       db 0            ; Количество элементов в текущей директории
fs_scan_idx:    db 0            ; Счетчик сканирования таблицы
fs_match_idx:   db 0            ; Счетчик найденных элементов
fs_row_buf:     times 72 db 0   ; Буфер строки для отрисовки (71 символ + 0)
fs_title_buf:   times 24 db 0   ; Динамический заголовок окна

; --- Переменные диалога создания файла (F3) ---
newfile_active: db 0            ; 1 = открыто окно создания файла
nf_len:         db 0            ; Текущая длина вводимого имени (0..7)
nf_name_buf:    times 16 db 0   ; Буфер вводимого имени файла

; --- Переменные диалога подтверждения удаления (Delete) ---
delfile_active: db 0            ; 1 = открыто окно подтверждения удаления
del_file_idx:   db 0            ; Индекс удаляемого файла в vfs_table
del_entry_ptr:  dw 0            ; Адрес дескриптора удаляемого файла
del_sel:        db 0            ; 0 = [ Yes ], 1 = [ No ]

; --- Переменные текстового редактора ---
editor_active: db 0             ; 1 = открыт текстовый редактор
ed_file_idx:   db 0             ; Индекс редактируемого файла в vfs_table
ed_entry_ptr:  dw 0             ; Адрес дескриптора редактируемого файла
ed_len:        dw 0             ; Текущая длина текста в редакторе
ed_cursor:     dw 0             ; Позиция курсора в ed_buffer (0..ed_len)
ed_draw_row:   db 0             ; Вспомогательная строка при отрисовке
ed_draw_col:   db 0             ; Вспомогательная колонка при отрисовке
ed_cur_scr_y:  db 0             ; Экранная строка аппаратного курсора
ed_cur_scr_x:  db 0             ; Экранная колонка аппаратного курсора
ed_title_buf:  times 32 db 0    ; Буфер заголовка окна редактора
ed_buffer:     times 256 db 0   ; Рабочий буфер редактирования текста

; --- Строки экрана приветствия ---
msg_welcome:       db 'Welcome to MyOS!', 0
msg_navbar:        db 'Auto-starting Desktop in 5s...   [ENTER] Open Now   [ESC] Reboot', 0

; --- Строки панелей и меню ---
msg_menu_file:     db ' File ', 0
msg_menu_system:   db ' System ', 0
msg_desktop_nav:   db '[F1] File  [F2] System  [ESC] Reboot | MyOS Desktop', 0
msg_empty:         db 0

msg_file_mitem0:   db 'Refresh Desktop  ', 0
msg_file_mitem1:   db 'Exit to Welcome  ', 0
msg_sys_mitem0:    db 'About MyOS       ', 0
msg_sys_mitem1:    db 'Reboot PC        ', 0

; --- Строки окна About MyOS ---
msg_about_title:   db '[ About MyOS ]', 0
msg_about_line1:   db 'MyOS Real Mode Operating System', 0
msg_about_line2:   db 'Architecture: x86 16-bit (BIOS)', 0
msg_about_btn:     db '[ Enter / ESC ]', 0

; --- Строки файлового менеджера (ширина внутренней области = 71 символ) ---
msg_win_title:     db '[ My Computer ]', 0
msg_drive_c:       db 'Drive C:    Total 1TB  Free 500GB                                      ', 0
msg_drive_d:       db 'Drive D:    Total 1TB  Free 500GB                                      ', 0
msg_mycomp_hint:   db '[Up/Dn] Select  [Enter] Open                                           ', 0

msg_drive_c_title: db '[ Local Disk (C:) ]', 0
msg_fs_hint_c:     db '[Up/Dn] Select  [Enter] Open  [F3] NewTXT  [Del] DeleteTXT  [BkSp] Back', 0
msg_tag_dir:       db '<DIR>', 0
msg_tag_bytes:     db ' B', 0

; --- Строки диалога создания файла (F3) ---
msg_nf_title:        db '[ Create New .TXT File ]', 0
msg_nf_prompt:       db 'Enter filename (up to 7 chars):', 0
msg_nf_ext:          db '.TXT', 0
msg_nf_space:        db ' ', 0
msg_nf_hint:         db '[Enter] Create   [ESC] Cancel', 0
msg_nf_content_pref: db 'Welcome from ', 0

; --- Строки диалога подтверждения удаления (Delete) ---
msg_del_title:     db '[ Confirm Delete ]', 0
msg_del_prompt:    db 'Delete this .TXT file?', 0
msg_del_yes:       db '[ Yes ]', 0
msg_del_no:        db '[ No ]', 0
msg_del_hint:      db '[Lt/Rt] Select  [Enter] OK  [ESC] Cancel', 0

; --- Строки текстового редактора ---
msg_ed_prefix:     db '[ Editor: ', 0
msg_ed_suffix:     db ' ]', 0
msg_ed_hint:       db '[F2] Save & Exit   [ESC] Exit without Save   [Arrows] Move Cursor', 0

; ==========================================
; ВИРТУАЛЬНАЯ ФАЙЛОВАЯ СИСТЕМА (RAM-DISK)
; Формат записи (20 байт):
;   +0  [12 байт] Имя (0-терминированное)
;   +12 [1 байт]  Тип: 0=пусто, 1=файл, 2=папка
;   +13 [1 байт]  Parent ID (0xFF = корень C:)
;   +14 [2 байта] Размер в байтах
;   +16 [2 байта] Указатель на буфер данных в vfs_pool
;   +18 [2 байта] Резерв
; ==========================================
VFS_MAX_ENTRIES equ 16
VFS_ENTRY_SIZE  equ 20
VFS_SLOT_SIZE   equ 256

vfs_table:
    ; Индекс 0: Папка [SYSTEM] в корне (0xFF)
    db 'SYSTEM', 0, 0, 0, 0, 0, 0
    db 2, 0xFF
    dw 0, 0, 0

    ; Индекс 1: Папка [DOCS] в корне (0xFF)
    db 'DOCS', 0, 0, 0, 0, 0, 0, 0, 0
    db 2, 0xFF
    dw 0, 0, 0

    ; Индекс 2: README.TXT в корне (0xFF) -> 'Welcome from README.TXT' (23 байта)
    db 'README.TXT', 0, 0
    db 1, 0xFF
    dw 23, vfs_pool + (2 * VFS_SLOT_SIZE), 0

    ; Индекс 3: KERNEL.SYS в корне (0xFF)
    db 'KERNEL.SYS', 0, 0
    db 1, 0xFF
    dw 24, vfs_pool + (3 * VFS_SLOT_SIZE), 0

    ; Индекс 4: BOOT.BIN внутри SYSTEM (Parent = 0)
    db 'BOOT.BIN', 0, 0, 0, 0
    db 1, 0
    dw 19, vfs_pool + (4 * VFS_SLOT_SIZE), 0

    ; Индекс 5: CONFIG.SYS внутри SYSTEM (Parent = 0)
    db 'CONFIG.SYS', 0, 0
    db 1, 0
    dw 22, vfs_pool + (5 * VFS_SLOT_SIZE), 0

    ; Индекс 6: NOTES.TXT внутри DOCS (Parent = 1)
    db 'NOTES.TXT', 0, 0, 0
    db 1, 1
    dw 26, vfs_pool + (6 * VFS_SLOT_SIZE), 0

    ; Индекс 7: TODO.TXT внутри DOCS (Parent = 1)
    db 'TODO.TXT', 0, 0, 0, 0
    db 1, 1
    dw 29, vfs_pool + (7 * VFS_SLOT_SIZE), 0

    ; Индексы 8..15: Свободные слоты для новых/скопированных файлов
    times (8 * VFS_ENTRY_SIZE) db 0

; Пул данных файлов (16 слотов по 256 байт)
vfs_pool:
    times (2 * VFS_SLOT_SIZE) db 0 ; Слоты 0, 1 (папки)

    ; Слот 2: README.TXT (23 байта)
    db 'Welcome from README.TXT'
    times (VFS_SLOT_SIZE - 23) db 0

    ; Слот 3: KERNEL.SYS
    db '[BINARY KERNEL IMAGE x86]'
    times (VFS_SLOT_SIZE - 24) db 0

    ; Слот 4: BOOT.BIN
    db '[MBR BOOTLOADER 512B]'
    times (VFS_SLOT_SIZE - 19) db 0

    ; Слот 5: CONFIG.SYS (22 байта)
    db 'TZ=UTC+3', 13, 10, 'MODE=80x25', 13, 10
    times (VFS_SLOT_SIZE - 22) db 0

    ; Слот 6: NOTES.TXT (26 байт)
    db 'Meeting notes: finish VFS.'
    times (VFS_SLOT_SIZE - 26) db 0

    ; Слот 7: TODO.TXT (29 байт)
    db '1. Text Editor', 13, 10, '2. Copy/Paste'
    times (VFS_SLOT_SIZE - 29) db 0

    ; Слоты 8..15: Пустые буферы
    times (8 * VFS_SLOT_SIZE) db 0
