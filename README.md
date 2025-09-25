# Flutter Development Helper Scripts

A collection of bash scripts to streamline Flutter app development and testing workflow.

## 🚀 Scripts Overview

### 1. Flutter App Runner (`run_flutter_app.sh`)

An intelligent Flutter development helper that automates the entire app testing workflow:

- **Auto-discovery**: Automatically finds all Flutter projects in your directory
- **Device selection**: Lists and selects target devices (emulators, simulators, physical devices)
- **Screen mirroring**: Automatically starts `scrcpy` for Android physical devices
- **DevTools integration**: Monitors Flutter output and auto-opens DevTools in your browser
- **Multiple modes**: Supports both interactive and command-line usage

#### Features

- ✅ Automatic Flutter project detection
- ✅ Interactive device selection
- ✅ Android screen mirroring with scrcpy
- ✅ Automatic DevTools launching
- ✅ Debug mode support
- ✅ Command-line and interactive modes
- ✅ Graceful cleanup on exit

#### Usage

**Interactive Mode:**
```bash
./run_flutter_app.sh
```

**Command Line Mode:**
```bash
# Select app 3, device 1
./run_flutter_app.sh 3 1

# With debug mode
./run_flutter_app.sh 3 1 --debug

# Using flags
./run_flutter_app.sh --3 --1 --debug
```

**Options:**
- `--debug`: Run Flutter app in debug mode
- `--help`: Show help message
- `APP_NUM DEVICE_NUM`: Select app and device by numbers
- `--APP_NUM --DEVICE_NUM`: Alternative flag syntax

#### Prerequisites

- Flutter SDK installed and in PATH
- For Android mirroring: `scrcpy` (`brew install scrcpy` on macOS)
- For DevTools: Chrome browser (recommended)

### 2. Phone Connection Monitor (`phone_connection_monitor.sh`)

A monitoring script that continuously checks Android phone connectivity via ADB and runs diagnostic scripts while the device is disconnected.

#### Features

- ✅ Continuous ADB connection monitoring
- ✅ Network connectivity checks
- ✅ Automatic reconnection attempts
- ✅ Diagnostic scripts execution during disconnection
- ✅ Customizable phone IP address
- ✅ Graceful exit when connection is restored

#### Usage

**Default IP (customize in script):**
```bash
./phone_connection_monitor.sh
```

**Custom IP address:**
```bash
./phone_connection_monitor.sh 192.168.1.100
```

**Help:**
```bash
./phone_connection_monitor.sh --help
```

#### What it monitors

While disconnected, the script runs these diagnostic checks:
- System information
- Disk space usage
- Memory usage
- Network interfaces
- Running processes

#### Prerequisites

- ADB (Android Debug Bridge) installed and in PATH
- Android phone with USB debugging enabled
- Phone connected to same network (for wireless ADB)

## 📦 Installation

1. **Clone the repository:**
```bash
git clone https://github.com/yourusername/flutter-dev-scripts.git
cd flutter-dev-scripts
```

2. **Make scripts executable:**
```bash
chmod +x run_flutter_app.sh
chmod +x phone_connection_monitor.sh
```

3. **Install dependencies:**

For `run_flutter_app.sh`:
```bash
# macOS
brew install scrcpy

# Ensure Flutter is installed
flutter doctor
```

For `phone_connection_monitor.sh`:
```bash
# Ensure ADB is available
adb version
```

## 🔧 Configuration

### Flutter App Runner

The script automatically detects configuration from your environment. You can customize:

- **Chrome path**: Edit `chrome_paths` array in the script if needed
- **Project exclusions**: Modify the case statement in `select_flutter_project()` function
- **scrcpy settings**: Adjust `scrcpy` command parameters in `start_scrcpy()` function

### Phone Connection Monitor

- **Default IP**: Edit `DEFAULT_PHONE_IP` variable in the script
- **Port**: Modify `PHONE_PORT` variable (default: 5555)
- **Check interval**: Adjust `CHECK_INTERVAL` (default: 5 seconds)
- **Diagnostic scripts**: Customize `run_disconnected_scripts()` function

## 💡 Use Cases

### Flutter App Runner
- **Rapid prototyping**: Quickly test apps on multiple devices
- **Demo preparation**: Streamlined setup for presentations
- **Development workflow**: Integrated debugging with DevTools
- **CI/CD integration**: Automated testing on connected devices

### Phone Connection Monitor
- **Unstable connections**: Monitor flaky ADB connections
- **Development debugging**: Track when phone disconnects during development
- **Network diagnostics**: Run system checks while troubleshooting connectivity
- **Automated reconnection**: Hands-off ADB connection management

## 🛠️ Customization

Both scripts are designed to be easily customizable:

1. **Fork the repository**
2. **Modify scripts** according to your workflow
3. **Add your own diagnostic scripts** to the phone monitor
4. **Extend Flutter runner** with additional IDE integrations

## 📋 Requirements

- **macOS/Linux**: Bash shell environment
- **Flutter SDK**: For Flutter app runner
- **ADB**: For phone connection monitor
- **scrcpy** (optional): For Android screen mirroring
- **Chrome** (optional): For DevTools auto-opening

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Flutter team for the excellent development framework
- scrcpy developers for the amazing screen mirroring tool
- Android team for ADB debugging capabilities