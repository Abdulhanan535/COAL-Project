# Stack-Based Expression Evaluator (8086 Assembly)

A COAL lab project: an infix expression calculator written in 8086 assembly for **emu8086**.
It reads an expression like `(2+3)*4`, converts it to postfix (`2 3 + 4 *`), evaluates it with a
stack, and prints both the postfix string and the result (`20`).

```
Infix   : (2+3)*4
Postfix : 2 3 + 4 *
Result  : 20
```

## Team

| Member | Roll no. | Module |
|---|---|---|
| Haseeb | 2504496 | Module 1 · Input and tokenizer |
| Abdulhanan | 2501788 | Module 2 · Infix to postfix |
| Abdullah Rehan | 2501778 | Module 3 · Postfix evaluator |
| Haroon | 2501797 | Module 4 · Output, errors and driver |
| Aitzaz | 2501805 | Testing and documentation |

## Features

- Operators `+ - * /`, parentheses `( )`, spaces anywhere.
- Integers `0 … 32767` as input; signed 16-bit results.
- Integer division (truncates toward zero).
- Five error conditions: invalid character, unbalanced parentheses, syntax, division by zero, overflow.
- Repeats until the user types `Q`.

## Repository layout

```
Code/          Expression_Evaluator.asm   complete, commented source
Report/        COAL_Project_Report.pdf    full project report
               module2_line_by_line.html  study sheet for module 2
Output/        execution screenshots and sample test cases
Analysis/      performance, memory and instruction-count analysis
Presentation/  COAL_Project_Presentation.pptx, infix-to-postfix animation
```

## Build and run

Requirements: [emu8086](https://emu8086.com/) 4.x (Windows, or Linux through Wine).

1. Open emu8086 and load `Code/Expression_Evaluator.asm`.
2. Press **F5** (compile and emulate) or click *compile and emulate*.
   The build files appear in `MyBuild/` as `Expression_Evaluator.exe_`.
3. Click **run** in the emulator window.
4. Type an expression on the emulator screen and press Enter. Type `Q` to quit.

On Linux the project was run with emu8086 4.08 under Wine:

```bash
wine ~/.wine/drive_c/emu8086/emu8086.exe
```

## How it works

```
keyboard → TOKENIZE → TO_POSTFIX → EVAL_POSTFIX → screen
           module 1    module 2     module 3        module 4 (driver)
```

- A **token** is two words: a type (`0` number, `1` operator, `2` `(`, `3` `)`, `4` end) and a value
  (the number, or the ASCII code of the symbol).
- **Conversion** keeps operators on `OPSTACK` until it is safe to output them: a number is emitted
  immediately, `(` is pushed, `)` pops until `(`, and an operator pops while the top has greater or
  equal precedence (which gives left associativity).
- **Evaluation** pushes numbers on `VALSTACK`; an operator pops the right operand, then the left,
  computes and pushes the result.
- Errors travel uniformly: **CF = 1** plus a code in **DL** (`1` char, `2` paren, `3` syntax,
  `4` div by zero, `5` overflow). Success is CF = 0.

## Limitations

- No unary minus (write `0-5` instead of `-5`).
- 16-bit signed arithmetic only; results outside ±32767 report overflow.
- Input line limited to 40 characters, 40 tokens per expression.
- Only `+ - * /` and parentheses.

## Documentation

- `Report/COAL_Project_Report.pdf` — the complete report.
- `Presentation/COAL_Project_Presentation.pptx` — 12-slide deck.
- `Presentation/module2_infix_to_postfix.html` — step-by-step animation of the converter.
- `Report/module2_line_by_line.html` — every line of module 2 explained.
