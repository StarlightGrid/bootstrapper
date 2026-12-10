# bootstrapper

**Start here to build something with Starlight Grid.** Starlight Grid is a virtual enterprise of AI agents that builds .NET and Angular products. Clone this repository, then run the launcher to set up your own workshop:

`Initialize.command` (macOS)

## Get started

Open Terminal and run these commands:

```sh
mkdir -p ~/Development/StarlightGrid
cd ~/Development/StarlightGrid
git clone https://github.com/StarlightGrid/bootstrapper.git
open bootstrapper/Initialize.command
```

The folder rule: the bootstrapper must sit directly inside a folder named `StarlightGrid` (Charter 2.15). The other repositories are fetched beside it. `~/Development/StarlightGrid` is the default. Any parent folder works, as long as the folder itself is named `StarlightGrid`.

### If you have no git yet

A new Mac may not have the Apple Command Line Tools, and they include `git`. If you type `git` and macOS offers to install them, accept. When the install finishes, run the commands above again.

You can also skip `git` for this first step. Download the repository as a ZIP from GitHub and unzip it. Rename the folder to `bootstrapper` and put it inside `StarlightGrid`.

macOS may block a downloaded ZIP the first time you open the launcher. If you trust it, open it from Finder: Control-click `Initialize.command`, then choose Open.

## What the launcher does

The launcher is small on purpose. It prints each step in plain language, and it does nothing without telling you:

1. Checks that you are on macOS.
2. Checks that it sits in a folder named `StarlightGrid` (Charter 2.15). It does not check for .NET: the wizard handles that.
3. Checks for `git` and Python 3. If either is missing, it offers to open Apple's installer for the Command Line Tools. It does this only with your consent.
4. Fetches the pinned [`setup-wizard`](https://github.com/StarlightGrid/setup-wizard) release and verifies it:
   - It checks out the pinned commit and confirms the release tag points to that commit.
   - It refuses to start if the `setup-wizard` copy has modified or untracked files.
   - If a `setup-wizard` folder exists but is not a git clone, it stops and leaves the folder alone.
5. Hands off to the wizard's own `Initialize.command`. The wizard runs on `127.0.0.1` only and opens your browser.

The wizard asks how your agents should use GitHub: a separate agent account, your own account, or local only. It sets up folders, accounts and keys as needed. Then it fetches `governance`, `claude-library` and `nexus` into your workspace and starts the Nexus dashboard.

The launcher never asks for, stores, or sends a secret. See `governance` for the rules this follows (Charter 9.7.14).

The full design is in [`setup-wizard/docs/DESIGN.md`](https://github.com/StarlightGrid/setup-wizard/blob/main/docs/DESIGN.md).

## Files

| File | Purpose |
| :--- | :--- |
| `LICENSE` | MIT. You may use, change, and share this freely. |
| `Initialize.command` | The launcher. Run it with `--check` from a terminal to test your machine without changing anything. Add `--maintainer` if you own the brand and are building everything from scratch: it is passed on to the setup wizard. |
| `wizard.version` | The pinned `setup-wizard` release (tag and commit). The launcher refuses to run a wizard that does not match. |
| `upstream.conf` | Where the launcher fetches `setup-wizard` from. A fork changes this to point at its own organization. |
| `.gitignore` | Keeps secrets, per-person settings and `logs/` out of git. |

*Status: launcher v0 written (roadmap 0.21). It stops with a clear message until `setup-wizard` has a first release and `wizard.version` is filled in.*

## Logs

Each run writes a copy of everything it prints to `logs/bootstrap-<date>-<time>.log` in this folder. The folder is git-ignored, and the newest 20 logs are kept. `--check` writes no log. The log stops when the launcher hands off to the setup wizard, so the wizard's own output is not in it. The launcher never handles a secret, so none can appear in the log. The log does contain your local folder path, which is another reason it is never committed.

## Before the wizard has a release

While `wizard.version` says `UNRELEASED`, there is nothing verified to install. If a copy of `setup-wizard` is already in your workspace, the launcher offers to run it, and asks each time. It says plainly that the copy is not a verified release. Once the wizard is released and pinned, this path is no longer used.
