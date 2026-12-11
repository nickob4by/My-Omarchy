# Omarchy environment (OMARCHY_PATH + PATH), needed even for non-interactive shells
[[ -r /usr/share/omarchy/default/bash/env-bootstrap ]] && source /usr/share/omarchy/default/bash/env-bootstrap

# If not running interactively, don't do anything else (leave this above the rc source)
[[ $- != *i* ]] && return

# All the default Omarchy aliases and functions
# (don't mess with these directly, just overwrite them here!)
source "$OMARCHY_PATH/default/bash/rc"

# Add your own exports, aliases, and functions here.
#
# Make an alias for invoking commands you use constantly
# alias p='python'

# Show PC About with animated Omarchy logo when opening a new interactive terminal
if [[ -t 0 && -t 1 && ${TERM:-dumb} != dumb && -z ${_OMARCHY_ABOUT_SHOWN:-} && -z ${INSIDE_EMACS:-} && -z ${VSCODE_INJECTION:-} && -z ${NVIM:-} ]]; then
  export _OMARCHY_ABOUT_SHOWN=1
  omarchy-terminal-about
fi
