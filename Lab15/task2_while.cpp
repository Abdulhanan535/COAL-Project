// ======================================================================
//  LAB 15 · TASK 2 : the same while loop in C++
//  Compare with task2_while.asm line by line.
// ======================================================================
#include <iostream>

int main() {
    int n;
    std::cin >> n;

    int i = 1;                  // MOV CX, 1
    int sum = 0;                // MOV BX, 0

    while (i <= n) {            // WHILE_TOP: CMP CL, N ; JA WHILE_END
        sum += i;               // ADD BX, CX
        i++;                    // INC CX
    }                           // JMP WHILE_TOP

    std::cout << sum << "\n";    // CALL PRINT_NUM
    return 0;
}
