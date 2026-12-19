# dotfiles

Configs for bash, tmux, alacritty, neovim, lazygit, starship, git and Claude Code, plus a script
that installs everything they expect on Debian 13.

## New machine

```bash
sudo apt install -y git
git clone https://github.com/ryancraigdavis/.dotfiles.git ~/projects/dotfiles
~/projects/dotfiles/install.sh
```

`install.sh` runs `link.sh` then `packages.sh`. Open a new terminal afterwards and sign in to the
tools it lists.

## How it works

- `home/` mirrors `$HOME`. `link.sh` symlinks each file into place, so editing `~/.tmux.conf`
  edits the repo. `~/.config/nvim` is linked as a whole directory so new files land in the repo too.
- `seed/` holds starting points that are copied once and never linked (Claude Code settings), so
  local edits and secrets stay out of this public repo.
- Anything `link.sh` replaces is moved to `~/.dotfiles-backup/<timestamp>/`.
- Machine-specific shell settings go in `~/.bashrc.local`, which is not tracked.

## Day to day

```bash
dotfiles status          # alias for: git -C ~/projects/dotfiles
dotfiles diff
./link.sh --dry-run      # preview what linking would change
./link.sh                # after adding a new file under home/
./packages.sh --list     # step names
./packages.sh neovim     # re-run one step (also how to upgrade it)
./packages.sh docker     # opt-in step
```

To track a new config: move it to the same path under `home/`, run `./link.sh`.

Set `DOTFILES_DIR` if the repo lives somewhere other than `~/projects/dotfiles`.
