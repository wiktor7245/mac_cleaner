#!/bin/bash

# ---------------------------------------
# 🌈 Colors
# ---------------------------------------
BLUE='\033[1;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${BLUE}Starting full macOS developer cleanup...${RESET}"
start_space=$(df -h / | tail -1 | awk '{print $4}')
echo -e "${BLUE}Free space before cleanup: $start_space${RESET}"

delete_path() {
  local path="$1"
  if [ -e "$path" ]; then
    echo -e "${GREEN}Deleting: $path${RESET}"
    du -sh "$path" 2>/dev/null
    rm -rf "$path"
  else
    echo -e "${RED}Not found: $path${RESET}"
  fi
}

RPROJECTS="$HOME/rst"
echo -e "${BLUE}Cleaning only inside: $RPROJECTS${RESET}"

# ---------------------------------------
# 🔍 Diagnostics: Top large folders
# ---------------------------------------
echo -e "${BLUE}→ Top 20 largest folders in home directory${RESET}"
du -sh ~/* 2>/dev/null | sort -hr | head -n 20

# ---------------------------------------
# 🔹 node_modules and lock files
# ---------------------------------------
echo -e "${BLUE}→ node_modules, yarn.lock, package-lock.json${RESET}"
find "$RPROJECTS" -type d -name "node_modules" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;
find "$RPROJECTS" -type f \( -name "yarn.lock" -o -name "package-lock.json" \) -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; rm -f "$0"' {} \;

# ---------------------------------------
# 🔹 Global caches
# ---------------------------------------
echo -e "${BLUE}→ Global caches (npm, yarn, Expo, Metro, Watchman)${RESET}"
delete_path "$HOME/.npm"
delete_path "$HOME/Library/Caches/Yarn"
delete_path "$HOME/Library/Caches/npm"
delete_path "$HOME/.expo"
delete_path "$HOME/.expo-shared"
delete_path "$HOME/Library/Logs/Expo"
delete_path "$HOME/Library/Application Support/Expo"
delete_path "$HOME/.metro-cache"
delete_path "$HOME/Library/Caches/com.facebook.Watchman"

# ---------------------------------------
# 🔹 Android build & gradle cleanup
# ---------------------------------------
echo -e "${BLUE}→ Android build folders & global gradle caches${RESET}"
delete_path "$HOME/.gradle/caches"
delete_path "$HOME/.android/build-cache"
find "$RPROJECTS" -type d \( -name "build" -o -name ".gradle" \) -path "*/android/*" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;

echo -e "${BLUE}→ Cleaning unused Android SDK system images${RESET}"
AVD_DIR="$HOME/.android/avd"
IMG_DIR="$HOME/Library/Android/sdk/system-images"
if [ -d "$IMG_DIR" ]; then
  for image in "$IMG_DIR"/*; do
    name=$(basename "$image")
    if ! grep -q "$name" <<< "$(ls "$AVD_DIR" 2>/dev/null)"; then
      echo -e "${GREEN}Unused Android image found: $image${RESET}"
      read -p "Delete it? (y/N): " yn
      [[ "$yn" =~ ^[Yy]$ ]] && rm -rf "$image" && echo "Deleted $image"
    fi
  done
fi

# ---------------------------------------
# 🔹 iOS (Xcode) cleanup
# ---------------------------------------
echo -e "${BLUE}→ iOS/Xcode build and cache folders${RESET}"
delete_path "$HOME/Library/Developer/Xcode/DerivedData"
delete_path "$HOME/Library/Developer/Xcode/Archives"
delete_path "$HOME/Library/Developer/Xcode/Products"
delete_path "$HOME/Library/Caches/com.apple.dt.Xcode"
find "$RPROJECTS" -type d -name "build" -path "*/ios/*" -prune -exec bash -c 'echo -e "\033[0;32mDeleting: $0\033[0m"; du -sh "$0"; rm -rf "$0"' {} \;

# ---------------------------------------
# 🔹 iOS Simulator cleanup
# ---------------------------------------
echo -e "${BLUE}→ iOS Simulator cache and device cleanup${RESET}"
delete_path "$HOME/Library/Developer/CoreSimulator/Caches"
delete_path "$HOME/Library/Caches/com.apple.dt.DeviceKit"
delete_path "$HOME/Library/Developer/XCPGDevices"
xcrun simctl delete unavailable

echo -e "${BLUE}→ Removing old iOS device runtimes${RESET}"
sudo rm -rf ~/Library/Developer/CoreSimulator/Devices/*
sudo rm -rf ~/Library/Developer/Xcode/iOS\ DeviceSupport/*
sudo rm -rf ~/Library/Developer/Xcode/Archives/*
sudo rm -rf ~/Library/Developer/Xcode/Products/*
sudo rm -rf ~/Library/Developer/Xcode/DerivedData/*

# ---------------------------------------
# 🔹 Fastlane cleanup
# ---------------------------------------
if command -v fastlane &> /dev/null; then
  echo -e "${BLUE}→ Running Fastlane cleanup (reset_simulators & clear_derived_data)${RESET}"
  fastlane snapshot reset_simulators --force
else
  echo -e "${RED}Fastlane not installed. Skipping.${RESET}"
fi

# ---------------------------------------
# 🔹 VSCode cache cleanup
# ---------------------------------------
echo -e "${BLUE}→ VSCode cache cleanup (safe)${RESET}"
delete_path "$HOME/Library/Application Support/Code/Cache"
delete_path "$HOME/Library/Application Support/Code/CachedData"
delete_path "$HOME/Library/Application Support/Code/Code Cache"

# ---------------------------------------
# 🔹 System logs & diagnostics
# ---------------------------------------
echo -e "${BLUE}→ Removing system diagnostic reports & logs${RESET}"
sudo rm -rf /Library/Logs/DiagnosticReports/*
rm -rf ~/Library/Logs/DiagnosticReports/*
rm -rf ~/Library/Logs/CoreSimulator/*
rm -rf ~/Library/Logs/com.apple.dt.Xcode/*

# ---------------------------------------
# 🔹 Docker cleanup
# ---------------------------------------
echo -e "${BLUE}→ Cleaning up Docker caches and unused data${RESET}"
if command -v docker &> /dev/null; then
  docker system prune -af --volumes
else
  echo -e "${RED}Docker not installed. Skipping.${RESET}"
fi

# ---------------------------------------
# 🔹 macOS temporary files
# ---------------------------------------
echo -e "${BLUE}→ Cleaning macOS temporary files${RESET}"
sudo rm -rf /private/var/folders/*

# ---------------------------------------
# 🔹 Homebrew cleanup
# ---------------------------------------
echo -e "${BLUE}→ Cleaning old Homebrew packages${RESET}"
if command -v brew &> /dev/null; then
  brew cleanup -s
  rm -rf "$(brew --cache)"
else
  echo -e "${RED}Homebrew not installed. Skipping.${RESET}"
fi

# ---------------------------------------
# 🔹 Bluetooth cache
# ---------------------------------------
echo -e "${BLUE}→ Cleaning Bluetooth cache${RESET}"
sudo rm -f /Library/Preferences/com.apple.Bluetooth.plist
sudo rm -f ~/Library/Preferences/com.apple.Bluetooth.plist

# ---------------------------------------
# 🔹 Empty Trash
# ---------------------------------------
echo -e "${BLUE}→ Emptying macOS Trash${RESET}"
delete_path "$HOME/.Trash"

# ---------------------------------------
# 🔹 System updates (optional)
# ---------------------------------------
echo -e "${BLUE}→ Checking and installing macOS updates (may require password)${RESET}"
softwareupdate -l
sudo softwareupdate -i -a

# ---------------------------------------
# 🔹 Summary
# ---------------------------------------
echo -e "${BLUE}Cleanup complete.${RESET}"
end_space=$(df -h / | tail -1 | awk '{print $4}')
echo -e "${BLUE}Free space after cleanup: $end_space${RESET}"
