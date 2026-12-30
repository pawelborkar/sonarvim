## SonarVim

An IDE layer for Neovim with sensible defaults. SonarVim supports Neovim 0.11 and newer.

## Installation

Install Neovim 0.11+ and Git first.

**Linux and macOS**

```sh
curl -fsSL https://raw.githubusercontent.com/pawelborkar/sonarvim/main/utils/installer/install.sh | bash
```

**Windows** (PowerShell 7.1+; run the command in `pwsh`)

```powershell
pwsh -NoLogo -NoProfile -Command "irm https://raw.githubusercontent.com/pawelborkar/sonarvim/main/utils/installer/install.ps1 | iex"
```

If `pwsh` is not installed, install PowerShell 7:

```powershell
winget install --id Microsoft.PowerShell --source winget
```

For a non-interactive install, download and run the installer with `--yes`:

```powershell
$installer = Join-Path $env:TEMP "sonarvim-install.ps1"
irm https://raw.githubusercontent.com/pawelborkar/sonarvim/main/utils/installer/install.ps1 -OutFile $installer
& $installer --yes
Remove-Item $installer
```

`--yes` accepts installer prompts, including optional Node.js/Python dependencies and PowerShell
profile aliases. Pair it with `--overwrite` only when you intend to remove the existing SonarVim
directories.

On Unix-like systems, start SonarVim with `~/.local/bin/lvim` (the installer also adds `svim` when
available); its default configuration is in `~/.config/lvim`. On Windows, run
`$HOME\.local\bin\lvim.ps1`; the default configuration is in `$env:LOCALAPPDATA\lvim`.

## Development

Run `make test` from a checkout to execute the test suite.

## Showcase

![demo3](https://user-images.githubusercontent.com/29136904/191626246-ce0cc0c5-4b41-49e3-9cb7-4b1867ab0dcb.png)
![info](https://user-images.githubusercontent.com/29136904/191624942-3d75ef87-35cf-434e-848e-3e7cd5ce2ad0.png)

## Thanks to all contributors

<a href="https://github.com/pawelborkar/sonarvim/graphs/contributors">
  <img src="https://contrib.rocks/image?repo=pawelborkar/sonarvim" />
</a>
