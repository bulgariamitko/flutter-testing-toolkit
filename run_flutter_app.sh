#!/bin/bash

# Flutter App Runner Script - Simple Version
# Automatically selects app, device, starts scrcpy for Android, and launches DevTools
# Usage: ./run_flutter_app.sh [--debug] [--help]

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Function to print colored output
print_colored() {
    color=$1
    message=$2
    echo -e "${color}${message}${NC}"
}

# Default values
DEBUG_MODE=false
APP_SELECTION=""
DEVICE_SELECTION=""

# Parse command line arguments
show_help() {
    print_colored $GREEN "🚀 Flutter App Runner"
    print_colored $GREEN "===================="
    echo ""
    echo "Usage: $0 [OPTIONS] [APP_NUMBER] [DEVICE_NUMBER]"
    echo ""
    echo "OPTIONS:"
    echo "  --debug              Run Flutter app in debug mode"
    echo "  --help               Show this help message"
    echo "  --APP_NUM            Select app by number (e.g., --3)"
    echo "  --DEVICE_NUM         Select device by number (e.g., --1)"
    echo "  APP_NUM DEVICE_NUM   Select app and device by numbers (e.g., 3 1)"
    echo ""
    echo "Description:"
    echo "  This script automatically selects a Flutter project and device,"
    echo "  starts scrcpy for Android devices, and launches DevTools."
    echo ""
    echo "Examples:"
    echo "  $0                   # Interactive mode"
    echo "  $0 --debug           # Interactive mode with debug"
    echo "  $0 --3 --1           # App 3, Device 1"
    echo "  $0 3 1               # App 3, Device 1"
    echo "  $0 3 1 --debug       # App 3, Device 1, debug mode"
    echo ""
    exit 0
}

# Parse arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --debug)
            DEBUG_MODE=true
            shift
            ;;
        --help)
            show_help
            ;;
        --[0-9]*)
            if [[ -z "$APP_SELECTION" ]]; then
                APP_SELECTION=${1#--}
            elif [[ -z "$DEVICE_SELECTION" ]]; then
                DEVICE_SELECTION=${1#--}
            else
                print_colored $RED "Too many number arguments"
                exit 1
            fi
            shift
            ;;
        [0-9]*)
            if [[ -z "$APP_SELECTION" ]]; then
                APP_SELECTION=$1
            elif [[ -z "$DEVICE_SELECTION" ]]; then
                DEVICE_SELECTION=$1
            else
                print_colored $RED "Too many number arguments"
                exit 1
            fi
            shift
            ;;
        *)
            print_colored $RED "Unknown option: $1"
            print_colored $YELLOW "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to cleanup on exit
cleanup() {
    print_colored $YELLOW "Cleaning up..."
    
    # Kill scrcpy if it was started
    if [ -f /tmp/scrcpy_pid ]; then
        scrcpy_pid=$(cat /tmp/scrcpy_pid)
        if ps -p $scrcpy_pid > /dev/null 2>&1; then
            kill $scrcpy_pid 2>/dev/null || true
            print_colored $GREEN "Stopped scrcpy"
        fi
        rm -f /tmp/scrcpy_pid
    fi
}

# Set up cleanup trap
trap cleanup EXIT INT TERM

# Function to select Flutter project
select_flutter_project() {
    # If APP_SELECTION is provided, use it directly
    if [[ -n "$APP_SELECTION" ]]; then
        temp_list="/tmp/flutter_projects_$$"
        > "$temp_list"  # Clear temp file
        counter=1

        # Build the project list same as before
        while IFS= read -r -d '' pubspec_file; do
            project_dir=$(dirname "$pubspec_file")

            # Check if it's a Flutter project
            if grep -q "flutter:" "$pubspec_file" 2>/dev/null; then
                basename_dir=$(basename "$project_dir")
                lowercase_dir=$(echo "$basename_dir" | tr '[:upper:]' '[:lower:]')

                # Skip common non-project directories
                case "$lowercase_dir" in
                    keys|.*|build|.git|.vscode|.idea|node_modules|temp|tmp|cache|logs)
                        ;;
                    *)
                        echo "$counter:$basename_dir:$project_dir" >> "$temp_list"
                        counter=$((counter + 1))
                        ;;
                esac
            fi
        done < <(find "$SCRIPT_DIR" -name "pubspec.yaml" -type f -print0 2>/dev/null)

        if [ $counter -eq 1 ]; then
            printf "${RED}No Flutter projects found in $SCRIPT_DIR${NC}\n" >&2
            rm -f "$temp_list"
            exit 1
        fi

        max_choice=$((counter - 1))

        # Validate the selection
        if [[ "$APP_SELECTION" =~ ^[0-9]+$ ]] && [ "$APP_SELECTION" -ge 1 ] && [ "$APP_SELECTION" -le $max_choice ]; then
            selected_line=$(grep "^$APP_SELECTION:" "$temp_list")
            selected_project_path=$(echo "$selected_line" | cut -d: -f3)
            rm -f "$temp_list"
            echo "$selected_project_path"
        else
            printf "${RED}Invalid app selection: $APP_SELECTION. Valid range: 1-$max_choice${NC}\n" >&2
            rm -f "$temp_list"
            exit 1
        fi
        return
    fi

    # Interactive mode
    printf "${BLUE}Available Flutter projects:${NC}\n" >&2

    # Create numbered list
    counter=1
    temp_list="/tmp/flutter_projects_$$"
    > "$temp_list"  # Clear temp file

    # Use find to dynamically search for all Flutter projects in current directory and subdirectories
    while IFS= read -r -d '' pubspec_file; do
        project_dir=$(dirname "$pubspec_file")

        # Check if it's a Flutter project
        if grep -q "flutter:" "$pubspec_file" 2>/dev/null; then
            basename_dir=$(basename "$project_dir")
            lowercase_dir=$(echo "$basename_dir" | tr '[:upper:]' '[:lower:]')

            # Skip common non-project directories
            case "$lowercase_dir" in
                keys|.*|build|.git|.vscode|.idea|node_modules|temp|tmp|cache|logs)
                    ;;
                *)
                    # Get relative path from script directory for display
                    relative_path=${project_dir#$SCRIPT_DIR/}
                    display_name="$basename_dir"
                    if [[ "$relative_path" != "$basename_dir" ]]; then
                        display_name="$relative_path"
                    fi

                    printf "  %d) %s\n" "$counter" "$display_name" >&2
                    echo "$counter:$basename_dir:$project_dir" >> "$temp_list"
                    counter=$((counter + 1))
                    ;;
            esac
        fi
    done < <(find "$SCRIPT_DIR" -name "pubspec.yaml" -type f -print0 2>/dev/null)

    if [ $counter -eq 1 ]; then
        printf "${RED}No Flutter projects found in $SCRIPT_DIR${NC}\n" >&2
        rm -f "$temp_list"
        exit 1
    fi

    max_choice=$((counter - 1))

    while true; do
        printf "Select project (1-$max_choice): " >&2
        read choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le $max_choice ]; then
            # Extract project info from temp file (format: counter:basename:full_path)
            selected_line=$(grep "^$choice:" "$temp_list")
            selected_project=$(echo "$selected_line" | cut -d: -f2)
            selected_project_path=$(echo "$selected_line" | cut -d: -f3)
            rm -f "$temp_list"
            break
        else
            printf "${RED}Invalid selection. Please choose 1-$max_choice${NC}\n" >&2
        fi
    done

    echo "$selected_project_path"
}

# Function to get available devices
get_devices() {
    flutter devices 2>/dev/null | grep -E "^[a-zA-Z0-9]" | grep -v "No devices found" | grep -v "^$"
}

# Function to select device
select_device() {
    # If DEVICE_SELECTION is provided, use it directly
    if [[ -n "$DEVICE_SELECTION" ]]; then
        if [[ -z "$APP_SELECTION" ]]; then
            printf "${BLUE}Getting available devices...${NC}\n" >&2
        fi

        # Get flutter devices output and parse it
        devices_raw=$(flutter devices 2>/dev/null)

        # Extract only the device lines (ones with bullet points)
        devices_output=$(echo "$devices_raw" | grep " • " | grep -v "No devices found")

        if [ -z "$devices_output" ]; then
            printf "${RED}No devices found. Please connect a device or start an emulator.${NC}\n" >&2
            exit 1
        fi

        # Parse devices and create numbered list
        temp_devices="/tmp/flutter_devices_$$"
        > "$temp_devices"  # Clear temp file

        # Parse devices with proper counter incrementing
        counter=1
        while IFS= read -r line; do
            if [[ "$line" == *" • "* ]]; then
                # Parse the line format: "Name (type) • device_id • platform • description"
                # Extract device name (everything before first •)
                device_name=$(echo "$line" | awk -F' • ' '{print $1}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
                # Extract device_id (second field)
                device_id=$(echo "$line" | awk -F' • ' '{print $2}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
                # Extract platform (third field)
                platform_info=$(echo "$line" | awk -F' • ' '{print $3}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')

                echo "$counter:$device_id:$device_name:$platform_info" >> "$temp_devices"
                counter=$((counter + 1))
            fi
        done <<< "$devices_output"

        # Count actual entries in temp file
        actual_count=$(wc -l < "$temp_devices" 2>/dev/null || echo "0")

        if [ "$actual_count" -eq 0 ]; then
            printf "${RED}No valid devices found.${NC}\n" >&2
            rm -f "$temp_devices"
            exit 1
        fi

        # Validate the selection
        if [[ "$DEVICE_SELECTION" =~ ^[0-9]+$ ]] && [ "$DEVICE_SELECTION" -ge 1 ] && [ "$DEVICE_SELECTION" -le "$actual_count" ]; then
            # Extract device info from temp file
            device_line=$(sed -n "${DEVICE_SELECTION}p" "$temp_devices")
            # The format is: counter:device_id:device_name:platform
            device_id=$(echo "$device_line" | cut -d: -f2)
            device_name=$(echo "$device_line" | cut -d: -f3)
            device_platform=$(echo "$device_line" | cut -d: -f4)

            # Handle the case where device_id contains colons (IP:port)
            # If device_id has a colon, we need to reconstruct properly
            if [[ "$device_id" == *"192.168"* ]] && [[ "$device_line" == *":5555:"* ]]; then
                # Format: 1:192.168.10.183:5555:M2103K19PG (mobile):android-arm64
                device_id=$(echo "$device_line" | cut -d: -f2-3)  # Get 192.168.10.183:5555
                device_name=$(echo "$device_line" | cut -d: -f4)    # Get M2103K19PG (mobile)
                device_platform=$(echo "$device_line" | cut -d: -f5) # Get android-arm64
            fi
            rm -f "$temp_devices"
            echo "$device_id|$device_name|$device_platform"
        else
            printf "${RED}Invalid device selection: $DEVICE_SELECTION. Valid range: 1-$actual_count${NC}\n" >&2
            rm -f "$temp_devices"
            exit 1
        fi
        return
    fi

    # Interactive mode
    printf "${BLUE}Getting available devices...${NC}\n" >&2

    # Get flutter devices output and parse it
    devices_raw=$(flutter devices 2>/dev/null)

    # Extract only the device lines (ones with bullet points)
    devices_output=$(echo "$devices_raw" | grep " • " | grep -v "No devices found")

    if [ -z "$devices_output" ]; then
        printf "${RED}No devices found. Please connect a device or start an emulator.${NC}\n" >&2
        exit 1
    fi

    printf "${BLUE}Available devices:${NC}\n" >&2

    # Parse devices and create numbered list
    temp_devices="/tmp/flutter_devices_$$"
    > "$temp_devices"  # Clear temp file

    # Parse devices with proper counter incrementing
    counter=1
    while IFS= read -r line; do
        if [[ "$line" == *" • "* ]]; then
            # Parse the line format: "Name (type) • device_id • platform • description"
            # Extract device name (everything before first •)
            device_name=$(echo "$line" | awk -F' • ' '{print $1}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
            # Extract device_id (second field)
            device_id=$(echo "$line" | awk -F' • ' '{print $2}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')
            # Extract platform (third field)
            platform_info=$(echo "$line" | awk -F' • ' '{print $3}' | sed 's/^[[:space:]]*//' | sed 's/[[:space:]]*$//')

            printf "  %d) %s (%s)\n" "$counter" "$device_name" "$platform_info" >&2
            echo "$counter:$device_id:$device_name:$platform_info" >> "$temp_devices"
            counter=$((counter + 1))
        fi
    done <<< "$devices_output"

    # Count actual entries in temp file
    actual_count=$(wc -l < "$temp_devices" 2>/dev/null || echo "0")

    if [ "$actual_count" -eq 0 ]; then
        printf "${RED}No valid devices found.${NC}\n" >&2
        rm -f "$temp_devices"
        exit 1
    fi

    while true; do
        printf "Select device (1-%d): " "$actual_count" >&2
        read choice
        if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le "$actual_count" ]; then
            # Extract device info from temp file
            device_line=$(sed -n "${choice}p" "$temp_devices")
            # The format is: counter:device_id:device_name:platform
            device_id=$(echo "$device_line" | cut -d: -f2)
            device_name=$(echo "$device_line" | cut -d: -f3)
            device_platform=$(echo "$device_line" | cut -d: -f4)

            # Handle the case where device_id contains colons (IP:port)
            # If device_id has a colon, we need to reconstruct properly
            if [[ "$device_id" == *"192.168"* ]] && [[ "$device_line" == *":5555:"* ]]; then
                # Format: 1:192.168.10.183:5555:M2103K19PG (mobile):android-arm64
                device_id=$(echo "$device_line" | cut -d: -f2-3)  # Get 192.168.10.183:5555
                device_name=$(echo "$device_line" | cut -d: -f4)    # Get M2103K19PG (mobile)
                device_platform=$(echo "$device_line" | cut -d: -f5) # Get android-arm64
            fi
            rm -f "$temp_devices"
            break
        else
            printf "${RED}Invalid selection. Please choose 1-$actual_count${NC}\n" >&2
        fi
    done

    echo "$device_id|$device_name|$device_platform"
}

# Function to start scrcpy for Android
start_scrcpy() {
    device_id=$1
    
    if ! command_exists scrcpy; then
        print_colored $YELLOW "scrcpy not found. Install with: brew install scrcpy"
        return
    fi
    
    print_colored $BLUE "Starting scrcpy for Android device mirroring..."
    
    # Start scrcpy in background
    scrcpy --serial="$device_id" --window-title="Flutter App Mirror" > /dev/null 2>&1 &
    scrcpy_pid=$!
    
    print_colored $GREEN "scrcpy started (PID: $scrcpy_pid)"
    echo $scrcpy_pid > /tmp/scrcpy_pid
}

# Function to monitor flutter output and open DevTools
monitor_and_open_devtools() {
    # Monitor flutter run output for DevTools URL
    while read -r line; do
        echo "$line"  # Pass through the output
        
        # Look for DevTools URL in the output
        if [[ "$line" == *"Flutter DevTools debugger and profiler"* ]] && [[ "$line" == *"http://"* ]]; then
            devtools_url=$(echo "$line" | grep -o 'http://[^[:space:]]*')
            if [ -n "$devtools_url" ]; then
                (sleep 3 && open_devtools_url "$devtools_url") &
            fi
        elif [[ "$line" == *"devtools"* ]] && [[ "$line" == *"http://127.0.0.1:"* ]]; then
            devtools_url=$(echo "$line" | grep -o 'http://127\.0\.0\.1:[0-9]*[^[:space:]]*')
            if [ -n "$devtools_url" ]; then
                (sleep 3 && open_devtools_url "$devtools_url") &
            fi
        fi
    done
}

# Function to open DevTools URL in Chrome
open_devtools_url() {
    devtools_url=$1
    print_colored $GREEN "🛠️  Opening Flutter DevTools: $devtools_url"
    
    # Try different Chrome paths
    chrome_paths=(
        "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
        "/Applications/Chrome.app/Contents/MacOS/Chrome"
        "google-chrome"
        "chrome"
    )
    
    chrome_found=false
    for chrome_path in "${chrome_paths[@]}"; do
        if command_exists "$chrome_path" || [ -f "$chrome_path" ]; then
            "$chrome_path" --new-tab "$devtools_url" > /dev/null 2>&1 &
            chrome_found=true
            break
        fi
    done
    
    if [ "$chrome_found" = false ]; then
        print_colored $YELLOW "Chrome not found. Opening DevTools URL in default browser..."
        open "$devtools_url" 2>/dev/null || {
            print_colored $YELLOW "Could not open browser automatically."
            print_colored $BLUE "Please open this URL manually: $devtools_url"
        }
    fi
}

# Main script execution
main() {
    print_colored $GREEN "🚀 Flutter App Runner"
    print_colored $GREEN "===================="
    
    # Check if Flutter is installed
    if ! command_exists flutter; then
        print_colored $RED "Flutter is not installed or not in PATH"
        exit 1
    fi
    
    # Select Flutter project
    print_colored $BLUE "\n📱 Step 1: Select Flutter Project"
    project_dir=$(select_flutter_project)
    selected_project=$(basename "$project_dir")
    
    print_colored $GREEN "Selected project: $selected_project"
    print_colored $BLUE "Project directory: $project_dir"
    
    # Change to project directory
    cd "$project_dir"
    
    # Select device
    print_colored $BLUE "\n📲 Step 2: Select Target Device"
    device_info=$(select_device)
    IFS='|' read -r device_id device_name device_platform <<< "$device_info"
    
    print_colored $GREEN "Selected device: $device_name ($device_platform)"
    
    # Start scrcpy for Android devices
    if [[ "$device_platform" == *"android"* ]] && [[ "$device_id" != *"emulator"* ]]; then
        print_colored $BLUE "\n🖥️  Step 3: Starting Android Screen Mirroring"
        start_scrcpy "$device_id"
        sleep 2
    else
        print_colored $YELLOW "Skipping scrcpy (not a physical Android device or emulator)"
    fi
    
    # Prepare flutter command
    if [ "$DEBUG_MODE" = true ]; then
        flutter_cmd="flutter run --debug -d $device_id"
        run_mode="debug mode"
    else
        flutter_cmd="flutter run -d $device_id"
        run_mode="default mode"
    fi
    
    # Run Flutter app
    print_colored $BLUE "\n🏃 Step 4: Running Flutter App"
    print_colored $BLUE "Command: $flutter_cmd"
    print_colored $BLUE "Mode: $run_mode"
    
    print_colored $GREEN "\n✅ Setup Complete!"
    print_colored $BLUE "App: $selected_project"
    print_colored $BLUE "Device: $device_name"
    if [ -f /tmp/scrcpy_pid ]; then
        print_colored $BLUE "Screen mirroring: Active"
    fi
    
    print_colored $YELLOW "\nStarting app... DevTools will open automatically when available"
    print_colored $YELLOW "Press Ctrl+C to stop everything and cleanup\n"
    
    # Run flutter app with output monitoring for DevTools URL
    eval "$flutter_cmd" | monitor_and_open_devtools
}

# Run the main function
main "$@"