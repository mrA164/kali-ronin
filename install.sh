#!/usr/bin/env bash
# kali-ronin installer for Kali Linux.
#
#   ./install.sh            install everything (idempotent, safe to re-run)
#   ./install.sh --check    only report what is missing, change nothing
#   ./install.sh --no-sudo  skip apt (you installed the packages yourself)
#
# Steps: apt packages -> niri (cargo, pinned tag) -> matugen (cargo, pinned)
#        -> config files (backup first) -> user units -> session entry.
set -euo pipefail

REPO="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
# shellcheck source=install/versions.env
. "$REPO/install/versions.env"

BIN="$HOME/.local/bin"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/ronin"
BACKUP="$HOME/.config-backup-ronin-$(date +%Y%m%d-%H%M%S)"
BUILD="${TMPDIR:-/tmp}/kali-ronin-build"

MODE=install
USE_SUDO=1
for arg in "$@"; do
  case "$arg" in
    --check) MODE=check ;;
    --no-sudo) USE_SUDO=0 ;;
    -h|--help) sed -n '2,8p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

log()  { printf '\033[1;35m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarn:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

check_os() {
  [ -r /etc/os-release ] || die "cannot read /etc/os-release"
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-}${ID_LIKE:-}" in
    *kali*|*debian*) ;;
    *) die "this installer targets Kali (or Debian-based) systems, found: ${PRETTY_NAME:-unknown}" ;;
  esac
  [ "$(uname -m)" = x86_64 ] || die "only x86_64 is supported for now"
  log "system: ${PRETTY_NAME:-unknown}"
}

missing_apt() {
  # Print packages from packages.txt that are not installed yet.
  local pkg
  while read -r pkg; do
    [ -z "$pkg" ] && continue
    case "$pkg" in \#*) continue ;; esac
    dpkg -s "$pkg" >/dev/null 2>&1 || echo "$pkg"
  done < "$REPO/install/packages.txt"
}

install_apt() {
  local todo
  todo=$(missing_apt)
  if [ -z "$todo" ]; then
    log "apt: all packages present"
    return
  fi
  log "apt: missing $(echo "$todo" | wc -l) package(s)"
  if [ "$MODE" = check ]; then
    while read -r pkg; do echo "  missing: $pkg"; done <<<"$todo"
    return
  fi
  if [ "$USE_SUDO" = 0 ]; then
    die "missing packages and --no-sudo given: $(echo "$todo" | tr '\n' ' ')"
  fi
  sudo apt-get update
  # shellcheck disable=SC2086
  sudo apt-get install -y $todo
}

ensure_cargo_tool() {
  # $1 = binary name, $2 = crate, $3 = version (empty = latest), rest = extra args
  local bin="$1" crate="$2" ver="$3"; shift 3
  if have "$bin" && [ -z "$ver" ]; then
    log "$bin: present"
    return
  fi
  if have "$bin" && "$bin" --version 2>/dev/null | grep -q "$ver"; then
    log "$bin: present ($ver)"
    return
  fi
  if [ "$MODE" = check ]; then
    echo "  missing: $bin ($crate ${ver:-latest})"
    return
  fi
  log "building $crate ${ver:-latest} with cargo (several minutes)"
  if [ -n "$ver" ]; then
    cargo install "$crate" --version "$ver" --locked "$@"
  else
    cargo install "$crate" --locked "$@"
  fi
}

install_session_from_source() {
  # Copy niri-session and the desktop entry from the source tree. They are
  # tied to the source, so they are fetched from the pinned tag, not from the
  # binary. Skipped when the entry already matches.
  local tree="$BUILD/niri"
  if [ ! -d "$tree" ]; then
    rm -rf "$BUILD/niri-src"
    mkdir -p "$BUILD"
    git clone --depth 1 --branch "$NIRI_REF" "$NIRI_REPO" "$BUILD/niri-src"
    tree="$BUILD/niri-src"
  fi
  install -Dm755 "$tree/resources/niri-session" "$BIN/niri-session"
  # niri-session starts niri through systemd --user, so the unit must exist.
  # The user manager does not see ~/.local/bin in its PATH, so point the unit at the binary.
  sed "s|^ExecStart=niri |ExecStart=$BIN/niri |" "$tree/resources/niri.service" > "$HOME/.config/systemd/user/niri.service.tmp"
  mv -f "$HOME/.config/systemd/user/niri.service.tmp" "$HOME/.config/systemd/user/niri.service"
  install -Dm644 "$tree/resources/niri-shutdown.target" "$HOME/.config/systemd/user/niri-shutdown.target"
  systemctl --user daemon-reload
  install_session_entry "$tree/resources/niri.desktop"
}

install_session_entry() {
  # Display managers read /usr/share/wayland-sessions only.
  local desktop="$1"
  if [ -e /usr/share/wayland-sessions/niri.desktop ] && cmp -s "$desktop" /usr/share/wayland-sessions/niri.desktop; then
    return
  fi
  if [ "$USE_SUDO" = 0 ]; then
    warn "no sudo: copy $desktop to /usr/share/wayland-sessions/ to see Niri on the login screen"
    return
  fi
  sudo install -Dm644 "$desktop" /usr/share/wayland-sessions/niri.desktop
  log "login session installed: /usr/share/wayland-sessions/niri.desktop"
}

install_niri() {
  if have niri && niri --version 2>/dev/null | grep -q "26.04"; then
    log "niri: present (26.04)"
    install_session_from_source
    return
  fi
  if [ "$MODE" = check ]; then
    echo "  missing: niri ($NIRI_REF)"
    return
  fi
  log "building niri $NIRI_REF from source"
  rm -rf "$BUILD/niri"
  mkdir -p "$BUILD"
  git clone --depth 1 --branch "$NIRI_REF" "$NIRI_REPO" "$BUILD/niri"
  (cd "$BUILD/niri" && cargo build --release --locked)
  install -Dm755 "$BUILD/niri/target/release/niri" "$BIN/niri"
  install -Dm755 "$BUILD/niri/resources/niri-session" "$BIN/niri-session"
  install_session_entry "$BUILD/niri/resources/niri.desktop"
  log "niri installed to $BIN/niri"
}

install_matugen() {
  if have matugen && matugen --version 2>/dev/null | grep -q "$MATUGEN_VERSION"; then
    log "matugen: present ($MATUGEN_VERSION)"
    return
  fi
  if [ "$MODE" = check ]; then
    echo "  missing: matugen ($MATUGEN_VERSION)"
    return
  fi
  log "building matugen $MATUGEN_VERSION with cargo"
  cargo install matugen --version "$MATUGEN_VERSION" --locked --root "$HOME/.cargo"
}

backup_file() {
  # Keep a copy of a user file before overwriting it. Only the first time.
  local f="$1"
  [ -e "$f" ] || return 0
  mkdir -p "$BACKUP"
  cp -a "$f" "$BACKUP/$(echo "$f" | sed "s|^$HOME/||; s|/|_|g")"
}

install_file() {
  # $1 = source, $2 = destination. Skip if identical, back up if different.
  local src="$1" dst="$2"
  if [ -e "$dst" ] && cmp -s "$src" "$dst"; then
    return 0
  fi
  if [ "$MODE" = check ]; then
    echo "  would write: $dst"
    return 0
  fi
  backup_file "$dst"
  install -Dm644 "$src" "$dst"
  log "wrote $dst"
}

install_configs() {
  log "configs"
  # User config: only written if the user has none. Our baseline niri config
  # includes the generated colors.kdl.
  if [ ! -e "$CFG/niri/config.kdl" ]; then
    install_file "$REPO/config/niri/config.kdl" "$CFG/niri/config.kdl"
  else
    log "niri/config.kdl exists, left as is (see $REPO/config/niri/config.kdl)"
  fi
  if [ ! -e "$CFG/kitty/kitty.conf" ]; then
    install_file "$REPO/config/kitty/kitty.conf" "$CFG/kitty/kitty.conf"
  else
    log "kitty/kitty.conf exists, left as is"
  fi
  # Generated files must exist before the first niri/kitty start.
  if [ "$MODE" = install ] && have python3; then
    python3 "$REPO/scripts/render-theme.py" >/dev/null 2>&1 || warn "no palette yet, colors will be set after the first wallpaper"
  fi
  # Starship and zsh read these from ~/.config; the generator writes them there.
}

install_zshrc() {
  # Source config/zsh/ronin.zsh from ~/.zshrc, between markers so a re-run
  # replaces the block instead of adding a second copy.
  local rc="$HOME/.zshrc" begin="# >>> kali-ronin >>>" end="# <<< kali-ronin <<<"
  local snippet="$REPO/config/zsh/ronin.zsh"
  log "zsh: $rc"
  if [ "$MODE" = check ]; then
    if [ -e "$rc" ] && grep -qF "$begin" "$rc"; then echo "  zsh block present"; else echo "  would add zsh block to $rc"; fi
    return
  fi
  touch "$rc"
  backup_file "$rc"
  local tmp
  tmp=$(mktemp)
  # Drop an old block, keep everything else.
  awk -v b="$begin" -v e="$end" '
    $0 == b {skip=1; next}
    $0 == e {skip=0; next}
    !skip {print}
  ' "$rc" > "$tmp"
  {
    cat "$tmp"
    echo "$begin"
    echo "[ -r \"$snippet\" ] && source \"$snippet\""
    echo "$end"
  } > "$rc.new"
  mv -f "$rc.new" "$rc"
  rm -f "$tmp"
}

install_quickshell_config() {
  # `qs -c ronin` (used by niri spawn-at-startup) looks in ~/.config/quickshell.
  # A symlink keeps the repo as the single source: edits apply without a copy.
  local link="$CFG/quickshell/ronin" target="$REPO/config/quickshell/ronin"
  log "quickshell config: $link"
  if [ "$MODE" = check ]; then
    if [ -L "$link" ] && [ "$(readlink -f "$link")" = "$target" ]; then echo "  present"; else echo "  would link $link"; fi
    return
  fi
  mkdir -p "$CFG/quickshell"
  if [ -e "$link" ] && [ ! -L "$link" ]; then
    backup_file "$link"
    rm -rf "$link"
  fi
  ln -sfn "$target" "$link"
}

check_services() {
  # The panel reads audio, network, Bluetooth and battery from these services.
  # Report what is not running; do not fail the install (some are optional).
  log "services"
  local svc
  for svc in pipewire wireplumber NetworkManager bluetooth upower; do
    if systemctl is-active --quiet "$svc" 2>/dev/null || systemctl --user is-active --quiet "$svc" 2>/dev/null; then
      echo "  running: $svc"
    else
      warn "$svc is not running: the matching panel module will show nothing until it starts"
    fi
  done
}

install_environment() {
  # Session environment for Qt apps (qt6ct). Read at login, so a re-login is needed.
  local dst="$CFG/environment.d/ronin-qt.conf"
  log "environment: $dst"
  if [ "$MODE" = check ]; then
    if [ -e "$dst" ] && cmp -s "$REPO/config/environment.d/ronin-qt.conf" "$dst"; then echo "  present"; else echo "  would write $dst"; fi
    return
  fi
  install_file "$REPO/config/environment.d/ronin-qt.conf" "$dst"
}

install_scripts() {
  log "scripts"
  if [ "$MODE" = check ]; then return; fi
  mkdir -p "$BIN" "$STATE"
  ln -sf "$REPO/scripts/ronin-wallpaper" "$BIN/ronin-wallpaper"
  ln -sf "$REPO/scripts/ronin-palette-update" "$BIN/ronin-palette-update"
  ln -sf "$REPO/scripts/ronin-target" "$BIN/ronin-target"
  ln -sf "$REPO/scripts/ronin-tunnel" "$BIN/ronin-tunnel"
  ln -sf "$REPO/scripts/ronin-wallpapers-setup" "$BIN/ronin-wallpapers-setup"
  "$REPO/scripts/ronin-wallpapers-setup"
}

install_units() {
  log "systemd user units"
  if [ "$MODE" = check ]; then return; fi
  local units="$HOME/.config/systemd/user"
  mkdir -p "$units"
  install -m644 "$REPO/systemd/ronin-palette.path" "$units/"
  install -m644 "$REPO/systemd/ronin-palette.service" "$units/"
  systemctl --user daemon-reload
  systemctl --user enable --now ronin-palette.path
}

main() {
  check_os
  install_apt
  if [ "$MODE" = check ]; then
    ensure_cargo_tool matugen matugen "$MATUGEN_VERSION"
    install_niri
    install_quickshell_config
    install_environment
    install_zshrc
    echo "check complete: nothing was changed"
    return
  fi
  install_matugen
  install_niri
  install_scripts
  install_configs
  install_quickshell_config
  install_environment
  check_services
  install_zshrc
  install_units
  log "done. Backups (if any): $BACKUP"
  log "Log out and choose 'Niri' in the login screen, or run: niri-session"
}

main
