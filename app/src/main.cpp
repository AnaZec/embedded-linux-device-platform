#include <fstream>
#include <iostream>
#include <string>

int main(int argc, char* argv[]) {
    if (argc > 2) {
        std::cerr << "Usage: pi-temperature [temperature-file]\n";
        return 2;
    }

    const char* temperature_path =
        argc == 2 ? argv[1] : "/sys/class/thermal/thermal_zone0/temp";

    std::ifstream temperature_file(temperature_path);
    long millidegrees = 0;
    char extra = '\0';

    if (!(temperature_file >> millidegrees) ||
        (temperature_file >> extra) ||
        millidegrees < -40000 || millidegrees > 150000) {
        std::cerr << "Invalid temperature reading from " << temperature_path << '\n';
        return 1;
    }

    std::ifstream model_file("/proc/device-tree/model", std::ios::binary);
    std::string model;
    if (!std::getline(model_file, model, '\0') || model.empty()) {
        std::cerr << "Could not read device-tree model\n";
        return 1;
    }

    std::ifstream uptime_file("/proc/uptime");
    double uptime_seconds = 0;
    if (!(uptime_file >> uptime_seconds)) {
        std::cerr << "Could not read uptime\n";
        return 1;
    }

    std::cout << "model=" << model
              << " temperature_c=" << millidegrees / 1000.0
              << " uptime_s=" << static_cast<long long>(uptime_seconds)
              << '\n';
    return 0;
}
