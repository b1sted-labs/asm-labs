; ====================================================================
; calc_8bit - вычисление выражения (b * 7 + 64 / a) / (31 - c * b / 2)
;
; Входные параметры:
;   a, b, c - глобальные переменные типа signed char
;
; Выходные параметры:
;   asm_numerator, asm_denominator, asm_fraction - 
;   глобальные переменные типа signed short
; ====================================================================
 
section .data
    extern a, b, c
    extern asm_numerator, asm_denominator, asm_fraction
 
section .text
    global calc_8bit
 
calc_8bit:
    ; Действие первое: b * 7
    mov al, [b]
    mov bl, 7
    imul bl                   ; AL * BL → AX (AH:AL, 16 бит)
    mov cx, ax
 
    ; Действие второе: 64 / a
    mov al, 64
    cbw                       ; AL → AX (подготовка делимого)
    mov bl, [a]
    idiv bl                   ; AX / BL → AL (частное), AH (остаток)
 
    ; Действие третье: формирование числителя = b * 7 + 64 / a
    cbw                       ; AL → AX (расширяем только частное)
    add ax, cx
    mov [asm_numerator], ax
    mov cx, ax
 
    ; Действие четвертое: c * b
    mov al, [c]
    mov bl, [b]
    imul bl                   ; AL * BL → AX (AH:AL, 16 бит)
 
    ; Действие пятое: (c * b) / 2
    cwd                       ; AX → DX:AX (знаковое расширение)
    mov bx, 2
    idiv bx                   ; DX:AX / BX → AX (частное), DX (остаток)
 
    ; Действие шестое: формирование знаменателя = 31 - (c * b) / 2
    mov dx, ax
    mov ax, 31
    sub ax, dx
    mov [asm_denominator], ax
 
    ; Действие седьмое: формирование итоговой дроби
    mov bx, ax
    mov ax, cx
    cwd                       ; AX → DX:AX (знаковое расширение)
    idiv bx                   ; DX:AX / BX → AX (частное), DX (остаток)
    mov [asm_fraction], ax
 
    ret