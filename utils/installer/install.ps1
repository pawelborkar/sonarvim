$ErrorActionPreference = "Stop" # exit when command fails
if ($PSVersionTable.PSVersion -lt [version]'7.1') {
    Write-Error "PowerShell 7.1 or later is required. Install it with 'winget install --id Microsoft.PowerShell --source winget', then run this installer with pwsh."
}

# set script variables
if ($null -eq $LV_BRANCH) {
    $LV_BRANCH = "main"
}
if ($null -eq $INSTALL_PREFIX) {
    $INSTALL_PREFIX = "$HOME\.local"
}

if ($null -eq $env:XDG_DATA_HOME) {
    $env:XDG_DATA_HOME = $env:APPDATA
}
if ($null -eq $env:XDG_CONFIG_HOME) {
    $env:XDG_CONFIG_HOME = $env:LOCALAPPDATA
}
if ($null -eq $env:XDG_CACHE_HOME) {
    $env:XDG_CACHE_HOME = $env:TEMP
}

if ($null -eq $env:LUNARVIM_RUNTIME_DIR) {
    $env:LUNARVIM_RUNTIME_DIR = "$env:XDG_DATA_HOME\lunarvim"
}
if ($null -eq $env:LUNARVIM_CONFIG_DIR) {
    $env:LUNARVIM_CONFIG_DIR = "$env:XDG_CONFIG_HOME\lvim"
}
if ($null -eq $env:LUNARVIM_CACHE_DIR) {
    $env:LUNARVIM_CACHE_DIR = "$env:XDG_CACHE_HOME\lvim"
}
if ($null -eq $env:LUNARVIM_BASE_DIR) {
    $env:LUNARVIM_BASE_DIR = "$env:LUNARVIM_RUNTIME_DIR\lvim"
}

$__lvim_dirs = (
    $env:LUNARVIM_BASE_DIR,
    $env:LUNARVIM_RUNTIME_DIR,
    $env:LUNARVIM_CONFIG_DIR,
    $env:LUNARVIM_CACHE_DIR
)

function __add_separator($div_width) {
    "-" * $div_width
    Write-Output ""
}

function msg($text){
    Write-Output $text
    __add_separator "80"
}

function main($cliargs) {
    $assumeYes = $cliargs.Contains("--yes") -or $cliargs.Contains("-y")

    print_logo

    verify_lvim_dirs

    if ($cliargs.Contains("--overwrite")) {
        Write-Output "!!Warning!! -> Removing all lunarvim related config because of the --overwrite flag"
        if (-not $assumeYes) {
            $answer = Read-Host "Would you like to continue? [y]es or [n]o "
            if ("$answer" -ne "y" -and "$answer" -ne "Y") {
                exit 1
            }
        }
        uninstall_lvim
    }
    if ($cliargs.Contains("--local") -or $cliargs.Contains("--testing")) {
        msg "Using local SonarVim installation"
        local_install $assumeYes
        exit
    }

    msg "Checking dependencies.."
    check_system_deps $assumeYes

    if ($assumeYes) {
        install_nodejs_deps $assumeYes
        install_python_deps $assumeYes
    }
    else {
        $answer = Read-Host "Would you like to check lunarvim's NodeJS dependencies? [y]es or [n]o (default: no) "
        if ("$answer" -eq "y" -or "$answer" -eq "Y") {
            install_nodejs_deps $assumeYes
        }

        $answer = Read-Host "Would you like to check lunarvim's Python dependencies? [y]es or [n]o (default: no) "
        if ("$answer" -eq "y" -or "$answer" -eq "Y") {
            install_python_deps $assumeYes
        }
    }


    if (Test-Path "$env:LUNARVIM_BASE_DIR\init.lua" ) {
        msg "Updating SonarVim"
        validate_lunarvim_files
    }
    else {
        msg "Cloning Lunarvim"
        clone_lvim
        setup_lvim $assumeYes
    }
}

function print_missing_dep_msg($dep) {
    Write-Output "[ERROR]: Unable to find dependency [$dep]"
    Write-Output "Please install it first and re-run the installer."
}

$winget_package_matrix=@{"git" = "Git.Git"; "nvim" = "Neovim.Neovim"; "make" = "GnuWin32.Make"; "node" = "OpenJS.NodeJS"; "pip" = "Python.Python.3.11"}
$winget_additional_arguments_matrix=@{"git" = "--source winget --interactive"; "nvim" = "--interactive"; "make" = "--interactive"; "node" = ""; "pip" = ""}

$scoop_package_matrix=@{"git" = "git"; "nvim" = "neovim"; "make" = "make"; "node" = "nodejs"; "pip" = "python"}

function install_system_package($dep, $assumeYes = $false) {
    # Make installers sometimes have a problem when adding make to path
    Write-Output "WARNING: Preparing 'make' installation. The make directory ('C:\Program Files (x86)\GnuWin32\bin') might not be added to the PATH by the installer, and you might have to manually to the PATH!"
    if (Get-Command -Name "winget" -ErrorAction SilentlyContinue) {
        Write-Output "Attempting to install dependency [$dep] with winget"

        $command="winget"
        $command_arguments = "-e --id $($winget_package_matrix[$dep]) $($winget_additional_arguments_matrix[$dep])".Trim() -split ' '
        if ($assumeYes) {
            $command_arguments = @($command_arguments | Where-Object { $_ -ne "--interactive" })
            $command_arguments += @("--silent", "--accept-package-agreements", "--accept-source-agreements", "--disable-interactivity")
        }
    }
    elseif (Get-Command -Name "scoop" -ErrorAction SilentlyContinue) {
        Write-Output "Attempting to install dependency [$dep] with scoop"
        # TODO: check if it's fine to not run it with --global
        $command = "scoop"
        $command_arguments = "$($scoop_package_matrix[$dep])".Trim() -split ' '
    }
    else {
        print_missing_dep_msg "$dep"
        exit 1
    }

    try {
      & $command install $command_arguments
      # Refresh the path after installation
      $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
     } catch {
      Write-Output "An error occurred: $_"
      exit 1
    }
}

function check_system_dep($dep, $assumeYes = $false) {
    try {
        Get-Command -Name $dep -ErrorAction Stop | Out-Null
    }
    catch {
        install_system_package "$dep" $assumeYes
    }
}

function check_system_deps($assumeYes = $false) {
    check_system_dep "git" $assumeYes
    check_system_dep "nvim" $assumeYes
    check_system_dep "make" $assumeYes
}

function install_nodejs_deps($assumeYes = $false) {
    $dep = "node"
    try {
        check_system_dep "$dep" $assumeYes
        Invoke-Command -ScriptBlock { npm install --global neovim tree-sitter-cli } -ErrorAction Break
    }
    catch {
        print_missing_dep_msg "$dep"
    }
}

function install_python_deps($assumeYes = $false) {
    $dep = "pip"
    try {
        check_system_dep "$dep" $assumeYes
        Invoke-Command -ScriptBlock { python -m pip install --user pynvim } -ErrorAction Break
    }
    catch {
        print_missing_dep_msg "$dep"
    }
}

function backup_old_config() {
    $src = "$env:LUNARVIM_CONFIG_DIR"
    if (Test-Path $src) {
        New-Item "$src.old" -ItemType Directory -Force | Out-Null
        Copy-Item -Force -Recurse "$src\*" "$src.old\." | Out-Null
    }
    msg "Backup operation complete"
}


function local_install($assumeYes = $false) {
    verify_lvim_dirs
    $repoDir = git rev-parse --show-toplevel
    $gitLocalCloneCmd = git clone --progress "$repoDir" "$env:LUNARVIM_BASE_DIR"
    Invoke-Command -ErrorAction Stop -ScriptBlock { $gitLocalCloneCmd; setup_lvim $assumeYes }
}

function clone_lvim() {
    try {
        $gitCloneCmd = git clone --progress --depth 1 --branch "$LV_BRANCH" `
                "https://github.com/pawelborkar/sonarvim.git" `
                "$env:LUNARVIM_BASE_DIR"
        Invoke-Command -ErrorAction Stop -ScriptBlock { $gitCloneCmd }
    }
    catch {
        msg "Failed to clone repository. Installation failed."
        exit 1		
    }
}

function setup_shim() {
    if ((Test-Path "$INSTALL_PREFIX\bin") -eq $false) {
        New-Item "$INSTALL_PREFIX\bin" -ItemType Directory | Out-Null
    }

    Copy-Item -Force "$env:LUNARVIM_BASE_DIR\utils\bin\lvim.ps1" "$INSTALL_PREFIX\bin\lvim.ps1"
}

function uninstall_lvim() {
    foreach ($dir in $__lvim_dirs) {
        if (Test-Path "$dir") {
            Remove-Item -Force -Recurse "$dir"
        }
    }
}

function verify_lvim_dirs() {
    foreach ($dir in $__lvim_dirs) {
        if ((Test-Path "$dir") -eq $false) {
            New-Item "$dir" -ItemType Directory | Out-Null
        }
    }
    backup_old_config
}


function setup_lvim($assumeYes = $false) {
    msg "Installing SonarVim launcher"
    setup_shim

    msg "Installing sample configuration"

    if (Test-Path "$env:LUNARVIM_CONFIG_DIR\config.lua") {
        Move-Item "$env:LUNARVIM_CONFIG_DIR\config.lua" "$env:LUNARVIM_CONFIG_DIR\config.lua.old"
    }

    New-Item -ItemType File -Path "$env:LUNARVIM_CONFIG_DIR\config.lua" | Out-Null

    $exampleConfig = "$env:LUNARVIM_BASE_DIR\utils\installer\config_win.example.lua"
    Copy-Item -Force "$exampleConfig" "$env:LUNARVIM_CONFIG_DIR\config.lua"

    Write-Host "Make sure to run `:Lazy sync` at first launch" -ForegroundColor Green

    create_alias $assumeYes

    msg "Thank you for installing SonarVim!"

    Write-Output "You can start it by running: $INSTALL_PREFIX\bin\lvim.ps1"
    Write-Output "Do not forget to use a font with glyphs (icons) support [https://github.com/ryanoasis/nerd-fonts]"
}


function validate_lunarvim_files() {
    Set-Alias lvim "$INSTALL_PREFIX\bin\lvim.ps1"
    try {
        $verify_version_cmd="if !empty(v:errmsg) | cquit | else | quit | endif"
        Invoke-Command -ScriptBlock { lvim --headless -c 'LvimUpdate' -c "$verify_version_cmd" } -ErrorAction SilentlyContinue
    }
    catch {
        Write-Output "Unable to guarantee data integrity while updating. Please run `:LvimUpdate` manually instead."
        exit 1
    }
    Write-Output "Your SonarVim installation is now up to date!"
}

function create_alias($assumeYes) {
    if (-not $assumeYes) {
        try {
            $answer = Read-Host $(`
                    "Would you like to create lvim and svim aliases inside your Powershell profile?`n" + `
                    "[y]es or [n]o (default: no)" )
        }
        catch {
            msg "Non-interactive mode detected. Skipping alias creation"
            return
        }

        if ("$answer" -ne "y" -and "$answer" -ne "Y") {
            return
        }
    }

    $lvim_bin="$INSTALL_PREFIX\bin\lvim.ps1"
    try {
        Get-Content $PROFILE -ErrorAction Stop | Out-Null
    }
    catch {
        New-Item -Path $PROFILE -ItemType "file" -Force
    }

    foreach ($name in @("lvim", "svim")) {
        $existing_command = Get-Command $name -ErrorAction SilentlyContinue
        if ($existing_command) {
            if ($existing_command.CommandType -eq "Alias" -and $existing_command.Definition -eq $lvim_bin) {
                Write-Output "Alias '$name' is already set."
            }
            else {
                Write-Warning "Command '$name' already exists and will not be replaced."
            }
            continue
        }

        Add-Content -Path $PROFILE -Value $("`r`nSet-Alias $name '$lvim_bin'")
    }

    Write-Host 'To use the aliases in this window reload your profile with: `. $PROFILE`' -ForegroundColor Green
}

function print_logo(){
    Write-Output "

		88\                                                   88\               
		88 |                                                  \__|              
		88 |88\   88\ 888888$\   888888\   888888\ 88\    88\ 88\ 888888\8888\  
		88 |88 |  88 |88  __88\  \____88\ 88  __88\\88\  88  |88 |88  _88  _88\ 
		88 |88 |  88 |88 |  88 | 888888$ |88 |  \__|\88\88  / 88 |88 / 88 / 88 |
		88 |88 |  88 |88 |  88 |88  __88 |88 |       \88$  /  88 |88 | 88 | 88 |
		88 |\888888  |88 |  88 |\888888$ |88 |        \$  /   88 |88 | 88 | 88 |
		\__| \______/ \__|  \__| \_______|\__|         \_/    \__|\__| \__| \__|

  "
}

main "$args"
