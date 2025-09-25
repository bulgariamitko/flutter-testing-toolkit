#!/bin/bash

# Phone Connection Monitor Script
# Monitors connection to Android phone and runs scripts until connection is restored

# Default values
DEFAULT_PHONE_IP="192.168.10.183"
PHONE_PORT="5555"
CHECK_INTERVAL=5
SCRIPT_COUNTER=1

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to show usage
show_usage() {
    echo "Usage: $0 [PHONE_IP]"
    echo ""
    echo "Arguments:"
    echo "  PHONE_IP    IP address of the Android phone (default: $DEFAULT_PHONE_IP)"
    echo ""
    echo "Examples:"
    echo "  $0                    # Use default IP: $DEFAULT_PHONE_IP"
    echo "  $0 192.168.1.100      # Use custom IP: 192.168.1.100"
    echo ""
    echo "The script will monitor the phone connection and run various scripts"
    echo "until the phone is connected and visible in 'adb devices'."
}

# Parse command line arguments
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
    show_usage
    exit 0
fi

# Set phone IP (use argument or default)
PHONE_IP="${1:-$DEFAULT_PHONE_IP}"

# Validate IP format (basic validation)
if ! [[ $PHONE_IP =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
    echo -e "${RED}Error: Invalid IP address format: $PHONE_IP${NC}"
    echo "Please provide a valid IP address."
    show_usage
    exit 1
fi

# Function to check if phone is connected via ADB
check_adb_connection() {
    adb devices | grep -q "$PHONE_IP:$PHONE_PORT"
    return $?
}

# Function to check network connectivity to phone
check_network_connectivity() {
    ping -c 1 -W 1 "$PHONE_IP" > /dev/null 2>&1
    return $?
}

# Function to attempt ADB connection
attempt_adb_connect() {
    echo -e "${YELLOW}Attempting to connect to $PHONE_IP:$PHONE_PORT...${NC}"
    adb connect "$PHONE_IP:$PHONE_PORT" > /dev/null 2>&1
    sleep 2
}

# Function to run example scripts while disconnected
run_disconnected_scripts() {
    echo -e "${RED}Phone disconnected. Running script #$SCRIPT_COUNTER${NC}"

    case $((SCRIPT_COUNTER % 5)) in
        1)
            echo "→ Running system info check..."
            uname -a
            ;;
        2)
            echo "→ Checking disk space..."
            df -h | head -5
            ;;
        3)
            echo "→ Checking memory usage..."
            free -h 2>/dev/null || vm_stat | head -5
            ;;
        4)
            echo "→ Checking network interfaces..."
            if command -v ip >/dev/null 2>&1; then
                ip addr show | grep inet | head -3
            else
                ifconfig | grep inet | head -3
            fi
            ;;
        0)
            echo "→ Checking running processes..."
            ps aux | head -5
            ;;
    esac

    ((SCRIPT_COUNTER++))
    echo "----------------------------------------"
}

# Main monitoring loop
main() {
    echo -e "${BLUE}Starting phone connection monitor...${NC}"
    echo -e "Target phone IP: ${GREEN}$PHONE_IP${NC}"
    echo -e "Target port: ${GREEN}$PHONE_PORT${NC}"
    echo -e "Check interval: ${GREEN}${CHECK_INTERVAL}s${NC}"
    echo ""
    echo -e "${YELLOW}Press Ctrl+C to stop monitoring${NC}"
    echo "========================================"

    while true; do
        if check_adb_connection; then
            echo -e "${GREEN}✓ Phone connected via ADB!${NC}"
            echo "ADB devices output:"
            adb devices
            echo -e "${GREEN}Connection restored. Exiting monitor.${NC}"
            break
        else
            # Check if phone is reachable on network
            if check_network_connectivity; then
                echo -e "${YELLOW}Phone reachable on network ($PHONE_IP) but not connected via ADB${NC}"
                attempt_adb_connect
            else
                echo -e "${RED}Phone not reachable on network ($PHONE_IP)${NC}"
            fi

            # Run scripts while disconnected
            run_disconnected_scripts
        fi

        sleep $CHECK_INTERVAL
    done
}

# Handle Ctrl+C gracefully
trap 'echo -e "\n${YELLOW}Monitoring stopped by user${NC}"; exit 0' INT

# Run main function
main