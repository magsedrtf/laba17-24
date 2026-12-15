section .data
    msg_rows db "Terminal Rows (Height): "
    msg_rows_len equ $ - msg_rows

    msg_cols db 10, "Terminal Cols (Width):  "
    msg_cols_len equ $ - msg_cols

    newline db 10

    ; вывод того, что вернул ioctl (для эксперимента Б и вопроса 3)
    msg_ret db 10, "ioctl returned (RAX): "
    msg_ret_len equ $ - msg_ret
    minus db "-"

section .bss
    ; Выделяем 8 байт под структуру winsize (4 слова по 2 байта)
    winsize resw 4
    ; Буфер на 6 байт для преобразования числа в строку ASCII
    num_str resb 6

section .text
    global _start

_start:
    ; --- ШАГ 1: Прямой вызов драйвера устройства через sys_ioctl ---
    mov rax, 16             ; Номер системного вызова sys_ioctl в Linux x86-64
    mov rdi, 1              ; Дескриптор файла: 1 (stdout -> текущий терминал /dev/pts/X)
    mov rsi, 0x5413         ; Управляющий код TIOCGWINSZ (запрос размеров окна)
    mov rdx, winsize        ; Указатель на нашу структуру в сегменте .bss
    syscall                 ; Переход в Ring 0: драйвер TTY заполнит структуру winsize
    mov r12, rax            ; сохраняем результат ioctl (0 = ок, <0 = -errno)
                            ; r12 не портится ни syscall-ом, ни print_number

    ; --- ШАГ 2: Вывод количества строк (ws_row) ---
    mov rax, 1              ; sys_write
    mov rdi, 1              ; stdout
    mov rsi, msg_rows
    mov rdx, msg_rows_len
    syscall

    ; Извлекаем первые 2 байта структуры (смещение +0) в 16-битный регистр AX
    movzx rax, word [winsize]
    call print_number       ; Вызываем подпрограмму перевода числа в ASCII и печати

    ; --- ШАГ 3: Вывод количества столбцов (ws_col) ---
    mov rax, 1              ; sys_write
    mov rdi, 1              ; stdout
    mov rsi, msg_cols
    mov rdx, msg_cols_len
    syscall

    ; Извлекаем вторые 2 байта структуры (смещение +2 байта) в регистр AX
    movzx rax, word [winsize + 2]
    call print_number

    ; --- печатаем код возврата ioctl ---
    mov rax, 1
    mov rdi, 1
    mov rsi, msg_ret
    mov rdx, msg_ret_len
    syscall

    mov rax, r12
    test rax, rax           ; смотрим знаковый бит
    jns .print_ret          ; >= 0, печатаем как есть

    mov rax, 1              ; < 0: сначала выводим минус
    mov rdi, 1
    mov rsi, minus
    mov rdx, 1
    syscall
    mov rax, r12
    neg rax                 ; -25 -> 25, print_number умеет только беззнаковые

.print_ret:
    call print_number

    ; Завершающий перевод строки
    mov rax, 1
    mov rdi, 1
    mov rsi, newline
    mov rdx, 1
    syscall

    ; --- ШАГ 4: Корректное завершение процесса ---
    mov rax, 60             ; sys_exit
    xor rdi, rdi            ; Код возврата 0
    syscall

; -------------------------------------------------------------------------
; Подпрограмма print_number: переводит беззнаковое число из RAX в ASCII
; и выводит его в stdout через sys_write
; -------------------------------------------------------------------------
print_number:
    mov rcx, num_str + 5    ; Указываем на конец буфера (заполняем справа налево)
    mov rbx, 10             ; Делитель (основание десятичной системы)
    xor r8, r8              ; Счетчик количества цифр

.convert_loop:
    xor rdx, rdx            ; Очищаем старшую часть делимого перед делением
    div rbx                 ; Делим RAX на 10: частное в RAX, остаток в RDX
    add dl, '0'             ; Превращаем остаток (0..9) в ASCII-код символа ('0'..'9')
    mov [rcx], dl           ; Записываем символ в буфер
    dec rcx                 ; Сдвигаем указатель влево
    inc r8                  ; Увеличиваем счетчик цифр
    test rax, rax           ; Проверяем, стало ли частное равно 0
    jnz .convert_loop       ; Если не 0, продолжаем деление

    ; Выводим сформированную строку на экран
    inc rcx                 ; Корректируем указатель на первую записанную цифру
    mov rax, 1              ; sys_write
    mov rdi, 1              ; stdout
    mov rsi, rcx            ; Адрес начала числа в буфере
    mov rdx, r8             ; Длина числа в байтах
    syscall
    ret
