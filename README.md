# nvimsetup

Neovim config for C/C++ and Python (uv): completion, go to definition, fuzzy
search, tree-sitter highlighting, linting and formatting.

Built for macOS with Neovim 0.13. Needs Neovim 0.12 or later.

## Install

```sh
brew install neovim ripgrep fd fzf ruff basedpyright tree-sitter-cli llvm
git clone git@github.com:bkayalibay/nvimsetup.git ~/.config/nvim
```

Move any existing `~/.config/nvim` out of the way first. Add this to `~/.zshrc`:

```sh
export PATH="/opt/homebrew/opt/llvm/bin:$PATH"  # clangd, clang-format
export CMAKE_EXPORT_COMPILE_COMMANDS=ON         # clangd needs compile_commands.json
```

The first `nvim` start installs the plugins and compiles the parsers.

## Use

Press `Space ?` or run `:Keys` for the key bindings.

- **C/C++:** clangd reads `compile_commands.json` from the project root or
  `build/`. Re-run CMake once in projects configured before setting the variable
  above. Files are formatted on save only if the project has a `.clang-format`.
- **Python:** uv's `.venv` is found automatically. ruff lints, sorts imports and
  formats on save.
- **PSP homebrew:** see `extras/psp.clangd`.

Update plugins with `:lua vim.pack.update()`, then commit `nvim-pack-lock.json`.
