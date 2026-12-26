#!/usr/bin/env bash
# Server Setup Kit public installer.
# Downloads the release from the public repository, verifies it, and installs it.
# Usage:
#   sudo bash install.sh
#   sudo bash install.sh --domain ssk.example.com --base-domain example.com
#   sudo bash install.sh --update
set -euo pipefail

VERSION="1.2.0"
ARCHIVE="server-setup-kit-${VERSION}.tar.gz"
CHECKSUM="77ccba49483221d51e81d8654879e70f8210b1f11420184ef04c97a1f693986a"
DOWNLOAD_URL="https://raw.githubusercontent.com/anirban5400/Server-Setup-Kit-Releases/main/releases/${ARCHIVE}"
INSTALL_DIR="/opt/server-setup-kit"

DOMAIN=""
BASE_DOMAIN=""
LOCAL_ARCHIVE=""
UPDATE=0

fail() { echo "Error: $*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --domain|--base-domain|--archive)
      [[ $# -ge 2 && -n "$2" ]] || fail "Missing value for $1"
      case "$1" in
        --domain) DOMAIN="$2" ;;
        --base-domain) BASE_DOMAIN="$2" ;;
        --archive) LOCAL_ARCHIVE="$2" ;;
      esac
      shift 2
      ;;
    --update) UPDATE=1; shift ;;
    -h|--help)
      echo "Usage: sudo bash install.sh [--domain ssk.example.com --base-domain example.com] [--archive file.tar.gz]"
      echo "       sudo bash install.sh --update [--archive file.tar.gz]"
      exit 0
      ;;
    *) fail "Unknown option: $1" ;;
  esac
done

[[ "$(id -u)" -eq 0 ]] || fail "Run this installer with sudo."

if [[ "$UPDATE" -eq 1 ]]; then
  [[ -x "$INSTALL_DIR/update.sh" ]] || fail "Server Setup Kit is not installed. Run the installer without --update."
elif [[ -e "$INSTALL_DIR/VERSION" || -e "$INSTALL_DIR/.env" ]]; then
  fail "Server Setup Kit is already installed. Run this installer with --update to keep your settings and license."
fi

normalize() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]'
}

valid_domain() {
  local domain="$1" label
  [[ ${#domain} -le 253 && "$domain" == *.* ]] || return 1
  [[ "$domain" =~ ^[a-z0-9.-]+$ ]] || return 1
  local old_ifs="$IFS"
  IFS='.'
  read -r -a labels <<< "$domain"
  IFS="$old_ifs"
  [[ "$domain" != .* && "$domain" != *. && "$domain" != *..* ]] || return 1
  for label in "${labels[@]}"; do
    [[ ${#label} -le 63 && "$label" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] || return 1
  done
}

ask() {
  local prompt="$1" answer=""
  { exec 3</dev/tty; } 2>/dev/null || fail "Enter both --domain and --base-domain."
  printf '%s' "$prompt" >&2
  IFS= read -r answer <&3 || true
  exec 3<&-
  printf '%s' "$answer"
}

if [[ "$UPDATE" -eq 0 ]]; then
  if [[ -z "$BASE_DOMAIN" ]]; then
    BASE_DOMAIN=$(ask "Enter your main domain (example: example.com): ")
  fi
  BASE_DOMAIN=$(normalize "$BASE_DOMAIN")
  valid_domain "$BASE_DOMAIN" || fail "Enter a domain such as example.com, without https:// or a path."

  if [[ -z "$DOMAIN" ]]; then
    DOMAIN=$(ask "Enter your console domain [ssk.${BASE_DOMAIN}]: ")
    DOMAIN="${DOMAIN:-ssk.${BASE_DOMAIN}}"
  fi
  DOMAIN=$(normalize "$DOMAIN")
  valid_domain "$DOMAIN" || fail "Enter a console domain such as ssk.example.com, without https:// or a path."
fi

# Install only the required software that is missing.
packages=()
command -v curl >/dev/null 2>&1 || packages+=(curl ca-certificates)
command -v tar >/dev/null 2>&1 || packages+=(tar)
command -v python3 >/dev/null 2>&1 || packages+=(python3)
command -v nginx >/dev/null 2>&1 || packages+=(nginx)
command -v git >/dev/null 2>&1 || packages+=(git)
command -v gzip >/dev/null 2>&1 || packages+=(gzip)
command -v ps >/dev/null 2>&1 || packages+=(procps)
if ! command -v ss >/dev/null 2>&1 || ! command -v ip >/dev/null 2>&1; then
  packages+=(iproute2)
fi
command -v dig >/dev/null 2>&1 || packages+=(dnsutils)
if ! command -v docker >/dev/null 2>&1; then
  packages+=(docker.io)
fi
if ! command -v docker >/dev/null 2>&1 || ! docker compose version >/dev/null 2>&1; then
  packages+=(docker-compose-v2)
fi
if ! command -v certbot >/dev/null 2>&1 || ! dpkg -s python3-certbot-nginx >/dev/null 2>&1; then
  packages+=(certbot python3-certbot-nginx)
fi

if [[ "$UPDATE" -eq 0 && ${#packages[@]} -gt 0 ]]; then
  command -v apt-get >/dev/null 2>&1 || fail "Automatic installation of required software needs Ubuntu. Install Docker, Docker Compose, Nginx, Python 3, Certbot, and curl first."
  echo "Installing required software: ${packages[*]}"
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y "${packages[@]}"
fi

if [[ "$UPDATE" -eq 0 ]]; then
  systemctl enable --now docker
  systemctl enable --now nginx
fi

WORK=$(mktemp -d)
trap 'rm -rf -- "$WORK"' EXIT
chmod 700 "$WORK"

if [[ -n "$LOCAL_ARCHIVE" ]]; then
  [[ -f "$LOCAL_ARCHIVE" ]] || fail "Archive not found: $LOCAL_ARCHIVE"
  cp -- "$LOCAL_ARCHIVE" "$WORK/$ARCHIVE"
else
  echo "Downloading Server Setup Kit ${VERSION}..."
  curl --fail --location --silent --show-error --proto '=https' --proto-redir '=https' \
    "$DOWNLOAD_URL" -o "$WORK/$ARCHIVE"
fi

# Stop if the downloaded file is incomplete or different from this release.
echo "$CHECKSUM  $WORK/$ARCHIVE" | sha256sum -c -

if [[ "$UPDATE" -eq 1 ]]; then
  "$INSTALL_DIR/update.sh" "$WORK/$ARCHIVE"
  echo "Server Setup Kit has been updated to ${VERSION}. Your settings and license are preserved."
  exit 0
fi

mkdir "$WORK/extracted"
tar -xzf "$WORK/$ARCHIVE" -C "$WORK/extracted"
bash "$WORK/extracted/install.sh" --domain "$DOMAIN" --base-domain "$BASE_DOMAIN"

echo
echo "Installation complete. Server Setup Kit is locked until you activate a license."
echo "1. Ask Anirban for a license key for your console domain: ${DOMAIN}"
echo "2. Show your login details: sudo grep '^SSK_OPERATOR_' /opt/server-setup-kit/.env"
echo "3. Sign in at https://${DOMAIN}/login and enter your license key."
