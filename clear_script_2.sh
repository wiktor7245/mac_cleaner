#!/bin/bash

# Colors
BLUE='\033[1;34m'
GREEN='\033[0;32m'
RED='\033[0;31m'
RESET='\033[0m'

echo -e "${BLUE}Starting cleanup...${RESET}"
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
# 🔹 node_modules and lock files
# ---------------------------------------
echo -e "${BLUE}→ node_modules, yarn.lock, package-lock.json${RESET}"
find "$RPROJECTS" -type d -name "node_modules" -prune -exec rm -rf {} +
find "$RPROJECTS" -type f \( -name "yarn.lock" -o -name "package-lock.json" \) -delete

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
# 🔹 Android build, gradle, emulator cleanup
# ---------------------------------------
echo -e "${BLUE}→ Android build folders & global gradle caches${RESET}"
delete_path "$HOME/.gradle/caches"
delete_path "$HOME/.gradle/wrapper/dists"
delete_path "$HOME/.android/build-cache"
find "$RPROJECTS" -type d \( -name "build" -o -name ".gradle" \) -path "*/android/*" -prune -exec rm -rf {} +

# Check unused Android system images
SDK_DIR="$HOME/Library/Android/sdk"
AVD_DIR="$HOME/.android/avd"
if [ -d "$SDK_DIR" ]; then
  echo -e "${BLUE}→ Checking Android SDK system-images vs AVDs${RESET}"
  USED_IMAGES=$(grep -h "image.sysdir.1" "$AVD_DIR"/*.avd/config.ini 2>/dev/null | cut -d'=' -f2 | sort -u)
  find "$SDK_DIR/system-images" -mindepth 3 -maxdepth 3 -type d | while read -r IMG; do
    REL_PATH="${IMG#"$SDK_DIR/system-images/"}"
    if echo "$USED_IMAGES" | grep -q "$REL_PATH"; then
      echo "✅ In use: $REL_PATH"
    else
      echo "⚠️ Unused system image: $REL_PATH"
      du -sh "$IMG"
      read -p "   Delete this system image? (y/N): " CONFIRM
      if [[ "$CONFIRM" =~ ^[Yy]$ ]]; then
        rm -rf "$IMG"
        echo "   ❌ Deleted $IMG"
      fi
    fi
  done
fi

# ---------------------------------------
# 🔹 iOS (Xcode) cleanup
# ---------------------------------------
echo -e "${BLUE}→ iOS/Xcode build and cache folders${RESET}"
delete_path "$HOME/Library/Developer/Xcode/DerivedData"
delete_path "$HOME/Library/Developer/Xcode/DerivedDataModuleCache"
delete_path "$HOME/Library/Developer/Xcode/Archives"
delete_path "$HOME/Library/Developer/Xcode/Products"
delete_path "$HOME/Library/Caches/com.apple.dt.Xcode"
delete_path "$HOME/Library/Developer/Xcode/iOS DeviceSupport"
find "$RPROJECTS" -type d -name "build" -path "*/ios/*" -prune -exec rm -rf {} +
find "$RPROJECTS" -type d -name "Pods" -prune -exec rm -rf {} +

# ---------------------------------------
# 🔹 iOS Simulator cleanup (Apple + Fastlane)
# ---------------------------------------
echo -e "${BLUE}→ iOS Simulator cache and device cleanup${RESET}"
delete_path "$HOME/Library/Developer/CoreSimulator/Caches"
delete_path "$HOME/Library/Caches/com.apple.dt.DeviceKit"
delete_path "$HOME/Library/Developer/CoreSimulator/Devices"
delete_path "$HOME/Library/Developer/XCPGDevices"

echo -e "${BLUE}→ Deleting unavailable simulators (xcrun)${RESET}"
xcrun simctl delete unavailable

if command -v fastlane &> /dev/null; then
  echo -e "${BLUE}→ Running Fastlane cleanup (reset_simulators & clear_derived_data)${RESET}"
  fastlane snapshot reset_simulators --force
else
  echo -e "${RED}Fastlane not installed. Skipping Fastlane simulator cleanup.${RESET}"
fi

# ---------------------------------------
# 🔹 VSCode safe cleanup
# ---------------------------------------
echo -e "${BLUE}→ VSCode cache cleanup (safe)${RESET}"
delete_path "$HOME/Library/Application Support/Code/Cache"
delete_path "$HOME/Library/Application Support/Code/CachedData"
delete_path "$HOME/Library/Application Support/Code/Code Cache"

# ---------------------------------------
# 🔹 CocoaPods cleanup
# ---------------------------------------
echo -e "${BLUE}→ CocoaPods cache cleanup${RESET}"
delete_path "$HOME/Library/Caches/CocoaPods"

# ---------------------------------------
# 🔹 Homebrew cleanup
# ---------------------------------------
if command -v brew &> /dev/null; then
  echo -e "${BLUE}→ Homebrew cleanup${RESET}"
  delete_path "$HOME/Library/Caches/Homebrew"
  brew cleanup -s
fi

# ---------------------------------------
# 🔹 Docker cleanup
# ---------------------------------------
if command -v docker &> /dev/null; then
  echo -e "${BLUE}→ Docker cleanup (system prune)${RESET}"
  docker system prune -af --volumes
fi

# ---------------------------------------
# 🔹 Bluetooth cache cleanup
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
# 🔹 App Store software updates (safe)
# ---------------------------------------
echo -e "${BLUE}→ Checking macOS updates (manual install recommended)${RESET}"
softwareupdate -l

# ---------------------------------------
# 🔹 Summary
# ---------------------------------------
echo -e "${BLUE}Cleanup complete.${RESET}"
end_space=$(df -h / | tail -1 | awk '{print $4}')
echo -e "${BLUE}Free space after cleanup: $end_space${RESET}"
