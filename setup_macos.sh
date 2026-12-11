#!/bin/bash

# Check if Homebrew is installed
if ! command -v brew &> /dev/null; then
    echo "Homebrew is not installed. Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
    if [ $? -ne 0 ]; then
        echo "Failed to install Homebrew."
        exit 1
    fi
    echo "Homebrew has been installed."
else
    echo "Homebrew is already installed."
fi

# Check if the brew.packages file exists
packages_file="$HOME/.dotfiles/brew.packages"
if [ ! -f "$packages_file" ]; then
    echo "The brew.packages file does not exist."
else
    # Read the list of installed packages into an array
    installed_packages=($(brew list))

    # Install packages listed in brew.packages if not already installed
    while read -r package; do
        if [[ ! " ${installed_packages[@]} " =~ " ${package} " ]]; then
            echo "Installing package: $package"
            brew install "$package"
        else
            echo "Package $package is already installed."
        fi
    done < "$packages_file"
fi

zsh_plugins_script="${HOME}/.dotfiles/zsh/install-plugins.sh"
if [[ -x "$zsh_plugins_script" ]]; then
    echo "Ensuring zsh plugins are installed..."
    "$zsh_plugins_script"
else
    echo "Missing zsh plugin installer: $zsh_plugins_script"
fi

# Create the "Development" folder
dev_folder="$HOME/Development"
if [ ! -d "$dev_folder" ]; then
    echo "Creating the 'Development' folder..."
    mkdir -p "$dev_folder"
else
    echo "'Development' folder already exists at $dev_folder."
fi

if [ ! -d "~/.nvim.lua" ]; then
    echo "Creating .nvim.lua"

    touch ~/.nvim.lua
else
    echo ".nvim.lua already exists!"
fi

# Default login shell: zsh
current_shell=$(dscl . -read ~/ UserShell | awk '{print $2}')
if ! command -v zsh &>/dev/null; then
    echo "zsh is not available; skipping login shell change."
else
    zsh_path="$(command -v zsh)"
    if [ "$current_shell" != "$zsh_path" ]; then
        echo "Changing the login shell to zsh ($zsh_path)..."
        chsh -s "$zsh_path"
        if [ $? -ne 0 ]; then
            echo "Failed to change the login shell to zsh."
        else
            echo "Login shell changed to zsh ($zsh_path)."
        fi
    else
        echo "Login shell is already set to zsh ($zsh_path)."
    fi
fi

if ! command -v nvim &> /dev/null; then
    echo "Neovim is not installed. Building from source..."
    if [ ! -d "$dev_folder/random" ]; then
        echo "Creating random folder."
        mkdir -p $dev_folder/Development/random
    fi

    if [ ! -d "$dev_folder/tools" ]; then
        echo "Creating tools folder."

        mkdir -p $dev_folder/Development/tools/bin
    fi

    if [ ! -d "$dev_folder/random/neovim" ]; then
        git clone --depth 1 https://github.com/neovim/neovim.git $dev_folder/random/neovim
    fi

    pwsh -Command Build-Neovim -SourcePath $dev_folder/random/neovim -InstallPath $HOME/Development/tools/nvim -Install
    ln -s $HOME/Development/tools/nvim/bin/nvim $HOME/Development/tools/bin
else
    echo "Homebrew is already installed."
fi

echo "Script completed."
