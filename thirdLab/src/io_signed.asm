; ============================================================================
; io_signed.asm
;
; Модуль ввода-вывода знаковых целых чисел.
; Работает напрямую с глобальными переменными a, b и output, 
; определенными в signed_a.asm.
;
; АРХИТЕКТУРА:
;   1. parse_int16 - внутренняя функция парсинга.
;   2. read_signed_input - читает stdin -> парсит -> пишет в [a] и [b].
;   3. print_signed_output - читает [output] -> форматирует -> пишет в stdout.
; ============================================================================

default rel                             ; Использовать RIP-relative адресацию

; Внешние переменные, определенные в signed_a.asm
extern a                                ; int16_t
extern b                                ; int16_t
extern output                           ; int32_t

section .data
    ; Сообщения для интерактивного ввода
    msg_a: db "Enter a value for variable 'a': "
    len_a: equ $ - msg_a
    msg_b: db "Enter a value for variable 'b': "
    len_b: equ $ - msg_b
    msg_res: db "Result = "
    len_res: equ $ - msg_res

    newline db 10                       ; Символ новой строки (LF)

    ; Сообщения об ошибках парсинга
    error_format_msg db "ERROR: Invalid number format", 10
    error_format_len equ $ - error_format_msg
    error_overflow_msg db "ERROR: Number overflow (must be -32768 to 32767)", 10
    error_overflow_len equ $ - error_overflow_msg
    error_buffer_msg db "ERROR: Input too long (max 30 characters)", 10
    error_buffer_len equ $ - error_buffer_msg

section .bss
    ; Буферы для работы
    parse_temp_buffer resb 64           ; Общий буфер для парсинга строк
    io_interactive_buffer resb 128      ; Буфер чтения из stdin
    io_interactive_pos resq 1           ; Текущая позиция чтения
    io_interactive_size resq 1          ; Количество байт в буфере

section .text
    ; Экспортируем только то, что вызывает signed_a.asm
    global read_signed_input
    global print_signed_output

; ============================================================================
; ФУНКЦИЯ ЧТЕНИЯ
; ============================================================================

; ----------------------------------------------------------------------------
; read_signed_input
;
; Читает значения для глобальных переменных 'a' и 'b'.
; Прямо обращается к внешним символам.
; ----------------------------------------------------------------------------
read_signed_input:
    push rbp
    mov rbp, rsp
    push rbx                    ; Сохраняем rbx (используется внутри для флагов)

    ; --- Чтение переменной 'a' ---
    
    ; 1. Вывод приглашения "Enter a..."
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_a]
    mov rdx, len_a
    syscall

    ; 2. Чтение строки и парсинг
    call layer2_read_string_signed ; Читает в parse_temp_buffer
    lea rdi, [parse_temp_buffer]
    call parse_int16               ; Парсит строку

    ; 3. Проверка ошибок
    test rdx, rdx
    jnz .handle_error              ; rdx != 0 -> ошибка

    ; 4. Сохранение результата в глобальную переменную 'a'
    mov word [a], ax

    ; --- Чтение переменной 'b' ---

    ; 1. Вывод приглашения "Enter b..."
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_b]
    mov rdx, len_b
    syscall

    ; 2. Чтение строки и парсинг
    call layer2_read_string_signed
    lea rdi, [parse_temp_buffer]
    call parse_int16

    ; 3. Проверка ошибок
    test rdx, rdx
    jnz .handle_error

    ; 4. Сохранение результата в глобальную переменную 'b'
    mov word [b], ax

    pop rbx
    pop rbp
    ret

; --- Обработка ошибок (общая для обоих полей) ---
.handle_error:
    ; Код ошибки находится в rdx (возвращен parse_int16)
    cmp rdx, 1
    je .print_format
    cmp rdx, 2
    je .print_overflow
    cmp rdx, 3
    je .print_buffer
    jmp .exit_error             ; Fallback

.print_format:
    lea rsi, [error_format_msg]
    mov rdx, error_format_len
    jmp .do_print_err

.print_overflow:
    lea rsi, [error_overflow_msg]
    mov rdx, error_overflow_len
    jmp .do_print_err

.print_buffer:
    lea rsi, [error_buffer_msg]
    mov rdx, error_buffer_len

.do_print_err:
    ; syscall: write(stderr, string, length)
    ; string и length уже в rsi и rdx
    mov rax, 1
    mov rdi, 2
    syscall
    
.exit_error:
    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

; ============================================================================
; ФУНКЦИЯ ВЫВОДА
; ============================================================================

; ----------------------------------------------------------------------------
; print_signed_output
;
; Берет значение из глобальной переменной 'output' (int32) и выводит его.
; ----------------------------------------------------------------------------
print_signed_output:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13

    ; Загружаем значение напрямую из глобальной переменной
    movsxd rax, dword [output]  ; Знаковое расширение до 64 бит

    mov r12, 10                         ; Делитель
    lea r13, [parse_temp_buffer + 63]   ; Указатель на конец буфера
    mov byte [r13], 0                   ; Null-терминатор

    ; --- Обработка нуля ---
    test rax, rax
    jnz .check_sign
    dec r13
    mov byte [r13], '0'
    jmp .print

    ; --- Обработка знака ---
.check_sign:
    xor rbx, rbx                ; rbx = флаг минуса
    test rax, rax
    jge .convert
    neg rax                     ; abs(rax)
    mov rbx, 1                  ; Ставим флаг минуса

    ; --- Конвертация в строку ---
.convert:
    dec r13
    xor rdx, rdx
    div r12                     ; rax / 10
    add dl, '0'
    mov [r13], dl
    test rax, rax
    jnz .convert

    ; --- Добавление минуса ---
    test rbx, rbx
    jz .print
    dec r13
    mov byte [r13], '-'

    ; --- Вывод ---
.print:
    ; Вывод "Result = "
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_res]
    mov rdx, len_res
    syscall

    ; Вывод числа
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    mov rsi, r13                        ; Начало строки
    lea rdx, [parse_temp_buffer + 63]   ; Конец буфера
    sub rdx, r13                        ; Длина
    syscall

    ; Вывод "\n"
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [newline]
    mov rdx, 1
    syscall

    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; ============================================================================
; ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (Внутренние)
; ============================================================================

; ----------------------------------------------------------------------------
; parse_int16
; Парсит строку из rdi в число (rax). Ошибки возвращает в rdx.
; ----------------------------------------------------------------------------
parse_int16:
    push rbp
    mov rbp, rsp
    push rbx
    push r14
    push r15

    mov r15, rdi                ; Указатель на строку
    xor rbx, rbx                ; Флаг знака
    xor rax, rax                ; Результат
    xor r14, r14                ; Счетчик цифр
    xor rcx, rcx                ; Счетчик символов

.skip_spaces:
    movzx rdx, byte [r15]
    cmp dl, ' '
    jne .check_sign
    inc r15
    inc rcx
    cmp rcx, 30
    jg .error_buffer
    jmp .skip_spaces

.check_sign:
    cmp byte [r15], '-'
    jne .check_plus
    mov rbx, 1
    inc r15
    inc rcx
    jmp .parse_digits

.check_plus:
    cmp byte [r15], '+'
    jne .parse_digits
    inc r15
    inc rcx

.parse_digits:
    movzx rdx, byte [r15]
    test dl, dl
    jz .finalize
    cmp dl, 10
    je .finalize
    cmp dl, 13
    je .finalize
    cmp dl, ' '
    je .finalize

    inc rcx
    cmp rcx, 30
    jg .error_buffer

    cmp dl, '0'
    jb .error_format
    cmp dl, '9'
    ja .error_format

    inc r14

    cmp rax, 3276
    jg .check_last_digit

    imul rax, rax, 10
    sub dl, '0'
    movzx rdx, dl
    add rax, rdx

    test rbx, rbx
    jnz .check_negative_range
    cmp rax, 32767
    jg .error_overflow
    jmp .next_char

.check_negative_range:
    cmp rax, 32768
    jg .error_overflow

.next_char:
    inc r15
    jmp .parse_digits

.check_last_digit:
    cmp rax, 3276
    jne .error_overflow
    movzx rdx, byte [r15]
    sub dl, '0'
    test rbx, rbx
    jnz .check_negative_limit
    cmp dl, 7
    jg .error_overflow
    jmp .do_last_digit
.check_negative_limit:
    cmp dl, 8
    jg .error_overflow
.do_last_digit:
    imul rax, rax, 10
    movzx rdx, dl
    add rax, rdx
    inc r15
    jmp .parse_digits

.finalize:
    test r14, r14
    jz .error_format
    test rbx, rbx
    jz .success
    neg rax
.success:
    movsx rax, ax
    xor rdx, rdx
    jmp .return

.error_format:
    xor rax, rax
    mov rdx, 1
    jmp .return
.error_overflow:
    xor rax, rax
    mov rdx, 2
    jmp .return
.error_buffer:
    xor rax, rax
    mov rdx, 3

.return:
    pop r15
    pop r14
    pop rbx
    pop rbp
    ret

; ----------------------------------------------------------------------------
; layer2_read_string_signed
; Буферизованное чтение из stdin.
; ----------------------------------------------------------------------------
layer2_read_string_signed:
    push rbx
    push rcx
    push rdi

    lea rdi, [parse_temp_buffer]
    mov rcx, 64
    xor al, al
    rep stosb

    xor rbx, rbx

.read_char:
    mov rax, [io_interactive_size]
    test rax, rax
    jnz .has_data

    xor rax, rax
    xor rdi, rdi
    lea rsi, [io_interactive_buffer]
    mov rdx, 128
    syscall

    test rax, rax
    jle .eof

    mov [io_interactive_size], rax
    mov qword [io_interactive_pos], 0

.has_data:
    mov rcx, [io_interactive_pos]
    mov al, byte [io_interactive_buffer + rcx]

    inc qword [io_interactive_pos]
    dec qword [io_interactive_size]

    cmp rbx, 63
    jge .skip_write

    lea rdx, [parse_temp_buffer]
    mov byte [rdx + rbx], al
    inc rbx

.skip_write:
    cmp al, 10
    je .done
    jmp .read_char

.eof:
    test rbx, rbx
    jnz .done
    ; Error EOF without data
    mov rax, 1
    mov rdi, 2
    lea rsi, [error_format_msg]
    mov rdx, error_format_len
    syscall
    mov rax, 60
    mov rdi, 1
    syscall

.done:
    pop rdi
    pop rcx
    pop rbx
    ret