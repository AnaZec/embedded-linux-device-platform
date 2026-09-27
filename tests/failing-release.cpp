#include <iostream>

int main() {
    std::cerr << "Injected failure: exit 42\n";
    return 42;
}
