; data.asm - Глобальные переменные состояния и строки MyOS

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

; --- Переменные интерфейса и меню ---
active_menu:   db 0
menu_sel:      db 0
modal_open:    db 0

; --- Переменные файлового менеджера ---
fs_view:       db 0
drive_sel:     db 0
file_sel:      db 0
sub_dir:       db 0
sub_sel:       db 0
fs_loop_idx:   db 0
fs_max_tmp:    db 0

; --- Строки экрана приветствия ---
msg_kernel_loaded: db 'Kernel loaded successfully. Press Enter to continue...', 13, 10, 0
msg_welcome:       db 'Welcome to MyOS!', 0
msg_navbar:        db '[ENTER] Open Desktop   [ESC] Reboot Computer', 0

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

; --- Строки файлового менеджера (строго 37 символов для рамок 20..60) ---
msg_win_title:     db '[ My Computer ]', 0
msg_drive_c:       db 'Drive C:    Total 1TB  Free 500GB    ', 0
msg_drive_d:       db 'Drive D:    Total 1TB  Free 500GB    ', 0
msg_mycomp_hint:   db '[Up/Dn] Select  [Enter] Open         ', 0

msg_drive_c_title: db '[ Local Disk (C:) ]', 0
msg_c_item0:       db '[SYSTEM]                   <DIR>     ', 0
msg_c_item1:       db '[DOCS]                     <DIR>     ', 0
msg_c_item2:       db 'README.TXT                 128 B     ', 0
msg_c_item3:       db 'KERNEL.SYS                  4 KB     ', 0
msg_drive_c_hint:  db '[Up/Dn] Move [Enter] Open [BkSp] Back', 0

msg_sys_title:     db '[ C:\SYSTEM ]', 0
msg_sys_fitem0:    db 'BOOT.BIN                   512 B     ', 0
msg_sys_fitem1:    db 'IO.SYS                      2 KB     ', 0
msg_sys_fitem2:    db 'CONFIG.SYS                  64 B     ', 0

msg_docs_title:    db '[ C:\DOCS ]', 0
msg_docs_fitem0:   db 'NOTES.TXT                  256 B     ', 0
msg_docs_fitem1:   db 'TODO.TXT                   128 B     ', 0

msg_subdir_hint:   db '[Up/Dn] Move            [BkSp] Back  ', 0
