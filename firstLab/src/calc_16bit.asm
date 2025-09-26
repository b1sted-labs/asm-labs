; =====================================================================
; calc_16bit - вычисление выражения (b * 7 + 64 / a) / (31 - c * b / 2)
;
; Входные параметры:
;   a, b, c - глобальные переменные типа unsigned short int
;
; Выходные параметры:
;   asm_numerator, asm_denominator, asm_fraction - 
;   глобальные переменные типа signed int
; =====================================================================
 
section .data
    extern a, b, c
    extern asm_numerator, asm_denominator, asm_fraction
 
section .text
    global calc_16bit
 
calc_16bit:
    ; Действие первое: b * 7
    mov ax, [b]
    mov bx, 7
    mul bx                         ; AX * BX -> DX:AX (32 бита)
    mov cx, dx
    mov bx, ax
 
    ; Действие второе: 64 / a
    mov ax, 64
    mov dx, 0
    div word [a]                   ; DX:AX / [a] -> AX (частное), DX (остаток)
 
    ; Действие третье: формирование числителя = b * 7 + 64 / a
    add ax, bx
    adc cx, 0                      ; Складываем старшие части с учётом флага переноса
    mov [asm_numerator], ax
    mov [asm_numerator + 2], cx
 
    ; Действие четвертое: c * b
    mov eax, 0
    mov ax, [c]
 
    mov ebx, 0
    mov bx, [b]
 
    mul ebx                        ; EAX * EBX -> EDX:EAX (64 бита)
 
    ; Действие пятое: (c * b) / 2
    mov ebx, 2
    div ebx                        ; EDX:EAX / EBX -> EAX (частное), EDX (остаток)
 
    ; Действие шестое: формирование знаменателя = 31 - (c * b) / 2
    mov ecx, eax
    mov edx, 0
    mov eax, 31
    sub eax, ecx
    mov [asm_denominator], eax
 
    ; Действие седьмое: формирование итоговой дроби
    mov eax, [asm_numerator]
    mov edx, 0
    div dword [asm_denominator]    ; EDX:EAX / [asm_denominator] -> EAX (частное)
    mov [asm_fraction], eax
 
    ret