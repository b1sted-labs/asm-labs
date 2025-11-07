; =================================================================================
; io_float.asm
;
; Модуль ввода-вывода для чисел с плавающей точкой (float) и целых (int32).
;
; АРХИТЕКТУРА:
;   1. parse_float - внутренняя функция парсинга (IEEE 754 float).
;   2. parse_int32 - внутренняя функция парсинга (int32_t).
;   3. read_float - чтение float из stdin.
;   4. read_int - чтение int32 из stdin.
;   5. print_float_from_eax - вывод float в формате "[-]целая.дробная (hex: ...)".
;   6. print_string - вывод null-терминированной строки.
; =================================================================================

default rel

section .data
    io_const_ten dd 10.0
    io_const_one dd 1.0
    io_newline db 10, 0
    io_msg_hex db ' (hex: 0x', 0
    io_msg_hex_end db ')', 0

    error_format_msg db "ERROR: Invalid number format", 10
    error_format_len equ $ - error_format_msg
    error_overflow_msg db "ERROR: Number overflow", 10
    error_overflow_len equ $ - error_overflow_msg

section .bss
    parse_temp_buffer resb 64
    io_interactive_buffer resb 128
    io_interactive_pos resq 1
    io_interactive_size resq 1

section .text
    global read_float
    global read_int
    global print_string
    global print_float_from_eax

FPU_TRUNC_MODE equ 0x0C00
FRAC_DIGITS equ 6

; ============================================================================
; ПАРСИНГ (Внутренние функции)
; ============================================================================

; ----------------------------------------------------------------------------
; parse_float
;
; Парсит строку в IEEE 754 float.
;
; @param rdi - указатель на строку
; @return eax - битовое представление float
;         rdx - код ошибки (0=успех, 1=формат, 2=переполнение)
; ----------------------------------------------------------------------------
parse_float:
    push rbp
    mov rbp, rsp
    sub rsp, 32
    push r8
    push r9
    push r10
    push r11
    push r12
    push r13
    push r14

    mov rcx, 0              ; Индекс в строке
    xor r8, r8              ; Флаг знака
    xor r9, r9              ; Флаг точки
    xor r10, r10            ; Целая часть
    xor r11, r11            ; Счётчик цифр дробной части
    xor r12, r12            ; Дробная часть
    xor r14, r14            ; Счётчик цифр

    ; --- Пропуск пробелов ---
.skip_spaces:
    movzx rax, byte [rdi + rcx]
    cmp al, ' '
    jne .check_sign
    inc rcx
    jmp .skip_spaces

    ; --- Обработка знака ---
.check_sign:
    cmp byte [rdi + rcx], '-'
    jne .parse
    mov r8, 1
    inc rcx

    ; --- Парсинг цифр ---
.parse:
    movzx rax, byte [rdi + rcx]
    call io_is_end_char
    je .check_valid
    
    cmp al, '.'
    je .dot
    
    cmp al, '0'
    jl .error_format
    cmp al, '9'
    jg .error_format
    
    inc r14
    sub al, '0'
    movzx rax, al
    
    cmp r9, 0
    je .integer

.fractional:
    imul r12, 10
    jo .error_overflow
    add r12, rax
    jo .error_overflow
    inc r11
    jmp .next

.integer:
    imul r10, 10
    jo .error_overflow
    add r10, rax
    jo .error_overflow

.next:
    inc rcx
    jmp .parse

.dot:
    cmp r9, 1
    je .error_format
    mov r9, 1
    inc rcx
    jmp .parse

.check_valid:
    test r14, r14
    jz .error_format

    ; --- Пропуск завершающих пробелов ---
.check_trailing:
    movzx rax, byte [rdi + rcx]
    cmp al, 0
    je .convert
    cmp al, 10
    je .convert
    cmp al, 13
    je .convert
    cmp al, ' '
    jne .error_format
    inc rcx
    jmp .check_trailing

    ; --- Конвертация через FPU ---
.convert:
    mov [rbp-8], r10
    fild qword [rbp-8]
    
    cmp r11, 0
    je .sign
    
    mov [rbp-16], r12
    fild qword [rbp-16]
    
    mov [rbp-24], r11
    fild qword [rbp-24]
    fld dword [io_const_ten]
    fxch st1
    
    mov r13, r11
    fld dword [io_const_one]
.pow:
    cmp r13, 0
    je .pow_done
    fmul st0, st2
    dec r13
    jmp .pow

.pow_done:
    fxch st3
    fdiv st0, st3
    fxch st3
    fstp st0
    fstp st0
    fstp st0
    faddp st1, st0

    ; --- Применение знака ---
.sign:
    cmp r8, 1
    jne .done
    fchs

.done:
    fstp dword [rbp-28]
    mov eax, [rbp-28]
    xor rdx, rdx
    jmp .return

.error_overflow:
    xor eax, eax
    mov rdx, 2
    jmp .return

.error_format:
    xor eax, eax
    mov rdx, 1

.return:
    pop r14
    pop r13
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    mov rsp, rbp
    pop rbp
    ret

; ----------------------------------------------------------------------------
; parse_int32
;
; Парсит строку в int32_t.
;
; @param rdi - указатель на строку
; @return eax - значение int32
;         rdx - код ошибки (0=успех, 1=формат, 2=переполнение)
; ----------------------------------------------------------------------------
parse_int32:
    push rbp
    mov rbp, rsp
    push r8
    push r12
    push r13
    push r14
    
    xor rcx, rcx
    xor rax, rax
    xor r8, r8
    xor r14, r14

    ; --- Пропуск пробелов ---
.skip_spaces:
    movzx rbx, byte [rdi + rcx]
    cmp bl, ' '
    jne .check_sign
    inc rcx
    jmp .skip_spaces

    ; --- Обработка знака ---
.check_sign:
    cmp byte [rdi + rcx], '-'
    jne .parse
    mov r8, 1
    inc rcx

    ; --- Парсинг цифр ---
.parse:
    movzx rbx, byte [rdi + rcx]
    cmp bl, 10
    je .check_valid
    cmp bl, 0
    je .check_valid
    cmp bl, 32
    je .check_valid
    cmp bl, 13
    je .check_valid
    
    cmp bl, '0'
    jl .error_format
    cmp bl, '9'
    jg .error_format
    
    inc r14
    sub bl, '0'
    movzx rbx, bl
    
    mov r12, rax
    imul rax, 10
    jo .error_overflow
    add rax, rbx
    jo .error_overflow
    
    inc rcx
    jmp .parse

.check_valid:
    test r14, r14
    jz .error_format

    ; --- Пропуск завершающих пробелов ---
.check_trailing:
    movzx rbx, byte [rdi + rcx]
    cmp bl, 0
    je .done
    cmp bl, 10
    je .done
    cmp bl, 13
    je .done
    cmp bl, ' '
    jne .error_format
    inc rcx
    jmp .check_trailing

    ; --- Применение знака ---
.done:
    test rax, rax
    js .overflow_check_neg
    cmp r8, 1
    jne .ret_ok
    neg rax
    jmp .ret_ok

.overflow_check_neg:
    cmp r8, 1
    je .ret_ok
    jmp .error_overflow

.ret_ok:
    xor rdx, rdx
    jmp .return

.error_overflow:
    xor eax, eax
    mov rdx, 2
    jmp .return

.error_format:
    xor eax, eax
    mov rdx, 1

.return:
    pop r14
    pop r13
    pop r12
    pop r8
    pop rbp
    ret

; ============================================================================
; ИНТЕРАКТИВНЫЙ ВВОД
; ============================================================================

; ----------------------------------------------------------------------------
; read_float
;
; Читает float из stdin.
;
; @return eax - битовое представление float
; ----------------------------------------------------------------------------
read_float:
    push rbp
    mov rbp, rsp
    sub rsp, 16
    push rbx

    lea rdi, [rbp-4]
    mov [rbp-8], rdi
    
    call layer2_read_string_float
    
    lea rdi, [parse_temp_buffer]
    call parse_float
    
    test rdx, rdx
    jnz .handle_error
    
    mov rbx, [rbp-8]
    mov [rbx], eax

    pop rbx
    mov rsp, rbp
    pop rbp
    ret

.handle_error:
    cmp rdx, 1
    je .print_format
    lea rsi, [error_overflow_msg]
    mov rdx, error_overflow_len
    jmp .do_print
.print_format:
    lea rsi, [error_format_msg]
    mov rdx, error_format_len
.do_print:
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    syscall

    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

; ----------------------------------------------------------------------------
; read_int
;
; Читает int32 из stdin.
;
; @return eax - значение int32
; ----------------------------------------------------------------------------
read_int:
    push rbp
    mov rbp, rsp
    sub rsp, 16
    push rbx

    lea rdi, [rbp-4]
    mov [rbp-8], rdi
    
    call layer2_read_string_float
    
    lea rdi, [parse_temp_buffer]
    call parse_int32
    
    test rdx, rdx
    jnz .handle_error
    
    mov rbx, [rbp-8]
    mov [rbx], eax

    pop rbx
    mov rsp, rbp
    pop rbp
    ret

.handle_error:
    cmp rdx, 1
    je .print_format
    lea rsi, [error_overflow_msg]
    mov rdx, error_overflow_len
    jmp .do_print
.print_format:
    lea rsi, [error_format_msg]
    mov rdx, error_format_len
.do_print:
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    syscall

    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

; ============================================================================
; ВЫВОД
; ============================================================================

; ----------------------------------------------------------------------------
; print_float_from_eax
;
; Выводит float в формате "[-]целая.дробная (hex: 0xXXXXXXXX)\n".
;
; @param eax - битовое представление float
; ----------------------------------------------------------------------------
print_float_from_eax:
    push rbp
    mov rbp, rsp
    sub rsp, 64
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov r12d, eax
    mov [rbp-4], eax
    fld dword [rbp-4]
    
    ; --- Проверка знака ---
    ftst
    fstsw ax
    sahf
    jae .positive
    
    mov byte [parse_temp_buffer], '-'
    call io_print_char
    fabs

    ; --- Разделение на целую и дробную части ---
.positive:
    fld st0
    
    push rax
    sub rsp, 8
    fnstcw [rsp]
    mov ax, [rsp]
    or ax, FPU_TRUNC_MODE
    mov [rsp+4], ax
    fldcw [rsp+4]
    frndint
    fldcw [rsp]
    add rsp, 8
    pop rax
    
    fist dword [rbp-8]
    mov r13d, [rbp-8]
    
    fsubr st0, st1
    fstp dword [rbp-12]
    fstp st0
    
    ; --- Вывод компонентов ---
    call pf_int_part
    call pf_dec_point
    call pf_frac_part
    call print_hex_32_internal
    
    lea rdi, [io_newline]
    call print_string
    
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbx
    mov rsp, rbp
    pop rbp
    ret

; ============================================================================
; ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ (Внутренние)
; ============================================================================

; ----------------------------------------------------------------------------
; layer2_read_string_float
;
; Буферизованное чтение из stdin в parse_temp_buffer.
; ----------------------------------------------------------------------------
layer2_read_string_float:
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
    
    lea rdx, [parse_temp_buffer]
    mov byte [rdx + rbx], al
    inc rbx
    
    cmp al, 10
    je .done
    
    cmp rbx, 63
    jge .done
    
    jmp .read_char

.eof:
    test rbx, rbx
    jnz .done
    
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    lea rsi, [error_format_msg]
    mov rdx, error_format_len
    syscall
    
    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

.done:
    pop rdi
    pop rcx
    pop rbx
    ret

; ----------------------------------------------------------------------------
; pf_int_part
;
; Выводит целую часть float.
; ----------------------------------------------------------------------------
pf_int_part:
    mov eax, r13d
    test eax, eax
    jnz .convert
    mov byte [parse_temp_buffer], '0'
    call io_print_char
    ret

.convert:
    lea r14, [rbp-32]
    xor r15, r15

.loop:
    xor edx, edx
    mov ebx, 10
    div ebx
    add dl, '0'
    mov [r14 + r15], dl
    inc r15
    test eax, eax
    jnz .loop

.print:
    dec r15
    movzx eax, byte [r14 + r15]
    mov [parse_temp_buffer], al
    call io_print_char
    test r15, r15
    jnz .print
    ret

; ----------------------------------------------------------------------------
; pf_dec_point
;
; Выводит десятичную точку.
; ----------------------------------------------------------------------------
pf_dec_point:
    mov byte [parse_temp_buffer], '.'
    call io_print_char
    ret

; ----------------------------------------------------------------------------
; pf_frac_part
;
; Выводит дробную часть (6 знаков).
; ----------------------------------------------------------------------------
pf_frac_part:
    fld dword [rbp-12]
    mov r15, FRAC_DIGITS

.loop:
    fmul dword [io_const_ten]
    fld st0
    
    push rax
    sub rsp, 8
    fnstcw [rsp]
    mov ax, [rsp]
    or ax, FPU_TRUNC_MODE
    mov [rsp+4], ax
    fldcw [rsp+4]
    frndint
    fldcw [rsp]
    add rsp, 8
    pop rax
    
    fist dword [rbp-20]
    mov eax, [rbp-20]
    
    cmp eax, 0
    jl .zero
    cmp eax, 9
    jg .zero
    add al, '0'
    jmp .out

.zero:
    mov al, '0'

.out:
    mov [parse_temp_buffer], al
    call io_print_char
    
    fsubp st1, st0
    dec r15
    jnz .loop
    
    fstp st0
    ret

; ----------------------------------------------------------------------------
; print_hex_32_internal
;
; Выводит hex-представление float.
; ----------------------------------------------------------------------------
print_hex_32_internal:
    lea rdi, [io_msg_hex]
    call print_string
    mov eax, r12d
    call print_hex_32
    lea rdi, [io_msg_hex_end]
    call print_string
    ret

; ----------------------------------------------------------------------------
; print_hex_32
; Выводит 32-битное значение в hex (8 символов).
; ----------------------------------------------------------------------------
print_hex_32:
    push rbp
    mov rbp, rsp
    push rbx
    push rcx

    mov rbx, rax
    mov rcx, 8

.loop:
    rol ebx, 4
    mov eax, ebx
    and eax, 0xF
    cmp al, 9
    jle .digit
    add al, 'A' - 10
    jmp .out

.digit:
    add al, '0'

.out:
    mov [parse_temp_buffer], al
    push rcx
    call io_print_char
    pop rcx
    dec rcx
    jnz .loop

    pop rcx
    pop rbx
    pop rbp
    ret

; ----------------------------------------------------------------------------
; print_string
;
; Выводит null-терминированную строку.
;
; @param rdi - указатель на строку
; ----------------------------------------------------------------------------
print_string:
    push rbp
    mov rbp, rsp
    push rdi
    
    xor rdx, rdx

.len:
    cmp byte [rdi + rdx], 0
    je .do_print
    inc rdx
    jmp .len

.do_print:
    pop rsi

    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    syscall
    
    pop rbp
    ret

; ----------------------------------------------------------------------------
; io_print_char
;
; Выводит один символ из parse_temp_buffer.
; ----------------------------------------------------------------------------
io_print_char:
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    lea rsi, [parse_temp_buffer]
    mov rdx, 1
    syscall
    ret

; ----------------------------------------------------------------------------
; io_is_end_char
;
; Проверяет символ окончания числа.
;
; @param al - символ
; @return ZF=1 если символ окончания
; ----------------------------------------------------------------------------
io_is_end_char:
    cmp al, 10
    je .yes
    cmp al, 0
    je .yes
    cmp al, 32
    je .yes
    cmp al, 13
    je .yes
    ret

.yes:
    cmp al, al
    ret
    