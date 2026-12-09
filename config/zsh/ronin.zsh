# kali-ronin zsh setup. Sourced from ~/.zshrc (see install.sh).

# Tools built with cargo (matugen) and user scripts (ronin-*).
export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$PATH"

# Starship prompt, config generated from the wallpaper palette.
if command -v starship >/dev/null 2>&1; then
    export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
    eval "$(starship init zsh)"
fi

# History: keep it useful, avoid duplicates.
HISTFILE="${XDG_STATE_HOME:-$HOME/.local/state}/zsh/history"
mkdir -p "${HISTFILE:h}"
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE SHARE_HISTORY

# Completion
autoload -Uz compinit && compinit -C

# Plugins (Kali packages). Each one is optional: missing files are skipped.
for plugin in \
    /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh \
    /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do
    [ -r "$plugin" ] && source "$plugin"
done
unset plugin

# Suggestion color comes from the palette muted role, not the default gray.
if [ -r "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/colors.zsh" ]; then
    source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/colors.zsh"
fi
