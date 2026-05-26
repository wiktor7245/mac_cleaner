#!/bin/bash

# Enhanced macOS System Data Cleanup Script
# This script specifically targets System Data and other large space consumers

# ---------------------------------------
# 🌈 Colors
# ---------------------------------------
BLUE='\033[1;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
RESET='\033[0m'

# ---------------------------------------
# 📊 Utility Functions
# ---------------------------------------
print_color() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${RESET}"
}

get_free_space() {
    df -h / | tail -1 | awk '{print $4}'
}

calculate_space_diff() {
    local start=$1
    local end=$2
    
    # Extract numeric values from strings like "100G" or "50M"
    local start_num=$(echo "$start" | sed 's/[^0-9.]//g')
    local start_unit=$(echo "$start" | sed 's/[0-9.]//g')
    local end_num=$(echo "$end" | sed 's/[^0-9.]//g')
    local end_unit=$(echo "$end" | sed 's/[0-9.]//g')
    
    # Convert to GB for calculation
    local start_gb=$start_num
    local end_gb=$end_num
    
    case $start_unit in
        "M") start_gb=$(echo "scale=2; $start_num / 1024" | bc) ;;
        "K") start_gb=$(echo "scale=2; $start_num / 1048576" | bc) ;;
        "T") start_gb=$(echo "scale=2; $start_num * 1024" | bc) ;;
    esac
    
    case $end_unit in
        "M") end_gb=$(echo "scale=2; $end_num / 1024" | bc) ;;
        "K") end_gb=$(echo "scale=2; $end_num / 1048576" | bc) ;;
        "T") end_gb=$(echo "scale=2; $end_num * 1024" | bc) ;;
    esac
    
    local diff=$(echo "scale=2; $end_gb - $start_gb" | bc)
    echo "$diff GB"
}

delete_path() {
    local path="$1"
    if [ -e "$path" ]; then
        local size=$(du -sh "$path" 2>/dev/null | cut -f1)
        print_color "$GREEN" "Deleting: $path (Size: $size)"
        rm -rf "$path" 2>/dev/null || {
            print_color "$YELLOW" "Attempting with sudo for: $path"
            sudo rm -rf "$path" 2>/dev/null || print_color "$RED" "Failed to delete: $path"
        }
        return 0
    else
        print_color "$RED" "Not found: $path"
        return 1
    fi
}

confirm() {
    local message="$1"
    local default="${2:-n}"  # Default to 'n' unless specified
    
    if [[ "$default" == "y" ]]; then
        local prompt="[Y/n]"
    else
        local prompt="[y/N]"
    fi
    
    read -p "$message $prompt " -n 1 -r
    echo
    
    if [[ $REPLY =~ ^[Yy]$ ]] || ( [[ -z $REPLY ]] && [[ "$default" == "y" ]] ); then
        return 0
    else
        return 1
    fi
}

# Check if running with sudo
if [[ $EUID -eq 0 ]]; then
    print_color "$RED" "This script should not be run with sudo directly."
    print_color "$YELLOW" "The script will request sudo permissions only when needed."
    exit 1
fi

# ---------------------------------------
# 🚀 Main Script
# ---------------------------------------
print_color "$BLUE" "Starting enhanced macOS System Data cleanup..."
start_space=$(get_free_space)
print_color "$BLUE" "Free space before cleanup: $start_space"

# Set the project directory
RPROJECTS="$HOME/rst"
print_color "$BLUE" "Cleaning inside: $RPROJECTS"

# ---------------------------------------
# 🔍 Diagnostics: Top large folders
# ---------------------------------------
print_color "$BLUE" "→ Top 20 largest folders in home directory"
du -sh ~/* 2>/dev/null | sort -hr | head -n 20

# ---------------------------------------
# 🗑️ Time Machine Snapshots (major contributor to System Data)
# ---------------------------------------
print_color "$BLUE" "→ Managing Time Machine Snapshots"
if confirm "Do you want to delete all Time Machine local snapshots? This can free significant space but removes local backup history." "n"; then
    # Fix for Time Machine snapshot deletion
    for snapshot in $(tmutil listlocalsnapshotsforvolume / 2>/dev/null | grep -E "com\.apple\.TimeMachine\.[0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{6}"); do
        print_color "$GREEN" "Deleting snapshot: $snapshot"
        sudo tmutil deletelocalsnapshots $snapshot
    done
fi

# ---------------------------------------
# 📱 iOS Device Support and Simulators
# ---------------------------------------
print_color "$BLUE" "→ iOS Device Support and Simulators"
if confirm "Remove old iOS device support files? This removes support for older iOS versions." "n"; then
    delete_path "$HOME/Library/Developer/Xcode/iOS DeviceSupport"
fi

# Enhanced iOS Simulator cleanup
print_color "$BLUE" "→ Enhanced iOS Simulator cleanup"
delete_path "$HOME/Library/Developer/CoreSimulator/Caches"
delete_path "$HOME/Library/Caches/com.apple.dt.DeviceKit"
delete_path "$HOME/Library/Developer/XCPGDevices"

# Remove unavailable simulators
xcrun simctl delete unavailable

# Remove all simulators if confirmed
if confirm "Remove all iOS simulators? This will require re-downloading them when needed." "n"; then
    sudo rm -rf ~/Library/Developer/CoreSimulator/Devices/*
fi

# ---------------------------------------
# 🔹 node_modules and lock files
# ---------------------------------------
print_color "$BLUE" "→ node_modules, yarn.lock, package-lock.json"
find "$RPROJECTS" -type d -name "node_modules" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;
find "$RPROJECTS" -type f \( -name "yarn.lock" -o -name "package-lock.json" \) -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; rm -f "$0"' {} \;

# ---------------------------------------
# 🔹 Global caches
# ---------------------------------------
print_color "$BLUE" "→ Global caches (npm, yarn, Expo, Metro, Watchman)"
delete_path "$HOME/.npm"
delete_path "$HOME/Library/Caches/Yarn"
delete_path "$HOME/Library/Caches/npm"
delete_path "$HOME/.expo"
delete_path "$HOME/.expo-shared"
delete_path "$HOME/Library/Logs/Expo"
delete_path "$HOME/Library/Application Support/Expo"
delete_path "$HOME/.metro-cache"
delete_path "$HOME/Library/Caches/com.facebook.Watchman"

# Additional caches
delete_path "$HOME/.cache"
delete_path "$HOME/Library/Caches/Homebrew"
delete_path "$HOME/Library/Caches/com.apple.amp.itunesstored"
delete_path "$HOME/Library/Caches/com.apple.iconservices.store"

# ---------------------------------------
# 🔹 Android build & gradle cleanup
# ---------------------------------------
print_color "$BLUE" "→ Android build folders & global gradle caches"
delete_path "$HOME/.gradle/caches"
delete_path "$HOME/.android/build-cache"
find "$RPROJECTS" -type d \( -name "build" -o -name ".gradle" \) -path "*/android/*" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;

# ---------------------------------------
# 🔹 iOS (Xcode) cleanup
# ---------------------------------------
print_color "$BLUE" "→ iOS/Xcode build and cache folders"
delete_path "$HOME/Library/Developer/Xcode/DerivedData"
delete_path "$HOME/Library/Developer/Xcode/Archives"
delete_path "$HOME/Library/Developer/Xcode/Products"
delete_path "$HOME/Library/Caches/com.apple.dt.Xcode"
find "$RPROJECTS" -type d -name "build" -path "*/ios/*" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;

# ---------------------------------------
# 🔹 Fastlane cleanup
# ---------------------------------------
if command -v fastlane &> /dev/null; then
    print_color "$BLUE" "→ Running Fastlane cleanup (reset_simulators & clear_derived_data)"
    fastlane snapshot reset_simulators --force
else
    print_color "$RED" "Fastlane not installed. Skipping."
fi

# ---------------------------------------
# 🔹 VSCode cache cleanup
# ---------------------------------------
print_color "$BLUE" "→ VSCode cache cleanup (safe)"
delete_path "$HOME/Library/Application Support/Code/Cache"
delete_path "$HOME/Library/Application Support/Code/CachedData"
delete_path "$HOME/Library/Application Support/Code/Code Cache"

# ---------------------------------------
# 🔹 System logs & diagnostics
# ---------------------------------------
print_color "$BLUE" "→ Removing system diagnostic reports & logs"
sudo rm -rf /Library/Logs/DiagnosticReports/*
rm -rf ~/Library/Logs/DiagnosticReports/*
rm -rf ~/Library/Logs/CoreSimulator/*
rm -rf ~/Library/Logs/com.apple.dt.Xcode/*

# Additional system logs
delete_path "$HOME/Library/Logs"
sudo rm -rf /var/log/*

# ---------------------------------------
# 🔹 Docker cleanup
# ---------------------------------------
print_color "$BLUE" "→ Cleaning up Docker caches and unused data"
if command -v docker &> /dev/null; then
    docker system prune -af --volumes
else
    print_color "$RED" "Docker not installed. Skipping."
fi

# ---------------------------------------
# 🔹 macOS temporary files
# ---------------------------------------
print_color "$BLUE" "→ Cleaning macOS temporary files"
# More targeted approach to temporary files
sudo find /private/var/folders -name "Caches" -type d -exec rm -rf {} + 2>/dev/null || true
sudo find /private/var/folders -name "Tmp" -type d -exec rm -rf {} + 2>/dev/null || true
sudo find /private/var/folders -name "TemporaryItems" -type d -exec rm -rf {} + 2>/dev/null || true

# Clean user temp directory
delete_path "$HOME/tmp"

# ---------------------------------------
# 🔹 Homebrew cleanup (without sudo)
# ---------------------------------------
print_color "$BLUE" "→ Cleaning old Homebrew packages"
if command -v brew &> /dev/null; then
    # Run brew commands without sudo
    brew cleanup -s
    rm -rf "$(brew --cache)"
    
    # Remove unused brew packages
    if confirm "Remove unused Homebrew packages?" "n"; then
        brew autoremove
    fi
else
    print_color "$RED" "Homebrew not installed. Skipping."
fi

# ---------------------------------------
# 🔹 Bluetooth cache
# ---------------------------------------
print_color "$BLUE" "→ Cleaning Bluetooth cache"
sudo rm -f /Library/Preferences/com.apple.Bluetooth.plist
sudo rm -f ~/Library/Preferences/com.apple.Bluetooth.plist

# ---------------------------------------
# 🔹 Empty Trash
# ---------------------------------------
print_color "$BLUE" "→ Emptying macOS Trash"
delete_path "$HOME/.Trash"

# ---------------------------------------
# 🔹 Application cleanup
# ---------------------------------------
print_color "$BLUE" "→ Application cleanup"
if confirm "Scan for large applications that might be unused?" "n"; then
    print_color "$BLUE" "Top 20 largest applications:"
    du -sh /Applications/* 2>/dev/null | sort -hr | head -n 20
fi

# ---------------------------------------
# 🔹 System storage optimization
# ---------------------------------------
print_color "$BLUE" "→ Running macOS storage optimization"
if confirm "Run macOS storage optimization? This may take some time." "n"; then
    # Optimize storage
    # Fix for localThin command
    if command -v tmutil &> /dev/null; then
        sudo tmutil thinlocalsnapshots / 10000000000 4
    fi
    
    # Clear QuickLook cache
    sudo find /private/var/folders -name "com.apple.QuickLook.thumbnailcache" -type d -exec rm -rf {} + 2>/dev/null || true
    
    # Clear font cache (if supported)
    if [[ $(sw_vers -productVersion | cut -d. -f1) -lt 14 ]]; then
        sudo atsutil databases -remove
        atsutil server -shutdown
        atsutil server -ping
    fi
fi

# ---------------------------------------
# 🔹 System Data specific cleanup
# ---------------------------------------
print_color "$BLUE" "→ System Data specific cleanup"

# Clear swap files
if confirm "Clear system swap files? This may improve performance if you have sufficient RAM." "n"; then
    sudo rm -rf /private/var/vm/swapfile*
fi

# Clear system cache files
print_color "$BLUE" "→ Clearing system cache files"
sudo rm -rf /System/Library/Caches/*
sudo rm -rf /Library/Caches/*

# Clear asset cache
print_color "$BLUE" "→ Clearing asset cache"
sudo rm -rf /Library/Application Support/com.apple.sharedfilelist/com.apple.LSSharedFileList.ApplicationRecentDocuments/*

# Clear photo caches
print_color "$BLUE" "→ Clearing photo caches"
delete_path "$HOME/Library/Containers/com.apple.photostream-agent/Data/Library/Application Support/com.apple.photostream-agent/Uploads"

# Clear iTunes backup files
print_color "$BLUE" "→ Clearing iTunes backup files"
delete_path "$HOME/Library/Application Support/MobileSync/Backup"

# Clear iOS backup files
print_color "$BLUE" "→ Clearing iOS backup files"
delete_path "$HOME/Library/Application Support/iPhone Simulator"

# Clear voice data
print_color "$BLUE" "→ Clearing voice data"
delete_path "$HOME/Library/Speech"
delete_path "$HOME/Library/LanguageModeling"

# Clear auto-save files
print_color "$BLUE" "→ Clearing auto-save files"
delete_path "$HOME/Library/Autosave Information"

# ---------------------------------------
# 🔹 System updates (optional)
# ---------------------------------------
print_color "$BLUE" "→ Checking for macOS updates"
softwareupdate -l
if confirm "Install available macOS updates? This may require a restart." "n"; then
    sudo softwareupdate -i -a
fi

# ---------------------------------------
# 🔹 Summary
# ---------------------------------------
print_color "$BLUE" "Cleanup complete."
end_space=$(get_free_space)
print_color "$BLUE" "Free space after cleanup: $end_space"

space_diff=$(calculate_space_diff "$start_space" "$end_space")
print_color "$GREEN" "Space freed: $space_diff"

# Additional recommendations
print_color "$YELLOW" "Additional recommendations:"
print_color "$YELLOW" "1. Consider using 'About This Mac > Storage > Manage' for additional cleanup options"
print_color "$YELLOW" "2. Large files in iCloud Drive may still be taking up space on your Mac"
print_color "$YELLOW" "3. Consider moving large media files to external storage"
print_color "$YELLOW" "4. Regularly run this script to keep system data in check"
print_color "$YELLOW" "5. For persistent System Data issues, consider creating a new user account and migrating data"
