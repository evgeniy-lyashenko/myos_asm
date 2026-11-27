; clock.asm - Модуль часов реального времени (MSK / UTC+3)

TZ_OFFSET equ 3

clock_update:
    pusha
    mov ah, 0x02
    int 0x1A
    jc .done

    cmp dh, [last_second]
    je .done
    mov [last_second], dh

    ; Сохраняем минуты (CL) и секунды (DH) в память до математических операций
    mov [tmp_min], cl
    mov [tmp_sec], dh

    ; Переводим часы (CH) из BCD в двоичное число, добавляем +3 и возвращаем в BCD
    mov al, ch
    call bcd_to_bin
    add al, TZ_OFFSET
    cmp al, 24
    jb .no_wrap
    sub al, 24
.no_wrap:
    call bin_to_bcd

    ; Форматируем часы в clock_str[0..1]
    call bcd_to_ascii
    mov [clock_str], ah
    mov [clock_str + 1], al

    ; Форматируем минуты в clock_str[3..4]
    mov al, [tmp_min]
    call bcd_to_ascii
    mov [clock_str + 3], ah
    mov [clock_str + 4], al

    ; Форматируем секунды в clock_str[6..7]
    mov al, [tmp_sec]
    call bcd_to_ascii
    mov [clock_str + 6], ah
    mov [clock_str + 7], al

    ; Выводим 'ЧЧ:ММ:СС MSK' в правый верхний угол (строка 0, колонка 67)
    mov dh, 0
    mov dl, 67
    mov bl, 0x70
    mov si, clock_str
    call video_print_attr_string

.done:
    popa
    ret

; Вход: AL = BCD-байт -> Выход: AL = двоичное число (0..99)
bcd_to_bin:
    push bx
    push cx
    mov cl, al
    and cl, 0x0F        ; Младшая цифра (единицы)
    shr al, 4           ; Старшая цифра (десятки)
    mov bl, 10
    mul bl              ; AX = AL * 10
    add al, cl          ; AL = десятки * 10 + единицы
    pop cx
    pop bx
    ret

; Вход: AL = двоичное число (0..99) -> Выход: AL = BCD-байт
bin_to_bcd:
    push bx
    xor ah, ah          ; Обязательно обнуляем AH перед делением!
    mov bl, 10
    div bl              ; AL = частное (десятки), AH = остаток (единицы)
    shl al, 4           ; Сдвигаем десятки в старший полубайт
    or al, ah           ; Объединяем с единицами в младшем полубайте
    pop bx
    ret

; Вход: AL = BCD-байт -> Выход: AH = ASCII старшей цифры, AL = ASCII младшей цифры
bcd_to_ascii:
    mov ah, al
    shr ah, 4
    add ah, '0'
    and al, 0x0F
    add al, '0'
    ret
