# Dex from Homebrew

```sh
brew install m12n-org/tap/dex-setup
dex-setup
```

The first command installs a small setup command. The second signs you in to
[DexCode](https://dexcode.ai) in your browser, downloads the Dex release your organisation uses, checks its signatures
and installs it.

You need a DexCode account, and an owner or admin of your organisation has to let you download Dex. Without that,
`dex-setup` says so and installs nothing.

On a machine with no browser, run `dex-setup --device`. It prints a code to approve in a browser anywhere.
`dex-setup --help` lists every option.

## Updating

- `dx update` updates Dex.
- `brew upgrade` updates the setup command only. Homebrew keeps an upgrade from changing files in your home folder,
  where Dex is, so it can't run `dx update` for you.

## Which files go where

| Installed by | Files |
| --- | --- |
| `brew install` | `dex-setup` and its script, inside Homebrew's own folder. Nothing in your home folder |
| `dex-setup` | Dex in `~/.local/share/dex-releases`, a link to the current release at `~/.local/share/dex`, the `dx` command at `~/.local/bin/dx`, and your DexCode sign-in, readable by you alone. It asks before it adds a line to your shell's startup file. Dex's own installer then adds its hooks and skills to your coding agents' settings |

## Removing it

Remove Dex first, then the setup command:

```sh
dx uninstall
brew uninstall dex-setup
```

## What is in this repository

- `bootstrap/install.sh`: the script `https://dexcode.ai/install.sh` serves, byte for byte. You can read all of it
  before you run it. Dex itself is not here: it comes from DexCode once you are signed in.
- `Formula/dex-setup.rb`: the formula. It names that script by commit and SHA-256, so Homebrew installs exactly the
  file you can read here.
- `tools/update.sh`: takes the served script when it changes. A daily check fails when the two differ.

Dex is not open source. Its terms are DexCode's, and `dex-setup` shows them when there are terms to accept.

Problems with the setup command: open an issue here. Security reports: <security@dexcode.ai>.
