; ===========================================================
; unsigned_a.asm - вычисление условного выражения 
;
; Входные параметры:
;   a, b - глобальные переменные типа unsigned short
;
; Выходные параметры:
;   output - глобальная переменная типа signed int
; ===========================================================

extern read_unsigned_input, print_unsigned_output

section .data
    error_zero: db "Arithmetic error: Can't divide by zero!", 10
    error_zero_len: equ $ - error_zero

section .bss
    global a, b, output
    a resw 1
    b resw 1
    output resd 1

section .text
    global _start

_start:
    call read_unsigned_input

    xor eax, eax
    mov ax, [a]

    cmp ax, [b]
    jb @a_less_b
    ja @a_greater_b
    
    ; if a == b
    movzx eax, word [a]
    mul eax
    
    movzx ecx, word [b]
    test ecx, ecx
    jz @division_by_zero

    div ecx
    mov [output], eax
    jmp @end_if

@a_less_b:
    movzx eax, word [a]
    movzx ecx, word [b]

    test ecx, ecx
    jz @division_by_zero

    xor edx, edx
    div ecx
    add eax, 100
    mov [output], eax
    jmp @end_if 

@a_greater_b:
    mov dword [output], 32
    jmp @end_if
    
@division_by_zero:
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 2
    mov rsi, error_zero
    mov rdx, error_zero_len
    syscall

    ; syscall: exit(1)
    mov rax, 60
    mov rdi, 1
    syscall

@end_if:
    call print_unsigned_output

    ; syscall: exit(0)
    mov rax, 60
    xor rdi, rdi
    syscall
