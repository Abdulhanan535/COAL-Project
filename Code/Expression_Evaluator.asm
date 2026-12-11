; ======================================================================
;  STACK-BASED EXPRESSION EVALUATOR  (INFIX -> POSTFIX -> RESULT)
;  COAL Lab Project | 8086 Assembly | emu8086 (MASM syntax)
; ----------------------------------------------------------------------
;  Module 1  Input and Tokenizer ........ Haseeb          (2504496)
;  Module 2  Infix to Postfix ........... Abdulhanan      (2501788)
;  Module 3  Postfix Evaluator .......... Abdullah Rehan  (2501778)
;  Module 4  Output, Errors and Driver .. Haroon          (2501797)
; ----------------------------------------------------------------------
;  Supports : + - * /  and ( )  on integers 0..32767, spaces allowed.
;             Signed 16-bit results. Integer division (truncates).
;             Unary minus is not supported (write 0 - 5, not -5).
;  Quit     : type Q at the prompt.
;
;  Token    : two words  (type, value)
;             type  0 = number, 1 = operator, 2 = '(' , 3 = ')'
;             value = the number, or the ASCII code of the symbol
;  Errors   : returned as CF = 1 and the error code in DL
;  Rule     : every procedure saves and restores the registers it
;             changes, except its outputs (AX / CF / DL as stated).
; ======================================================================

.MODEL SMALL
.STACK 100H

.DATA
; ---- token types ----
T_NUM    EQU 0
T_OP     EQU 1
T_LP     EQU 2
T_RP     EQU 3
T_END    EQU 4

; ---- error codes ----
E_CHAR   EQU 1                  ; invalid character
E_PAREN  EQU 2                  ; unbalanced parentheses
E_SYNTAX EQU 3                  ; malformed expression
E_DIV0   EQU 4                  ; division by zero
E_OVF    EQU 5                  ; overflow / stack full

STKMAX   EQU 40                 ; capacity of each stack (in words)

; ---- shared buffers ----
INBUF    DB 41, 0, 41 DUP(0)    ; DOS input buffer: max, count, text
TOKENS   DW 80 DUP(0)           ; token array   (40 tokens x 2 words)
TOKCNT   DW 0
POSTFIX  DW 80 DUP(0)           ; postfix buffer (same token format)
POSTCNT  DW 0
OPSTACK  DW 40 DUP(0)           ; operator stack
OPTOP    DW 0                   ; number of items on operator stack
VALSTACK DW 40 DUP(0)           ; operand stack
VALTOP   DW 0                   ; number of items on operand stack

; ---- messages ----
MSG_TITLE  DB 'STACK-BASED EXPRESSION EVALUATOR (INFIX TO POSTFIX)', 0Dh, 0Ah
           DB 'Operators: + - * /   Parentheses: ( )   Numbers: 0 to 32767', 0Dh, 0Ah
           DB 'Type Q to quit.', 0Dh, 0Ah, 0Dh, 0Ah, '$'
MSG_PROMPT DB 'Infix   : $'
MSG_POST   DB 'Postfix : $'
MSG_RES    DB 'Result  : $'
MSG_BYE    DB 'Program ended.$'
MSG_E1     DB 'Error: invalid character$'
MSG_E2     DB 'Error: unbalanced parentheses$'
MSG_E3     DB 'Error: malformed expression$'
MSG_E4     DB 'Error: division by zero$'
MSG_E5     DB 'Error: overflow (limit is -32768 to 32767)$'

.CODE

; ======================================================================
;  MODULE 4 : DRIVER
; ======================================================================
MAIN PROC
    MOV AX, @DATA
    MOV DS, AX

    LEA DX, MSG_TITLE
    CALL PRINT_STR

M_LOOP:
    LEA DX, MSG_PROMPT
    CALL PRINT_STR
    CALL READ_EXPR

    LEA SI, INBUF               ; quit if the input is just Q or q
    MOV AL, [SI+1]
    CMP AL, 1
    JNE M_EVAL
    MOV AL, [SI+2]
    OR  AL, 20h
    CMP AL, 'q'
    JE  M_EXIT

M_EVAL:
    CALL TOKENIZE               ; module 1
    JC  M_ERR
    CALL TO_POSTFIX             ; module 2
    JC  M_ERR

    LEA DX, MSG_POST
    CALL PRINT_STR
    CALL PRINT_POSTFIX
    CALL NEWLINE

    CALL EVAL_POSTFIX           ; module 3
    JC  M_ERR

    LEA DX, MSG_RES
    CALL PRINT_STR
    CALL INT_TO_ASCII           ; AX = result
    CALL NEWLINE
    CALL NEWLINE
    JMP M_LOOP

M_ERR:
    CALL SHOW_ERROR             ; DL = error code
    JMP M_LOOP

M_EXIT:
    LEA DX, MSG_BYE
    CALL PRINT_STR
    MOV AH, 4Ch
    INT 21h
MAIN ENDP

; ----------------------------------------------------------------------
; PRINT_STR : print the $-terminated string at DS:DX
; ----------------------------------------------------------------------
PRINT_STR PROC
    PUSH AX
    MOV AH, 09h
    INT 21h
    POP AX
    RET
PRINT_STR ENDP

; ----------------------------------------------------------------------
; NEWLINE : print carriage return + line feed
; ----------------------------------------------------------------------
NEWLINE PROC
    PUSH AX
    PUSH DX
    MOV AH, 02h
    MOV DL, 0Dh
    INT 21h
    MOV DL, 0Ah
    INT 21h
    POP DX
    POP AX
    RET
NEWLINE ENDP

; ----------------------------------------------------------------------
; INT_TO_ASCII : print the signed number in AX in decimal
; ----------------------------------------------------------------------
INT_TO_ASCII PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    CMP AX, 0
    JGE ITA_POS
    PUSH AX
    MOV DL, '-'
    MOV AH, 02h
    INT 21h
    POP AX
    NEG AX                      ; 8000h stays 8000h = 32768 unsigned
ITA_POS:
    MOV BX, 10
    XOR CX, CX                  ; digit counter
ITA_DIV:
    XOR DX, DX
    DIV BX                      ; AX = AX / 10, DX = digit
    PUSH DX
    INC CX
    OR  AX, AX
    JNZ ITA_DIV
ITA_OUT:
    POP DX
    ADD DL, '0'
    MOV AH, 02h
    INT 21h
    LOOP ITA_OUT
    POP DX
    POP CX
    POP BX
    POP AX
    RET
INT_TO_ASCII ENDP

; ----------------------------------------------------------------------
; PRINT_POSTFIX : print the postfix buffer, tokens separated by spaces
; ----------------------------------------------------------------------
PRINT_POSTFIX PROC
    PUSH AX
    PUSH CX
    PUSH DX
    PUSH SI
    LEA SI, POSTFIX
    MOV CX, POSTCNT
PP_NEXT:
    CMP CX, 0
    JE  PP_DONE
    MOV AX, [SI]                ; type
    MOV DX, [SI+2]              ; value
    ADD SI, 4
    DEC CX
    CMP AX, T_NUM
    JNE PP_OP
    MOV AX, DX
    CALL INT_TO_ASCII
    JMP PP_SPACE
PP_OP:
    MOV AH, 02h                 ; DL already holds the operator
    INT 21h
PP_SPACE:
    MOV DL, ' '
    MOV AH, 02h
    INT 21h
    JMP PP_NEXT
PP_DONE:
    POP SI
    POP DX
    POP CX
    POP AX
    RET
PRINT_POSTFIX ENDP

; ----------------------------------------------------------------------
; SHOW_ERROR : print the message for the error code in DL
; ----------------------------------------------------------------------
SHOW_ERROR PROC
    CMP DL, E_CHAR
    JNE SE_2
    LEA DX, MSG_E1
    JMP SE_PRINT
SE_2:
    CMP DL, E_PAREN
    JNE SE_3
    LEA DX, MSG_E2
    JMP SE_PRINT
SE_3:
    CMP DL, E_SYNTAX
    JNE SE_4
    LEA DX, MSG_E3
    JMP SE_PRINT
SE_4:
    CMP DL, E_DIV0
    JNE SE_5
    LEA DX, MSG_E4
    JMP SE_PRINT
SE_5:
    LEA DX, MSG_E5
SE_PRINT:
    CALL PRINT_STR
    CALL NEWLINE
    CALL NEWLINE
    RET
SHOW_ERROR ENDP

; ======================================================================
;  MODULE 1 : INPUT AND TOKENIZER
; ======================================================================

; ----------------------------------------------------------------------
; READ_EXPR : read a line into INBUF and end it with a 0 byte
; ----------------------------------------------------------------------
READ_EXPR PROC
    PUSH AX
    PUSH BX
    PUSH DX
    PUSH SI
    LEA DX, INBUF
    MOV AH, 0Ah
    INT 21h
    CALL NEWLINE
    LEA SI, INBUF
    XOR BH, BH
    MOV BL, [SI+1]              ; BX = number of characters typed
    ADD SI, BX
    MOV BYTE PTR [SI+2], 0      ; 0 marks the end of the text
    POP SI
    POP DX
    POP BX
    POP AX
    RET
READ_EXPR ENDP

; ----------------------------------------------------------------------
; IS_DIGIT : in AL = character      out CF = 1 if '0'..'9'
; ----------------------------------------------------------------------
IS_DIGIT PROC
    CMP AL, '0'
    JB  ID_NO
    CMP AL, '9'
    JA  ID_NO
    STC
    RET
ID_NO:
    CLC
    RET
IS_DIGIT ENDP

; ----------------------------------------------------------------------
; IS_OP : in AL = character         out CF = 1 if + - * /
; ----------------------------------------------------------------------
IS_OP PROC
    CMP AL, '+'
    JE  IO_YES
    CMP AL, '-'
    JE  IO_YES
    CMP AL, '*'
    JE  IO_YES
    CMP AL, '/'
    JE  IO_YES
    CLC
    RET
IO_YES:
    STC
    RET
IS_OP ENDP

; ----------------------------------------------------------------------
; ASCII_TO_INT : in SI -> first digit
;                out AX = value, SI -> first character after the number
;                CF = 1 if the number is larger than 32767
; ----------------------------------------------------------------------
ASCII_TO_INT PROC
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX                  ; CX = value so far
A2I_LOOP:
    MOV AL, [SI]
    CALL IS_DIGIT
    JNC A2I_DONE
    MOV AX, CX
    MOV BX, 10
    MUL BX                      ; DX:AX = value * 10
    OR  DX, DX
    JNZ A2I_OVF
    MOV CX, AX
    MOV AL, [SI]
    SUB AL, '0'
    XOR AH, AH
    ADD CX, AX                  ; value = value * 10 + digit
    JC  A2I_OVF
    CMP CX, 7FFFh
    JA  A2I_OVF
    INC SI
    JMP A2I_LOOP
A2I_DONE:
    MOV AX, CX
    CLC
    JMP A2I_EXIT
A2I_OVF:
    STC
A2I_EXIT:
    POP DX
    POP CX
    POP BX
    RET
ASCII_TO_INT ENDP

; ----------------------------------------------------------------------
; NEXT_TOKEN : in SI -> current position in the text
;              out AL = token type (T_END at the 0 byte)
;                  CX = value (number, or ASCII code of the symbol)
;                  SI -> first character after the token
;                  CF = 1 and DL = error code on error
; ----------------------------------------------------------------------
NEXT_TOKEN PROC
NT_SKIP:
    MOV AL, [SI]
    CMP AL, ' '
    JNE NT_CHECK
    INC SI
    JMP NT_SKIP
NT_CHECK:
    OR  AL, AL
    JZ  NT_END
    CALL IS_DIGIT
    JC  NT_NUM
    CALL IS_OP
    JC  NT_OP
    CMP AL, '('
    JE  NT_LP
    CMP AL, ')'
    JE  NT_RP
    MOV DL, E_CHAR
    STC
    RET
NT_NUM:
    CALL ASCII_TO_INT
    JC  NT_OVF
    MOV CX, AX
    MOV AL, T_NUM
    CLC
    RET
NT_OVF:
    MOV DL, E_OVF
    STC
    RET
NT_OP:
    MOV AH, T_OP
    JMP NT_SYMBOL
NT_LP:
    MOV AH, T_LP
    JMP NT_SYMBOL
NT_RP:
    MOV AH, T_RP
NT_SYMBOL:
    XOR CX, CX
    MOV CL, AL                  ; value = the symbol
    MOV AL, AH                  ; AL = type
    INC SI
    CLC
    RET
NT_END:
    MOV AL, T_END
    CLC
    RET
NEXT_TOKEN ENDP

; ----------------------------------------------------------------------
; TOKENIZE : split INBUF into the TOKENS array and check the order of
;            tokens. BL = 0 when an operand is expected, 1 when an
;            operator or ')' is expected.
;            out TOKCNT, TOKENS   CF = 1 and DL = error code on error
; ----------------------------------------------------------------------
TOKENIZE PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    LEA SI, INBUF
    ADD SI, 2
    LEA DI, TOKENS
    MOV TOKCNT, 0
    MOV BL, 0
TK_LOOP:
    CALL NEXT_TOKEN
    JC  TK_EXIT
    CMP AL, T_END
    JE  TK_END
    CMP AL, T_NUM
    JE  TK_NUM
    CMP AL, T_LP
    JE  TK_LP
    CMP AL, T_RP
    JE  TK_RP
    CMP BL, 0                   ; operator needs an operand before it
    JE  TK_SYN
    MOV BL, 0
    JMP TK_STORE
TK_NUM:
    CMP BL, 1                   ; number cannot follow a number or ')'
    JE  TK_SYN
    MOV BL, 1
    JMP TK_STORE
TK_LP:
    CMP BL, 1                   ; '(' cannot follow a number or ')'
    JE  TK_SYN
    JMP TK_STORE
TK_RP:
    CMP BL, 0                   ; ')' needs an operand before it
    JE  TK_SYN
    MOV BL, 1
TK_STORE:
    XOR AH, AH
    MOV [DI], AX                ; type
    MOV [DI+2], CX              ; value
    ADD DI, 4
    INC TOKCNT
    JMP TK_LOOP
TK_END:
    CMP BL, 1                   ; must end after an operand or ')'
    JE  TK_OK
TK_SYN:
    MOV DL, E_SYNTAX
    STC
    JMP TK_EXIT
TK_OK:
    CLC
TK_EXIT:
    POP DI
    POP SI
    POP CX
    POP BX
    POP AX
    RET
TOKENIZE ENDP

; ======================================================================
;  MODULE 2 : INFIX TO POSTFIX  (shunting-yard)
; ======================================================================

; ----------------------------------------------------------------------
; PRECEDENCE : in AL = operator     out AL = * / -> 2, + - -> 1, ( -> 0
; ----------------------------------------------------------------------
PRECEDENCE PROC
    CMP AL, '*'
    JE  PR_HIGH
    CMP AL, '/'
    JE  PR_HIGH
    CMP AL, '+'
    JE  PR_LOW
    CMP AL, '-'
    JE  PR_LOW
    MOV AL, 0
    RET
PR_HIGH:
    MOV AL, 2
    RET
PR_LOW:
    MOV AL, 1
    RET
PRECEDENCE ENDP

; ----------------------------------------------------------------------
; PUSH_OP : in AX = value           out CF = 1, DL = E_OVF if stack full
; ----------------------------------------------------------------------
PUSH_OP PROC
    PUSH BX
    MOV BX, OPTOP
    CMP BX, STKMAX
    JAE PO_FULL
    SHL BX, 1                   ; word index -> byte offset
    MOV OPSTACK[BX], AX
    INC OPTOP
    POP BX
    CLC
    RET
PO_FULL:
    POP BX
    MOV DL, E_OVF
    STC
    RET
PUSH_OP ENDP

; ----------------------------------------------------------------------
; POP_OP : out AX = value removed from the top (stack must not be empty)
; ----------------------------------------------------------------------
POP_OP PROC
    PUSH BX
    DEC OPTOP
    MOV BX, OPTOP
    SHL BX, 1
    MOV AX, OPSTACK[BX]
    POP BX
    RET
POP_OP ENDP

; ----------------------------------------------------------------------
; PEEK_OP : out AX = top value, left on the stack (must not be empty)
; ----------------------------------------------------------------------
PEEK_OP PROC
    PUSH BX
    MOV BX, OPTOP
    DEC BX
    SHL BX, 1
    MOV AX, OPSTACK[BX]
    POP BX
    RET
PEEK_OP ENDP

; ----------------------------------------------------------------------
; EMIT_TOKEN : in AX = type, DX = value, DI -> next free postfix slot
;              writes the token, DI = DI + 4, POSTCNT = POSTCNT + 1
; ----------------------------------------------------------------------
EMIT_TOKEN PROC
    MOV [DI], AX
    MOV [DI+2], DX
    ADD DI, 4
    INC POSTCNT
    RET
EMIT_TOKEN ENDP

; ----------------------------------------------------------------------
; TO_POSTFIX : convert TOKENS (infix) to POSTFIX
;              out POSTCNT, POSTFIX   CF = 1 and DL = error code on error
; ----------------------------------------------------------------------
TO_POSTFIX PROC
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH SI
    PUSH DI
    LEA SI, TOKENS
    LEA DI, POSTFIX
    MOV CX, TOKCNT
    MOV POSTCNT, 0
    MOV OPTOP, 0
TP_NEXT:
    CMP CX, 0
    JE  TP_FLUSH
    MOV AX, [SI]                ; AX = type
    MOV BX, [SI+2]              ; BX = value
    ADD SI, 4
    DEC CX
    CMP AX, T_NUM
    JE  TP_NUM
    CMP AX, T_LP
    JE  TP_LP
    CMP AX, T_RP
    JE  TP_RP

TP_OP:                          ; operator: pop operators of higher or equal precedence
    CMP OPTOP, 0
    JE  TP_PUSH
    CALL PEEK_OP
    CALL PRECEDENCE             ; AL = precedence of the stack top
    MOV DH, AL
    MOV AL, BL
    CALL PRECEDENCE             ; AL = precedence of the new operator
    CMP DH, AL
    JB  TP_PUSH
    CALL POP_OP
    MOV DX, AX
    MOV AX, T_OP
    CALL EMIT_TOKEN
    JMP TP_OP
TP_PUSH:
    MOV AX, BX
    CALL PUSH_OP
    JC  TP_EXIT
    JMP TP_NEXT

TP_NUM:                         ; number: straight to the output
    MOV DX, BX
    CALL EMIT_TOKEN
    JMP TP_NEXT

TP_LP:                          ; '(' : push
    MOV AX, BX
    CALL PUSH_OP
    JC  TP_EXIT
    JMP TP_NEXT

TP_RP:                          ; ')' : pop until the matching '('
    CMP OPTOP, 0
    JE  TP_PERR
    CALL POP_OP
    CMP AX, '('
    JNE TP_RPEMIT
    JMP TP_NEXT
TP_RPEMIT:
    MOV DX, AX
    MOV AX, T_OP
    CALL EMIT_TOKEN
    JMP TP_RP

TP_FLUSH:                       ; end of input: pop what is left
    CMP OPTOP, 0
    JE  TP_OK
    CALL POP_OP
    CMP AX, '('                 ; a '(' left over has no ')'
    JE  TP_PERR
    MOV DX, AX
    MOV AX, T_OP
    CALL EMIT_TOKEN
    JMP TP_FLUSH
TP_OK:
    CLC
    JMP TP_EXIT
TP_PERR:
    MOV DL, E_PAREN
    STC
TP_EXIT:
    POP DI
    POP SI
    POP CX
    POP BX
    POP AX
    RET
TO_POSTFIX ENDP

; ======================================================================
;  MODULE 3 : POSTFIX EVALUATOR
; ======================================================================

; ----------------------------------------------------------------------
; PUSH_VAL : in AX = value          out CF = 1, DL = E_OVF if stack full
; ----------------------------------------------------------------------
PUSH_VAL PROC
    PUSH BX
    MOV BX, VALTOP
    CMP BX, STKMAX
    JAE PV_FULL
    SHL BX, 1
    MOV VALSTACK[BX], AX
    INC VALTOP
    POP BX
    CLC
    RET
PV_FULL:
    POP BX
    MOV DL, E_OVF
    STC
    RET
PUSH_VAL ENDP

; ----------------------------------------------------------------------
; POP_VAL : out AX = value removed from the top (stack must not be empty)
; ----------------------------------------------------------------------
POP_VAL PROC
    PUSH BX
    DEC VALTOP
    MOV BX, VALTOP
    SHL BX, 1
    MOV AX, VALSTACK[BX]
    POP BX
    RET
POP_VAL ENDP

; ----------------------------------------------------------------------
; APPLY_OP : in AL = operator
;            pops the right and left operands, pushes the result
;            out CF = 1 and DL = error code on error
; ----------------------------------------------------------------------
APPLY_OP PROC
    PUSH BX
    PUSH CX
    MOV CH, AL                  ; CH = operator
    CMP VALTOP, 2
    JB  AO_SYN                  ; fewer than two operands
    CALL POP_VAL
    MOV BX, AX                  ; BX = right operand
    CALL POP_VAL                ; AX = left operand
    CMP CH, '+'
    JE  AO_ADD
    CMP CH, '-'
    JE  AO_SUB
    CMP CH, '*'
    JE  AO_MUL
    CMP BX, 0                   ; operator is '/'
    JE  AO_DIV0
    CMP BX, -1                  ; x / -1 = -x  (avoids IDIV overflow)
    JE  AO_NEG
    CWD
    IDIV BX                     ; AX = quotient
    JMP AO_PUSH
AO_NEG:
    NEG AX
    JO  AO_OVF
    JMP AO_PUSH
AO_ADD:
    ADD AX, BX
    JO  AO_OVF
    JMP AO_PUSH
AO_SUB:
    SUB AX, BX
    JO  AO_OVF
    JMP AO_PUSH
AO_MUL:
    IMUL BX                     ; DX:AX = AX * BX
    JO  AO_OVF                  ; OF = 1 if the result does not fit in AX
AO_PUSH:
    CALL PUSH_VAL               ; CF / DL come from PUSH_VAL
    JMP AO_EXIT
AO_SYN:
    MOV DL, E_SYNTAX
    JMP AO_ERR
AO_DIV0:
    MOV DL, E_DIV0
    JMP AO_ERR
AO_OVF:
    MOV DL, E_OVF
AO_ERR:
    STC
AO_EXIT:
    POP CX
    POP BX
    RET
APPLY_OP ENDP

; ----------------------------------------------------------------------
; EVAL_POSTFIX : evaluate POSTFIX with the operand stack
;                out AX = result
;                CF = 1 and DL = error code on error
; ----------------------------------------------------------------------
EVAL_POSTFIX PROC
    PUSH BX
    PUSH CX
    PUSH SI
    LEA SI, POSTFIX
    MOV CX, POSTCNT
    MOV VALTOP, 0
EV_NEXT:
    CMP CX, 0
    JE  EV_DONE
    MOV AX, [SI]                ; type
    MOV DX, [SI+2]              ; value
    ADD SI, 4
    DEC CX
    CMP AX, T_NUM
    JNE EV_OP
    MOV AX, DX                  ; number: push it
    CALL PUSH_VAL
    JC  EV_EXIT
    JMP EV_NEXT
EV_OP:
    MOV AL, DL                  ; operator: apply it
    CALL APPLY_OP
    JC  EV_EXIT
    JMP EV_NEXT
EV_DONE:
    CMP VALTOP, 1               ; exactly one value must remain
    JNE EV_BAD
    CALL POP_VAL
    CLC
    JMP EV_EXIT
EV_BAD:
    MOV DL, E_SYNTAX
    STC
EV_EXIT:
    POP SI
    POP CX
    POP BX
    RET
EVAL_POSTFIX ENDP

END MAIN
