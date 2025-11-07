; =============================================================================
; compute_float.asm
;
; Вычисление выражения: (b * 7 + 64 / a) / (31 - c * b / 2)
;
; Программа запрашивает у пользователя два числа с плавающей точкой (a, b)
; и одно целое число (c). Затем выполняет вычисления с проверкой граничных
; условий (деление на ноль).
;
; Входные данные:
;   a, b (float)
;   c (int)
;
; Обработка ошибок:
;   - Если a = 0: вывод ошибки (деление на ноль в числителе)
;   - Если знаменатель (|d| < epsilon): вывод ошибки (деление на ноль)
;
; Зависимости:
;   io_float.asm (должен быть слинкован вместе с этим файлом)
; =============================================================================

default rel                     ; Использовать RIP-relative адресацию

; === Импорт внешних функций ===
extern read_float               ; Чтение float, результат в xmm0/eax
extern read_int                 ; Чтение int, результат в eax
extern print_string             ; Вывод null-terminated строки (rdi)
extern print_float_from_eax     ; Вывод float, переданного в eax

section .bss
    var_a resd 1
    var_b resd 1
    var_c resd 1
    
    result_numerator resd 1
    result_denominator resd 1
    result_final resd 1

section .data
    ; --- Строковые константы ---
    prompt_a db 'Введите a (float): ', 0
    prompt_b db 'Введите b (float): ', 0
    prompt_c db 'Введите c (int): ', 0
    
    result_header db 10, 'Результаты вычисления:', 10, 0
    msg_numerator db 'Числитель (n) = ', 0
    msg_denominator db 'Знаменатель (d) = ', 0
    msg_result db 'Результат (res) = ', 0
    
    ; --- Сообщения об ошибках ---
    error_div_a db 10, 'ОШИБКА: Деление на ноль (a=0)!', 10, 0
    error_div_d db 10, 'ОШИБКА: Знаменатель равен нулю!', 10, 0
    
    ; --- Числовые константы (float) ---
    const_two dd 2.0
    const_seven dd 7.0
    const_thirtyone dd 31.0
    const_sixtyfour dd 64.0
    const_epsilon dd 1.0e-6     ; Погрешность для сравнения с нулем

section .text
    global _start

_start:
    ; --- 1. Ввод данных ---
    ; Ввод a
    ; call: print_string(prompt_addr)
    lea rdi, [prompt_a]
    call print_string

    ; call: read_float() -> eax (float_bits)
    call read_float
    mov [var_a], eax            ; Сохраняем битовое представление float

    ; Ввод b
    ; call: print_string(prompt_addr)
    lea rdi, [prompt_b]
    call print_string

    ; call: read_float() -> eax (float_bits)
    call read_float
    mov [var_b], eax

    ; Ввод c
    ; call: print_string(prompt_addr)
    lea rdi, [prompt_c]
    call print_string

    ; call: read_int() -> eax (int_value)
    call read_int
    mov [var_c], eax

    ; --- 2. Проверка: a != 0 ---
    ; Загружаем 'a' в FPU стек и сравниваем с 0.0
    fld dword [var_a]           ; ST0 = a
    ftst                        ; Сравнить ST0 с 0.0
    fstsw ax                    ; Сохранить слово состояния FPU в ax
    sahf                        ; Загрузить флаги AH в регистр флагов CPU
    fstp st0                    ; Очистить стек (удалить 'a')
    je .error_a_zero            ; Если a == 0, прыжок на ошибку

    ; --- 3. Вычисление числителя ---
    ; call: calculate_numerator() -> eax
    call calculate_numerator
    mov [result_numerator], eax

    ; --- 4. Вычисление знаменателя ---
    ; call: calculate_denominator() -> eax
    call calculate_denominator
    mov [result_denominator], eax

    ; --- 5. Проверка знаменателя: |d| > epsilon ---
    ; Логика: если epsilon >= |d|, считаем, что знаменатель равен 0
    fld dword [result_denominator] ; ST0 = d
    fabs                           ; ST0 = |d|
    fld dword [const_epsilon]      ; ST0 = eps, ST1 = |d|
    fcomip st0, st1                ; Сравнить eps и |d|, удалить eps из стека
    fstp st0                       ; Очистить стек (удалить |d|)
    jae .error_denom_zero

    ; --- 6. Финальное деление: res = n / d ---
    fld dword [result_numerator]   ; ST0 = n
    fld dword [result_denominator] ; ST0 = d, ST1 = n
    fdivp st1, st0                 ; ST1 = n / d, pop ST0 -> ST0 = result
    fstp dword [result_final]      ; Сохранить результат, очистить стек

    ; --- 7. Вывод результатов ---
    ; Вывод заголовка секции результатов
    ; call: print_string(header_addr)
    lea rdi, [result_header]
    call print_string

    ; Вывод числителя
    ; call: print_string(msg_addr)
    lea rdi, [msg_numerator]
    call print_string

    ; call: print_float_from_eax(float_bits)
    mov eax, [result_numerator]
    call print_float_from_eax

    ; Вывод знаменателя
    ; call: print_string(msg_addr)
    lea rdi, [msg_denominator]
    call print_string

    ; call: print_float_from_eax(float_bits)
    mov eax, [result_denominator]
    call print_float_from_eax

    ; Вывод результата
    ; call: print_string(msg_addr)
    lea rdi, [msg_result]
    call print_string

    ; call: print_float_from_eax(float_bits)
    mov eax, [result_final]
    call print_float_from_eax

    jmp .exit

; =============================================================================
; Обработчики ошибок и выход
; =============================================================================

.error_a_zero:
    ; call: print_string(err_msg)
    lea rdi, [error_div_a]
    call print_string
    jmp .exit

.error_denom_zero:
    ; call: print_string(err_msg)
    lea rdi, [error_div_d]
    call print_string
    jmp .exit

.exit:
    ; syscall: exit(0)
    mov rax, 60
    xor rdi, rdi
    syscall

; =============================================================================
; Вспомогательные функции
; =============================================================================

; -----------------------------------------------------------------------------
; calculate_numerator
;
; Вычисляет числитель формулы: n = b * 7 + 64 / a
;
; Возвращает:
;   eax - битовое представление результата (float)
; -----------------------------------------------------------------------------
calculate_numerator:
    push rbp
    mov rbp, rsp
    sub rsp, 16                 ; Выделение места под локальную переменную
    
    ; 1. temp1 = b * 7
    fld dword [var_b]           ; ST0 = b
    fld dword [const_seven]     ; ST0 = 7.0, ST1 = b
    fmulp st1, st0              ; ST0 = b * 7.0
    
    ; 2. temp2 = 64 / a
    fld dword [const_sixtyfour] ; ST0 = 64.0, ST1 = b*7
    fld dword [var_a]           ; ST0 = a,    ST1 = 64.0, ST2 = b*7
    fdivp st1, st0              ; ST0 = 64/a, ST1 = b*7
    
    ; 3. n = temp1 + temp2
    faddp st1, st0              ; ST0 = (b*7) + (64/a)
    
    ; Сохранение результата
    fstp dword [rbp-4]
    mov eax, [rbp-4]
    
    mov rsp, rbp
    pop rbp
    ret

; -----------------------------------------------------------------------------
; calculate_denominator
;
; Вычисляет знаменатель формулы: d = 31 - c * b / 2
;
; Возвращает:
;   eax - битовое представление результата (float)
; -----------------------------------------------------------------------------
calculate_denominator:
    push rbp
    mov rbp, rsp
    sub rsp, 16
    
    ; 1. temp1 = c * b
    fild dword [var_c]          ; ST0 = c (int -> float conversion)
    fld dword [var_b]           ; ST0 = b, ST1 = c
    fmulp st1, st0              ; ST0 = c * b
    
    ; 2. temp2 = (c * b) / 2
    fld dword [const_two]       ; ST0 = 2.0, ST1 = c*b
    fdivp st1, st0              ; ST0 = (c*b) / 2
    
    ; 3. d = 31 - temp2
    fld dword [const_thirtyone] ; ST0 = 31.0, ST1 = temp2
    fxch st1                    ; ST0 = temp2, ST1 = 31.0
    fsubp st1, st0              ; ST0 = 31.0 - temp2
    
    ; Сохранение результата
    fstp dword [rbp-4]
    mov eax, [rbp-4]
    
    mov rsp, rbp
    pop rbp
    ret
