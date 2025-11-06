; ============================================================================
; io_signed.asm
;
; Модуль ввода-вывода знаковых целых чисел для array_processing.asm.
;
; АРХИТЕКТУРА:
;   1. parse_int16 - внутренняя функция парсинга (int16).
;   2. read_signed_input_vars - интерактивный ввод границ (c и d).
;      Принимает адреса переменных в RDI и RSI.
;   3. print_signed_output_var - вывод результата (int32).
;      Принимает значение в EDI.
;   4. read_int16_stream - потоковое чтение массива из файла.
;      Принимает FD в RDI и адрес назначения в RSI.
; ============================================================================

default rel                             ; Использовать RIP-relative адресацию

section .data
    ; Сообщения для интерактивного ввода
    msg_lower: db "Enter lower bound (c): "
    len_lower: equ $ - msg_lower
    msg_upper: db "Enter upper bound (d): "
    len_upper: equ $ - msg_upper
    msg_res: db "Result = "
    len_res: equ $ - msg_res

    newline db 10                       ; Символ новой строки (LF)

    ; Сообщения об ошибках
    error_format_msg db "ERROR: Invalid number format", 10
    error_format_len equ $ - error_format_msg
    error_overflow_msg db "ERROR: Number overflow (int16 range only)", 10
    error_overflow_len equ $ - error_overflow_msg
    error_buffer_msg db "ERROR: Input too long", 10
    error_buffer_len equ $ - error_buffer_msg

section .bss
    ; Буферы для работы
    parse_temp_buffer resb 64           ; Общий буфер для парсинга

    ; Буферы интерактивного ввода
    io_interactive_buffer resb 128
    io_interactive_pos resq 1
    io_interactive_size resq 1
    
    ; Буферы файлового потока
    io_file_buffer resb 32
    io_file_char_buf resb 1
    io_file_stream_buffer resb 128
    io_file_stream_pos resq 1
    io_file_stream_size resq 1

section .text
    ; Экспорт функций
    global read_signed_input_vars
    global print_signed_output_var
    global read_int16_stream

; ============================================================================
; ИНТЕРАКТИВНЫЙ ВВОД (ГРАНИЦЫ ДИАПАЗОНА)
; ============================================================================

; ----------------------------------------------------------------------------
; read_signed_input_vars
;
; Читает две переменные (границы диапазона).
; @param rdi - адрес для нижней границы (c)
; @param rsi - адрес для верхней границы (d)
; ----------------------------------------------------------------------------
read_signed_input_vars:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13

    mov r12, rdi                ; Сохраняем адрес нижней границы
    mov r13, rsi                ; Сохраняем адрес верхней границы

    ; --- Ввод нижней границы ---
    
    ; 1. Вывод приглашения
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_lower]
    mov rdx, len_lower
    syscall

    ; 2. Чтение и парсинг
    call layer2_read_string_signed
    lea rdi, [parse_temp_buffer]
    call parse_int16
    
    test rdx, rdx
    jnz .handle_error
    mov word [r12], ax

    ; --- Ввод верхней границы ---

    ; 1. Вывод приглашения
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [msg_upper]
    mov rdx, len_upper
    syscall

    ; 2. Чтение и парсинг
    call layer2_read_string_signed
    lea rdi, [parse_temp_buffer]
    call parse_int16

    test rdx, rdx
    jnz .handle_error
    mov word [r13], ax

    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

.handle_error:
    ; syscall: write(stderr, string, length)
    mov rbx, rdx
    mov rax, 1
    mov rdi, 2

    cmp rbx, 1
    je .print_format
    cmp rbx, 2
    je .print_overflow
    jmp .print_buffer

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
    syscall

    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

; ============================================================================
; ВЫВОД РЕЗУЛЬТАТА
; ============================================================================

; ----------------------------------------------------------------------------
; print_signed_output_var
;
; Выводит знаковое 32-битное число.
; @param edi - значение для вывода
; ----------------------------------------------------------------------------
print_signed_output_var:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13

    movsxd rax, edi             ; int32 -> int64
    mov r12, 10
    lea r13, [parse_temp_buffer + 63]
    mov byte [r13], 0

    ; --- Обработка нуля ---
    test rax, rax
    jnz .check_sign
    dec r13
    mov byte [r13], '0'
    jmp .print

    ; --- Обработка знака ---
.check_sign:
    xor rbx, rbx
    test rax, rax
    jge .convert
    neg rax
    mov rbx, 1

    ; --- Конвертация ---
.convert:
    dec r13
    xor rdx, rdx
    div r12
    add dl, '0'
    mov [r13], dl
    test rax, rax
    jnz .convert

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
    mov rsi, r13
    lea rdx, [parse_temp_buffer + 63]
    sub rdx, r13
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
; ФАЙЛОВЫЙ ВВОД (ПОТОКОВЫЙ)
; ============================================================================

; ----------------------------------------------------------------------------
; read_int16_stream
;
; Читает одно число из файла, пропуская пробелы.
; @param rdi - файловый дескриптор (FD)
; @param rsi - адрес назначения (int16_t*)
; @return rax - 1 (успех), 0 (EOF), <0 (ошибка)
; ----------------------------------------------------------------------------
read_int16_stream:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14

    mov r12, rdi                ; FD
    mov r14, rsi                ; Dest ptr

    lea r13, [io_file_buffer]
    xor rbx, rbx

.skip_whitespace:
    call .read_char_internal
    test rax, rax
    jle .handle_read_error

    movzx rax, byte [io_file_char_buf]
    cmp al, ' '
    je .skip_whitespace
    cmp al, 10
    je .skip_whitespace
    cmp al, 9
    je .skip_whitespace
    cmp al, 13
    je .skip_whitespace

    ; Начало числа
    mov byte [r13 + rbx], al
    inc rbx

.read_number:
    cmp rbx, 30
    jge .buffer_overflow

    call .read_char_internal
    test rax, rax
    jle .handle_read_error_in_number

    movzx rax, byte [io_file_char_buf]
    cmp al, ' '
    je .parse
    cmp al, 10
    je .parse
    cmp al, 9
    je .parse
    cmp al, 13
    je .parse

    mov byte [r13 + rbx], al
    inc rbx
    jmp .read_number

.parse:
    mov byte [r13 + rbx], 0
    lea rdi, [io_file_buffer]
    call parse_int16

    test rdx, rdx
    jnz .parse_error

    mov word [r14], ax
    mov rax, 1                  ; Success
    jmp .ret

.handle_read_error:
    test rax, rax
    jz .eof
    mov rax, -1                 ; I/O error
    jmp .ret

.handle_read_error_in_number:
    test rax, rax
    js .io_error
    jmp .parse                  ; EOF после числа — ок

.eof:
    xor rax, rax
    jmp .ret
.io_error:
    mov rax, -1
    jmp .ret
.buffer_overflow:
    mov rax, -4
    jmp .ret
.parse_error:
    mov rax, rdx
    neg rax
    dec rax
.ret:
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; Внутренняя функция чтения символа с буферизацией
.read_char_internal:
    push rdi
    push rsi
    push rdx
    push rcx

    mov rax, [io_file_stream_size]
    test rax, rax
    jnz .has_buffered

    ; syscall: write(stdin, buffer, count)
    xor rax, rax
    mov rdi, r12
    lea rsi, [io_file_stream_buffer]
    mov rdx, 128
    syscall

    test rax, rax
    jle .read_done

    mov [io_file_stream_size], rax
    mov qword [io_file_stream_pos], 0

.has_buffered:
    mov rcx, [io_file_stream_pos]
    mov al, byte [io_file_stream_buffer + rcx]
    mov byte [io_file_char_buf], al

    inc qword [io_file_stream_pos]
    dec qword [io_file_stream_size]
    mov rax, 1

.read_done:
    pop rcx
    pop rdx
    pop rsi
    pop rdi
    ret

; ============================================================================
; ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (Внутренние)
; ============================================================================

; ----------------------------------------------------------------------------
; parse_int16
; Парсит строку из rdi в число (rax). Ошибки в rdx.
; ----------------------------------------------------------------------------
parse_int16:
    push rbp
    mov rbp, rsp
    push rbx
    push r14
    push r15

    mov r15, rdi
    xor rbx, rbx
    xor rax, rax
    xor r14, r14
    xor rcx, rcx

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
; Буферизованное чтение из stdin в parse_temp_buffer.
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

    ; syscall: read(stdin, buffer, count)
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

    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall
.done:
    pop rdi
    pop rcx
    pop rbx
    ret
    