; =============================================================================
; array_processing.asm
;
; Подсчет отрицательных чисел в диапазоне [lower, upper]
;
; Программа читает массив 16-битных знаковых чисел из файла, используя модуль 
; io_signed.asm. Затем запрашивает у пользователя границы диапазона 
; (переменные 'a' и 'b' из модуля ввода) и подсчитывает количество 
; отрицательных чисел в этом диапазоне.
;
; Зависимости:
;   io_signed.asm (должен быть слинкован вместе с этим файлом)
; =============================================================================

default rel                     ; Использовать RIP-relative адресацию

; === Импорт функций из io_signed.asm ===
extern read_int16_stream        ; Потоковое чтение чисел из файла
extern read_signed_input_vars   ; Интерактивный ввод двух переменных
extern print_signed_output_var  ; Форматированный вывод результата

section .data
    usage_msg db "Использование: ./array_processing <имя_файла>", 10
    usage_len equ $ - usage_msg
    
    file_err_msg db "Ошибка: не удалось открыть файл.", 10
    file_err_len equ $ - file_err_msg

    read_err_msg db "Ошибка: некорректные данные в файле.", 10
    read_err_len equ $ - read_err_msg

section .bss
    array resw 256              ; Массив чисел (int16_t), макс 256 элементов
    array_len resq 1            ; Реальное количество считанных элементов
    
    lower_bound resw 1          ; Нижняя граница (вводится как 'a')
    upper_bound resw 1          ; Верхняя граница (вводится как 'b')
    
    temp_val resw 1             ; Буфер для чтения одного числа

section .text
    global _start

; =============================================================================
; Главная программа
; =============================================================================
_start:
    ; --- 1. Проверка аргументов командной строки ---
    pop rax                       ; argc
    cmp rax, 2                    ; Ожидаем: progname filename
    jne .usage
    
    pop rsi                       ; skip argv[0]
    pop rdi                       ; filename (argv[1])
    
    ; --- 2. Открытие файла ---
    ; syscall: open(filename, O_RDONLY, mode)
    ; filename уже в rdi
    mov rax, 2
    xor rsi, rsi
    xor rdx, rdx
    syscall
    
    test rax, rax
    js .file_error                ; Если rax < 0 (ошибка)
    mov r15, rax                  ; Сохраняем FD в r15 (callee-saved)

    ; --- 3. Чтение чисел из файла (используя io_signed) ---
    xor r12, r12                  ; r12 - индекс/счетчик элементов
    lea rbx, [array]              ; rbx - указатель на массив

.read_loop:
    cmp r12, 256                  ; Проверка на переполнение массива
    jge .close_file               ; Если массив полон, прекращаем чтение

    ; call: read_int16_stream(fd, &dest) -> status
    mov rdi, r15
    lea rsi, [temp_val]
    call read_int16_stream
    
    ; Обработка возвращаемого значения (rax):
    ;  1 = успех
    ;  0 = EOF
    ; <0 = ошибка
    cmp rax, 0
    je .close_file                ; EOF
    jl .data_error                ; Ошибка чтения/парсинга

    ; Сохранение числа в массив
    mov ax, word [temp_val]
    mov [rbx + r12 * 2], ax       ; *2 так как элементы 16-битные
    inc r12
    jmp .read_loop

.close_file:
    mov [array_len], r12          ; Сохраняем количество элементов

    ; syscall: close(fd)
    mov rax, 3
    mov rdi, r15
    syscall

    ; --- 4. Ввод границ диапазона ---
    ; Используем функцию модуля. Она спросит 'a' и 'b'.
    ; Мы будем трактовать 'a' как нижнюю границу, 'b' как верхнюю.
    ; call: read_signed_input_vars(&lower, &upper)
    lea rdi, [lower_bound]
    lea rsi, [upper_bound]
    call read_signed_input_vars

    ; --- 5. Обработка массива ---
    ; Задача: Найти кол-во чисел таких, что:
    ; (x < 0) AND (lower_bound <= x <= upper_bound)
    xor r14, r14                  ; r14 = Счетчик подходящих чисел (Result)
    xor rcx, rcx                  ; rcx = Индекс текущего элемента
    
    mov r12w, [lower_bound]       ; Кэшируем границы в регистры
    mov r13w, [upper_bound]
    
    mov r15, [array_len]          ; Общее количество элементов
    lea rbx, [array]              ; База массива

.process_loop:
    cmp rcx, r15
    jge .print_result             ; Если прошли весь массив

    movsx rax, word [rbx + rcx * 2] ; Загружаем int16 с расширением знака до 64
    
    ; Условие 1: Число должно быть отрицательным
    test rax, rax
    jns .next_iter                ; Если >= 0, пропускаем

    ; Условие 2: Число >= нижней границы
    ; Сравниваем 16-битные значения
    movsx rdx, r12w
    cmp rax, rdx
    jl .next_iter                ; Если x < lower, пропускаем

    ; Условие 3: Число <= верхней границы
    movsx rdx, r13w
    cmp rax, rdx
    jg .next_iter                ; Если x > upper, пропускаем

    ; Если все условия выполнены
    inc r14

.next_iter:
    inc rcx
    jmp .process_loop

    ; --- 6. Вывод результата ---
.print_result:
    ; call: print_signed_output_var(value)
    mov edi, r14d
    call print_signed_output_var

    ; syscall: exit(0)
    mov rax, 60
    xor rdi, rdi
    syscall

; =============================================================================
; Обработчики ошибок
; =============================================================================
.usage:
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    lea rsi, [usage_msg]
    mov rdx, usage_len
    syscall

    mov rdi, 1
    jmp .exit

.file_error:
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    lea rsi, [file_err_msg]
    mov rdx, file_err_len
    syscall

    mov rdi, 2
    jmp .exit

.data_error:
    ; syscall: write(stderr, string, length)
    mov rax, 1
    mov rdi, 2
    lea rsi, [read_err_msg]
    mov rdx, read_err_len
    syscall

    mov rdi, 3

.exit:
    ; syscall: exit(1-3)
    mov rax, 60
    syscall
