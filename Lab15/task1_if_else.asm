; ======================================================================
;  LAB 15 · TASK 1 : IF - ELSE STATEMENT
;  Read two digits A and B, then:
;      if (A > B)  print "A > B"
;      else        print "A <= B"
;  8086 assembly, emu8086 / MASM syntax
; ======================================================================
.MODEL SMALL
.STACK 100H

.DATA
MSG_THEN DB 'A > B$'
MSG_ELSE DB 'A <= B$'
CRLF     DB 0Dh, 0Ah, '$'

.CODE
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    ; ---- read A (one digit) ----
    MOV AH, 01H                 ; DOS: character input -> AL
    INT 21H
    SUB AL, '0'                 ; ASCII digit -> numeric value
    MOV BL, AL                  ; BL = A

    ; ---- read B (one digit) ----
    MOV AH, 01H
    INT 21H
    SUB AL, '0'                 ; AL = B

    ; ---- if (A > B) ----
    CMP BL, AL                  ; A - B, only the flags are kept
    JLE ELSE_BRANCH             ; jump to else if A <= B (signed)

    ; ---- then branch ----
    LEA DX, MSG_THEN
    MOV AH, 09H
    INT 21H
    JMP END_IF                  ; skip the else branch

ELSE_BRANCH:
    ; ---- else branch ----
    LEA DX, MSG_ELSE
    MOV AH, 09H
    INT 21H

END_IF:
    LEA DX, CRLF
    MOV AH, 09H
    INT 21H
    MOV AH, 4CH                 ; terminate
    INT 21H
MAIN ENDP
END MAIN
