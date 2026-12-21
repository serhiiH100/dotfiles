# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/saiayn/.docker/bin"
# End of Docker Desktop section.

/opt/homebrew/bin/brew shellenv | source

set -gx EDITOR nvim
set -gx VISUAL nvim

if status is-interactive
    fish_vi_key_bindings
    set -g fish_escape_delay_ms 10
end


