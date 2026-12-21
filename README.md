# dotfiles

GNU Stow packages. Target is `$HOME`.

## Packages

| Package | Carries |
|---|---|
| `bat` | `~/.config/bat/config` |
| `rio` | `~/.config/rio/config.toml`, `~/.config/rio/themes/{ayu,ayu-light,catppuccin-frappe}.toml` |
| `scripts` | `~/.local/bin/*` and `~/.local/lib/trawl/*` |
| `vim` | `~/.vimrc` |
| `yazi` | `~/.config/yazi/keymap.toml`, `~/.config/yazi/yazi.toml` |
| `zsh` | `~/.zshrc`, `~/.oh-my-zsh/custom/plugins/xclip/xclip.plugin.zsh` |

The legacy `.zshrc` at the repository root is superseded by the `zsh` package.

## Install on a new machine

```bash
sudo apt install stow          # or pacman -S stow, dnf install stow
git clone <this-repo> ~/.dotfiles

stow -d ~/.dotfiles -t ~ bat rio scripts vim yazi zsh
```

## Undo

```bash
stow -D -d ~/.dotfiles -t ~ bat rio scripts vim yazi zsh
```

The files stay in `~/.dotfiles/`.

## Adding a package

One directory per package, mirroring `$HOME` inside it:

```
~/.dotfiles/bat/.config/bat/config  →  stow bat  →  ~/.config/bat/config
```

## Nix

Not a stow package. Helper scripts in `nix/` manage the Nix profile:

| Path | Carries |
|---|---|
| `nix/install.sh` | Install packages from `nix/packages.txt` (interactive `fzf` or all) |
| `nix/update.sh` | Upgrade outdated profile packages, then sync `packages.txt` |
| `nix/sync.sh` | Sync `nix/packages.txt` with the Nix profile manifest |
| `nix/packages.txt` | Tracked Nix package list |

Run them directly from the repo, for example `~/.dotfiles/nix/install.sh`.

## AI material: `ai/`

Not a stow package. Everything AI that is not a tool's own config lives here:

| Path | Carries |
|---|---|
| `ai/skills/<name>/` | The skills: `blueprint`, `diagnose`, `grain`, `playground`, `professor`, `recap`, `scaffold`, `slice`, `wathan`, `workstation` |
| `ai/decisions/` | Reusable conventions, by language, framework and system |
| `ai/style.md` | User-facing writing style |
| `ai/decisions-first.md` | Decisions-before-code checklist |

### Decisions: pull, don't fetch

`ai/decisions/` is the library a new project starts from, instead of going back to an old
project to copy what it decided. Each decision is one abstract statement (no project, no
local id), taken or skipped whole; variants conflict (`STK-001` pnpm ↔ `STK-002` bun).
Rules, format and register: `ai/decisions/README.md`.

In the new project, run `/scaffold [stack] [target]`. It asks which languages and
frameworks the project uses (the stack is chosen there, never stored as a decision), then
which decisions to take per system, and writes full copies into the project's
`docs/decisions/` plus a `decisions.lock` (stack, base commit, local number → id). The
project then reads on its own; it never links back here.

Commit `~/.dotfiles` before scaffolding: the lock pins the base commit.

Skills are linked one by one into an agent's skills folder:

```bash
mkdir -p ~/.claude/skills
for s in ~/.dotfiles/ai/skills/*; do
  ln -sfn "$s" ~/.claude/skills/"$(basename "$s")"
done
```
