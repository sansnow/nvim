#!/usr/bin/env bash
set -euo pipefail

die() { echo "KURO: $*" >&2; exit 1; }
config=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
expected=${XDG_CONFIG_HOME:-$HOME/.config}/${NVIM_APPNAME:-nvim}
[[ -d "$expected" && "$config" -ef "$expected" ]] || die "Clone the config into $expected first."
case "${1:-}" in
  --deps)
    admin=()
    if (( EUID != 0 )); then admin=(sudo); fi
    if command -v apt-get >/dev/null; then
      "${admin[@]}" apt-get update
      "${admin[@]}" apt-get install -y git curl ca-certificates tar gzip unzip build-essential ripgrep fd-find nodejs npm golang-go python3-venv python3-pip man-db wl-clipboard xclip fonts-noto-cjk
    elif command -v dnf >/dev/null; then
      "${admin[@]}" dnf install -y git curl tar gzip unzip gcc gcc-c++ make ripgrep fd-find nodejs npm golang python3-pip man-db wl-clipboard xclip google-noto-sans-cjk-vf-fonts
    elif command -v pacman >/dev/null; then
      "${admin[@]}" pacman -S --needed git curl tar gzip unzip base-devel ripgrep fd nodejs npm go python-pip man-db wl-clipboard xclip noto-fonts-cjk
    else
      die "Install the dependencies listed in README.md and rerun without --deps."
    fi ;;
  '') ;;
  *) die "Usage: bash scripts/bootstrap.sh [--deps]" ;;
esac

bin=$HOME/.local/bin
export PATH="$bin:$PATH"
mkdir -p "$bin"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# Download only when the distro tool is missing or too old.
download() {
  curl -fLsS --retry 3 "$1" -o "$tmp/archive"
  echo "$2  $tmp/archive" | sha256sum --check --status || die "Checksum mismatch for $1"
}
link_tool() {
  if [[ -L "$bin/$2" && "$(readlink "$bin/$2")" == "$1" ]]; then return; fi
  ln -s -- "$1" "$bin/$2" || die "An existing $bin/$2 needs your attention."
}
case "$(uname -m)" in
  x86_64) arch=x86_64; ts_arch=x64
    nv_hash=474430d53e6264f6d6dd18db42d6dc9df3a1b56ca9e88a325bbf860e1a811d87
    ts_hash=8dac3c89bb632eece700ea7a261ad963b251f2228c4aef3b58458ebea8dbe4eb ;;
  aarch64|arm64) arch=arm64; ts_arch=arm64
    nv_hash=8f1f64a0bdb97247034038c3823c6cbad5bdf9ecd5751b85494b71c3ee04c815
    ts_hash=e47dd59bf2f21ad7c15771546a724464ee3c008a60fbb61c6860bd19a44b3060 ;;
  *) arch= ;;
esac
prefix=$HOME/.local/opt/kuro
if ! command -v nvim >/dev/null || ! nvim --clean --headless '+if !has("nvim-0.12") | cquit | endif' +qa; then
  [[ -n "$arch" ]] || die "Install Neovim 0.12+ for this architecture."
  download "https://github.com/neovim/neovim/releases/download/v0.12.6/nvim-linux-$arch.tar.gz" "$nv_hash"
  mkdir -p "$prefix/neovim-0.12.6"
  tar -xzf "$tmp/archive" --strip-components=1 -C "$prefix/neovim-0.12.6"
  link_tool "$prefix/neovim-0.12.6/bin/nvim" nvim
fi
ts_version=$(tree-sitter --version 2>/dev/null | awk '{print $2}') || ts_version=
if [[ -z "$ts_version" || "$(printf '%s\n' 0.26.1 "$ts_version" | sort -V | head -1)" != 0.26.1 ]]; then
  [[ -n "$arch" ]] || die "Install tree-sitter CLI 0.26.1+ for this architecture."
  download "https://github.com/tree-sitter/tree-sitter/releases/download/v0.26.11/tree-sitter-linux-$ts_arch.gz" "$ts_hash"
  mkdir -p "$prefix"
  gzip -dc "$tmp/archive" > "$tmp/tree-sitter"
  install -m 755 "$tmp/tree-sitter" "$prefix/tree-sitter-0.26.11"
  link_tool "$prefix/tree-sitter-0.26.11" tree-sitter
fi
if ! command -v fd >/dev/null && command -v fdfind >/dev/null; then
  link_tool "$(command -v fdfind)" fd
fi

# Forget distro binaries cached by Bash before user-local links were created.
hash -r

# First startup installs missing plugins from the lock. Check every checkout before reporting success.
cp "$config/lazy-lock.json" "$tmp/expected-lock.json"
KURO_EXPECTED_LOCK="$tmp/expected-lock.json" KURO_VERIFIED="$tmp/verified" \
  nvim --headless -i NONE "+lua dofile(vim.fn.stdpath('config') .. '/scripts/check-lock.lua')" +qa
[[ -f "$tmp/verified" ]] || die "Plugin verification did not finish. See Neovim's output above."
echo 'KURO ready. Put ~/.local/bin on PATH, then open nvim.'
