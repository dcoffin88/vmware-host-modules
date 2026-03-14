#!/usr/bin/env bash
set -euo pipefail

VMWARE_SRC_DIR="/usr/lib/vmware/modules/source"
PATCH_DIR="./patches"
KEY_DIR="$HOME/module-signing"
MOD_DIR="/lib/modules/$(uname -r)/misc"
SIGN_FILE="/usr/src/kernels/$(uname -r)/scripts/sign-file"

usage() {
  echo "Usage: $0 {first|second}"
  exit 1
}

require_file() {
  local path="$1"
  if [[ ! -e "$path" ]]; then
    echo "Missing required file: $path"
    exit 1
  fi
}

secure_boot_enabled() {
  mokutil --sb-state 2>/dev/null | grep -q "SecureBoot enabled"
}

do_first() {
  echo "Extracting VMware module sources..."
  for mod in vmmon vmnet; do
    require_file "${VMWARE_SRC_DIR}/${mod}.tar"
    rm -rf "${mod}-only"
    tar -xf "${VMWARE_SRC_DIR}/${mod}.tar"
  done

  echo "Applying patches..."
  for mod in vmmon vmnet; do
    require_file "${PATCH_DIR}/${mod}.patch"
    patch -p1 < "${PATCH_DIR}/${mod}.patch"
  done

  echo "Building modules..."
  make

  echo
  echo "Installing modules..."
  sudo make install

  if secure_boot_enabled; then
    echo
    echo "================================================"
    echo " Secure Boot is enabled."
    echo " VMware modules must be signed to load."
    echo
    echo " If you continue, a password prompt will appear."
    echo " Choose a simple password."
    echo "================================================"
    echo
    
    read -rp "Create and enroll a Machine Owner Key (MOK) to sign the modules? [Y/n] " reply
    reply=${reply:-Y}
    
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
      echo
      echo "Skipping key creation."
      echo "You must disable Secure Boot or sign the modules yourself."
      exit 0
    fi
    
    mkdir -p "$KEY_DIR"

    if [[ ! -f "$KEY_DIR/MOK.priv" || ! -f "$KEY_DIR/MOK.der" ]]; then
      echo "Creating MOK signing key..."
      echo
      openssl req -new -x509 -newkey rsa:2048 \
        -keyout "$KEY_DIR/MOK.priv" \
        -outform DER \
        -out "$KEY_DIR/MOK.der" \
        -nodes -days 36500 \
        -subj "/CN=VMware Module Signing/"
    else
      echo "Existing MOK keypair found, reusing it."
    fi

    echo
    echo "Importing MOK key..."
    sudo mokutil --import "$KEY_DIR/MOK.der"

    echo
    echo "============================================================="
    echo " The MOK key has been imported."
    echo " Please reboot your system now."
    echo " On boot, the blue MOK Manager screen should appear."
    echo " Choose Enroll MOK and enter the password you just created."
    echo " Then boot back into Linux and run:"
    echo "   $0 second"
    echo "============================================================="
    echo
    
    exit 0
    
  else
    echo
    echo "========================================"
    echo " Secure Boot is not enabled."
    echo " Loading modules..."
    echo "========================================"
    sudo modprobe vmmon
    sudo modprobe vmnet
    sudo systemctl restart vmware
    sudo /usr/bin/vmware-networks --start
    echo
    echo "Done."
  fi
}

do_second() {
  require_file "$KEY_DIR/MOK.priv"
  require_file "$KEY_DIR/MOK.der"
  require_file "$MOD_DIR/vmmon.ko"
  require_file "$MOD_DIR/vmnet.ko"

  if [[ ! -x "$SIGN_FILE" ]]; then
    echo "sign-file not found: $SIGN_FILE"
    echo "Install the matching kernel-devel package first."
    exit 1
  fi

  echo "Signing vmmon.ko..."
  sudo "$SIGN_FILE" sha256 \
    "$KEY_DIR/MOK.priv" \
    "$KEY_DIR/MOK.der" \
    "$MOD_DIR/vmmon.ko"

  echo "Signing vmnet.ko..."
  sudo "$SIGN_FILE" sha256 \
    "$KEY_DIR/MOK.priv" \
    "$KEY_DIR/MOK.der" \
    "$MOD_DIR/vmnet.ko"

  echo "Refreshing module dependencies..."
  sudo depmod -a

  echo "Loading modules..."
  sudo modprobe vmmon
  sudo modprobe vmnet
  sudo systemctl restart vmware
  sudo /usr/bin/vmware-networks --start
  echo
  echo "Done."
}

main() {
  [[ $# -eq 1 ]] || usage

  case "$1" in
    first)
      do_first
      ;;
    second)
      do_second
      ;;
    *)
      usage
      ;;
  esac
}

main "$@"
