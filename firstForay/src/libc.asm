; ===============================================================================
; libc.asm
;
; Вывод строки "Hello world!" в консоль с использованием системных вызовов Linux
; и функции printf из libc
;
; Код содержит смешение 32-битных (syscalls) и 64-битных (printf) инструкций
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
    mov eax, 4
    mov ebx, 1
    mov ecx, syscall_msg
    movzx edx, byte [syscall_len]
    int 0x80

    ; libc: printf(format, string, ...)
    ; ABI (System V x86-64): RDI/RSI/RDX = аргументы, RAX = кол-во XMM регистров (floating-point)
    mov rdi, format_str
    mov rsi, printf_msg
    mov rax, 0
    call printf

    ; syscall: exit(0)
    mov eax, 1
    mov ebx, 0
    int 0x80