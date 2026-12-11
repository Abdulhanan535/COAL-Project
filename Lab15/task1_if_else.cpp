// ======================================================================
//  LAB 15 · TASK 1 : the same if-else in C++
//  Compare with task1_if_else.asm line by line.
// ======================================================================
#include <iostream>

int main() {
    int a, b;
    std::cin >> a >> b;          // read A and B

    if (a > b) {                // CMP BL, AL ; JLE ELSE_BRANCH
        std::cout << "A > B\n";
    } else {                    // ELSE_BRANCH:
        std::cout << "A <= B\n";
    }                           // END_IF:

    return 0;
}
