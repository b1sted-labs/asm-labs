; ===========================================================
; signed_a.asm - вычисление условного выражения 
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
    global signed_a
 
signed_a:
    xor eax, eax
    mov ax, [a]
    cmp ax, [b]
    jl @a_less_b
    jnle @a_greater_b
    
    ; if a = b
    imul word [a]
    idiv word [b]
    cwd
    mov [asm_result], ax
    mov [asm_result + 2], dx
    jmp @end_if
 
@a_less_b:
    movsx eax, ax
    movsx ecx, word [b]
    cdq
    idiv ecx
    add eax, 100
    mov [asm_result], eax
    jmp @end_if 
 
@a_greater_b:
    mov [asm_result], dword 32
    jmp @end_if
    
@end_if:
    ret