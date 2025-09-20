; ===============================================================================
; syscalls.asm
;
; Вывод строки "Hello world!" в консоль с использованием системных вызовов Linux
; ===============================================================================

section .data
    msg: db "Hello world!", 0x0a
    len: db $ - msg

section .text
    global _start
  
_start:
    ; syscall: write(stdout, string, length)
    mov eax, 4
    mov ebx, 1
    mov ecx, msg
    movzx edx, byte [len]
    int 0x80

    ; syscall: exit(0)
    mov eax, 1
    mov ebx, 0
    int 0x80