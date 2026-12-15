section .data
    ; 1. Команда очистки экрана: ESC [ 2 J
    clear_cmd     db 0x1B, "[2J"
    clear_len     equ $ - clear_cmd

    ; 2. Команда установки цвета: ESC [ 32 ; 44 m (Зеленый текст на синем фоне)
    color_green_blue db 0x1B, "[32;44m"
    color_len1       equ $ - color_green_blue

    ; 3. Команда установки цвета: ESC [ 31 ; 40 m (Красный текст на черном фоне)
    color_red_black  db 0x1B, "[31;40m"
    color_len2       equ $ - color_red_black

    ; 4. Команда сброса цвета: ESC [ 0 m
    reset_color   db 0x1B, "[0m"
    reset_len     equ $ - reset_color

    ; 5. Команды позиционирования курсора: ESC [ Строка ; Столбец H
    cursor_pos1   db 0x1B, "[5;20H"   ; 5 строка, 20 столбец
    cursor_len1   equ $ - cursor_pos1

    cursor_pos2   db 0x1B, "[10;10H"  ; 10 строка, 10 столбец
    cursor_len2   equ $ - cursor_pos2

    ; Текстовые данные для буфера вывода
    msg1 db "=== SYSTEM PROGRAMMING TERMINAL BUFFER ==="
    msg1_len equ $ - msg1

    msg2 db "CRITICAL MONITOR: ACTIVE"
    msg2_len equ $ - msg2

    ; позиция курсора при выходе: 15 строка, 1 столбец
    exit_pos db 0x1B, "[15;1H"
    exit_pos_len equ $ - exit_pos

section .text
    global _start

_start:
    ; --- ШАГ 1: Очистка экрана ---
    mov rax, 1          ; sys_write
    mov rdi, 1          ; stdout
    mov rsi, clear_cmd  ; адрес команды очистки
    mov rdx, clear_len  ; длина
    syscall

    ; --- ШАГ 2: Вывод первой строки (Вверху, синий фон, зеленый текст) ---
    ; Устанавливаем координаты (5;20)
    mov rax, 1
    mov rdi, 1
    mov rsi, cursor_pos1
    mov rdx, cursor_len1
    syscall

    ; Включаем зеленый текст на синем фоне
    mov rax, 1
    mov rdi, 1
    mov rsi, color_green_blue
    mov rdx, color_len1
    syscall

    ; Физически пишем текст в буфер терминала
    mov rax, 1
    mov rdi, 1
    mov rsi, msg1
    mov rdx, msg1_len
    syscall

    ; --- ШАГ 3: Вывод второй строки (Ниже, черный фон, красный текст) ---
    ; Перемещаем курсор в (10;10)
    mov rax, 1
    mov rdi, 1
    mov rsi, cursor_pos2
    mov rdx, cursor_len2
    syscall

    ; Включаем красный текст на черном фоне
    mov rax, 1
    mov rdi, 1
    mov rsi, color_red_black
    mov rdx, color_len2
    syscall

    ; Пишем текст
    mov rax, 1
    mov rdi, 1
    mov rsi, msg2
    mov rdx, msg2_len
    syscall

    ; --- ШАГ 4: Сброс атрибутов терминала в исходное состояние ---
    ; Обязательный шаг, иначе весь терминал пользователя останется сломанным
    mov rax, 1
    mov rdi, 1
    mov rsi, reset_color
    mov rdx, reset_len
    syscall

    ; Перемещаем курсор в самый низ (например, 15 строка), чтобы командная строка вернулась красиво
    ; Для экономии места используем inline-команду на месте (15 строка, 1 столбец)
    ; exit_pos перенесён в .data, в шаблоне nasm не собирал метку .next
    mov rax, 1
    mov rdi, 1
    mov rsi, exit_pos
    mov rdx, exit_pos_len
    syscall

    ; --- ШАГ 5: Системный вызов завершения процесса sys_exit ---
    mov rax, 60         ; sys_exit
    xor rdi, rdi        ; код 0
    syscall
