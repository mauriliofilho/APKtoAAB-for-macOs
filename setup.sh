#!/bin/bash

# Setup script for APK to AAB Converter macOS app
# This script installs dependencies and prepares the environment

set -e

echo "🚀 APK to AAB Converter - Setup Script"
echo "======================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Homebrew is installed
echo "📦 Checking for Homebrew..."
if ! command -v brew &> /dev/null; then
    echo -e "${YELLOW}Homebrew not found. Installing...${NC}"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
    echo -e "${GREEN}✓ Homebrew is installed${NC}"
fi

# Check if Java is installed
echo ""
echo "☕ Checking for Java JDK..."
if ! command -v java &> /dev/null; then
    echo -e "${YELLOW}Java not found. Installing OpenJDK...${NC}"
    brew install openjdk
    
    # Setup JAVA_HOME
    echo 'export JAVA_HOME=$(/usr/libexec/java_home)' >> ~/.zshrc
    export JAVA_HOME=$(/usr/libexec/java_home)
    
    echo -e "${GREEN}✓ Java JDK installed${NC}"
else
    java_version=$(java -version 2>&1 | awk -F '"' '/version/ {print $2}')
    echo -e "${GREEN}✓ Java is installed (version: $java_version)${NC}"
fi

# Check for jarsigner
echo ""
echo "🔐 Checking for jarsigner..."
if ! command -v jarsigner &> /dev/null; then
    echo -e "${RED}✗ jarsigner not found${NC}"
    echo -e "${YELLOW}Please ensure Java JDK is properly installed${NC}"
    exit 1
else
    echo -e "${GREEN}✓ jarsigner is available${NC}"
fi

# Check for keytool
echo ""
echo "🔑 Checking for keytool..."
if ! command -v keytool &> /dev/null; then
    echo -e "${RED}✗ keytool not found${NC}"
    echo -e "${YELLOW}Please ensure Java JDK is properly installed${NC}"
    exit 1
else
    echo -e "${GREEN}✓ keytool is available${NC}"
fi

# Check for Xcode
echo ""
echo "🛠️  Checking for Xcode..."
if ! command -v xcodebuild &> /dev/null; then
    echo -e "${RED}✗ Xcode not found${NC}"
    echo -e "${YELLOW}Please install Xcode from the Mac App Store${NC}"
    exit 1
else
    xcode_version=$(xcodebuild -version | head -n 1)
    echo -e "${GREEN}✓ $xcode_version is installed${NC}"
fi

# Create debug keystore if it doesn't exist
echo ""
echo "🔐 Setting up Android debug keystore..."
DEBUG_KEYSTORE="$HOME/.android/debug.keystore"
if [ -f "$DEBUG_KEYSTORE" ]; then
    echo -e "${GREEN}✓ Debug keystore already exists${NC}"
else
    echo -e "${YELLOW}Creating debug keystore...${NC}"
    mkdir -p "$HOME/.android"
    keytool -genkeypair \
        -v \
        -keystore "$DEBUG_KEYSTORE" \
        -storepass android \
        -alias androiddebugkey \
        -keypass android \
        -keyalg RSA \
        -keysize 2048 \
        -validity 10000 \
        -dname "CN=Android Debug,O=Android,C=US" \
        2>/dev/null
    echo -e "${GREEN}✓ Debug keystore created${NC}"
fi

echo ""
echo "======================================"
echo -e "${GREEN}✅ Setup complete!${NC}"
echo ""
echo "Next steps:"
echo "1. cd APKtoAABConverter"
echo "2. open APKtoAABConverter.xcodeproj"
echo "3. Press Cmd+R to build and run"
echo ""
echo "Happy converting! 🎉"
