# dotfiles


## List of tools

+ [[homebrew/brew](https://github.com/homebrew/brew)]
    Package manager for MacOS
+ [[twpayne/chezmoi](https://github.com/twpayne/chezmoi)]
    Dotfiles manager
+ [[neovim/neovim](https://github.com/neovim/neovim)]
    Text editor
+ [[ghostty-org/ghostty](https://github.com/ghostty-org/ghostty)]
    Terminal emulator
+ [[fish-shell/fish-shell](https://github.com/fish-shell/fish-shell)]
    A command line shell. Using with informative_vcs and a
    [jj prompt](dot_config/private_fish/functions/fish_jj_prompt.fish)
+ [[jj-vcs/jj](https://github.com/jj-vcs/jj)]
    Version control

## Backup local config
```shell
tar -czf config-backup.tar.gz ~/.config
```

## Apply the dotfiles
```shell
chezmoi init --apply https://github.com/serge-honcharenko/dotfiles

brew bundle --file=~/.config/homebrew/Brewfile

gh extension install yusukebe/gh-markdown-preview
```

## Remove the dotfiles
```shell
gh extension remove markdown-preview

chezmoi purge
chezmoi purge --binary
```

<!-- ## Remove brew formuls -->
<!-- ```shell -->
<!-- brew uninstall <tools> && brew autoremove && brew cleanup -->
<!-- ``` -->
<!---->
<!-- ## Remove brew -->
<!-- ```shell -->
<!-- /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/uninstall.sh)" -->
