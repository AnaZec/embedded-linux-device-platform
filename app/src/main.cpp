#include <fstream>
#include <iostream>

int main() {
    std::ifstream temperature_file("/sys/class/thermal/thermal_zone0/temp");
    int millidegrees = 0;

    if (!(temperature_file >> millidegrees)) {
        std::cerr << "Failed to read Pi temperature\n";
        return 1;
    }

    std::cout << "temperature_c=" << millidegrees / 1000.0 << '\n';
    return 0;
}
