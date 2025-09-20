; ===============================================================================
; libc.asm
;
; Вывод строки "Hello world!" в консоль с использованием системных вызовов Linux
; и функции printf из libc
; ===============================================================================

section .data
    syscall_msg: db "Hello world via syscall!", 0x0a
    syscall_len: db $ - syscall_msg

    printf_msg: db "Hello world via printf!", 0x0a, 0
    format_str: db "%s", 0

section .text
    extern printf
    global main
  
main:
    ; syscall: write(stdout, string, length)
    mov rax, 1
    mov rdi, 1
    mov rsi, syscall_msg
    movzx rdx, byte [syscall_len]
    syscall

    ; libc: printf(format, string, ...)
    ; ABI (System V x86-64): RDI/RSI/RDX = аргументы, RAX = кол-во XMM регистров (floating-point)
    mov rdi, format_str
    mov rsi, printf_msg
    mov rax, 0
    call printf

    ; syscall: exit(0)
    mov rax, 60
    mov rdi, 0
    syscall