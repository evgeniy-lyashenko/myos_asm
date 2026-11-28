; boot.asm - Загрузчик MyOS
[org 0x7c00]

KERNEL_OFFSET equ 0x1000    ; Адрес в памяти для ядра

    ; Явный сброс регистра CS через дальний переход
    jmp 0x0000:init

init:
    cld                     ; Гарантируем чтение строк вперед (DF=0)
    xor ax, ax              ; Тотальное обнуление сегментных регистров
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7c00

    ; Сохраняем номер диска, переданный BIOS в регистре DL
    mov [boot_drive], dl

    ; Очистка экрана стандартным серым цветом (0x07)
    mov ax, 0x0600
    mov bh, 0x07
    mov cx, 0x0000
    mov dx, 0x184F
    int 0x10

    ; Установка курсора на первую строку (Строка 0, Колонка 0)
    mov ah, 0x02
    mov bh, 0
    mov dh, 0
    mov dl, 0
    int 0x10

    ; Вывод сообщения о старте загрузчика
    mov si, msg_boot
    call print_string

    ; Ожидание 5 секунд (5 000 000 микросекунд)
    mov cx, 0x004C
    mov dx, 0x4B40
    mov ah, 0x86
    int 0x15

    ; Настройка цикла на 3 попытки чтения
    mov di, 3
.retry_read:
    xor ax, ax
    mov dl, [boot_drive]
    int 0x13
    jc .next_try

    ; Функция чтения секторов BIOS (20 секторов = 10240 байт)
    xor ax, ax
    mov es, ax              ; ES = 0x0000
    mov bx, KERNEL_OFFSET   ; BX = 0x1000 -> 0x0000:0x1000
    
    mov ax, 0x0214          ; AH=02 (чтение), AL=20 (0x14 секторов = 10240 байт)
    mov ch, 0               ; Цилиндр 0
    mov dh, 0               ; Головка 0
    mov cl, 2               ; Сектор 2
    mov dl, [boot_drive]    
    int 0x13
    jnc .success            

.next_try:
    dec di                  
    jnz .retry_read         

    jmp disk_error

.success:
    jmp 0x0000:KERNEL_OFFSET

disk_error:
    mov si, msg_error
    call print_string
    jmp $                   

print_string:
    mov ah, 0x0e
    mov bh, 0
.loop:
    lodsb
    cmp al, 0
    je .done
    int 0x10
    jmp .loop
.done:
    ret

boot_drive: db 0
msg_boot:   db 'Bootloader started. Waiting 5 seconds...', 13, 10, 0
msg_error:  db 'Disk read error!', 13, 10, 0

times 510-($-$$) db 0       
dw 0xaa55
