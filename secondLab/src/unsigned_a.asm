; ===========================================================
; unsigned_a.asm - вычисление условного выражения 
;
; Входные параметры:
;   a, b - глобальные переменные типа signed short
;
; Выходные параметры:
;   asm_result - глобальная переменная типа signed int
; ===========================================================
 
section .data
    extern a, b, asm_result
 
section .text
    global unsigned_a
 
unsigned_a:
    xor eax, eax
    mov ax, [a]
    cmp ax, [b]
    jb @a_less_b
    ja @a_greater_b
    
    ; if a = b
    mul word [a]
    div word [b]
    mov [asm_result], ax
    jmp @end_if
 
@a_less_b:
    movsx eax, ax
    movsx ecx, word [b]
    xor edx, edx
    div ecx
    add eax, 100
    mov [asm_result], eax
    jmp @end_if 
 
@a_greater_b:
    mov [asm_result], dword 32
    jmp @end_if
    
@end_if:
    ret