; ======================================================================
;  LAB 15 · TASK 2 : WHILE LOOP
;  Read n (one digit), compute sum = 1 + 2 + ... + n:
;
;      i = 1; sum = 0;
;      while (i <= n) { sum = sum + i; i = i + 1; }
;
;  then print sum (00..45) in decimal.
;  8086 assembly, emu8086 / MASM syntax
; ======================================================================
.MODEL SMALL
.STACK 100H

.DATA
N        DB 0
CRLF     DB 0Dh, 0Ah, '$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    ; ---- read n ----
    MOV AH, 01H
    INT 21H
    SUB AL, '0'
    MOV N, AL                   ; N = n

    ; ---- i = 1 ; sum = 0 ----
    MOV CX, 1                   ; CX = i
    MOV BX, 0                   ; BX = sum

WHILE_TOP:                      ; while (i <= n) {
    CMP CL, N                   ;   compare i with n
    JA  WHILE_END               ;   i > n ? exit (unsigned "above")
    ADD BX, CX                  ;   sum = sum + i ;
    INC CX                      ;   i = i + 1 ;
    JMP WHILE_TOP               ; }  back to the condition

WHILE_END:
    MOV AX, BX                  ; AX = sum
    CALL PRINT_NUM              ; print it in decimal
    LEA DX, CRLF
    MOV AH, 09H
    INT 21H
    MOV AH, 4CH
    INT 21H
MAIN ENDP

; ----------------------------------------------------------------------
; PRINT_NUM : print AX (0..99) in decimal
; ----------------------------------------------------------------------
PRINT_NUM PROC
    PUSH BX
    PUSH DX
    MOV BX, 10
    XOR DX, DX
    DIV BX                      ; AX = tens, DX = ones
    PUSH DX                     ; save the ones digit
    CMP AX, 0
    JE  PN_ONES
    ADD AL, '0'
    MOV DL, AL
    MOV AH, 02H
    INT 21H
PN_ONES:
    POP DX
    ADD DL, '0'
    MOV AH, 02H
    INT 21H
    POP DX
    POP BX
    RET
PRINT_NUM ENDP

END MAIN
