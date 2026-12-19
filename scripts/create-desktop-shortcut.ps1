param(
    [string]$BasePath
)

$ErrorActionPreference = "Stop"

# Resolve the installation folder from this script's location.
$RepoRoot = Split-Path $PSScriptRoot -Parent
if ([string]::IsNullOrWhiteSpace($BasePath)) {
    if ((Split-Path $RepoRoot -Leaf) -ieq "local-ai-models") {
        $BasePath = Split-Path $RepoRoot -Parent
    } else {
        $BasePath = $RepoRoot
    }
}
$BasePath = [System.IO.Path]::GetFullPath($BasePath)

$StartScript = Join-Path $RepoRoot "scripts\start-local-server.ps1"
if (-not (Test-Path -LiteralPath $StartScript -PathType Leaf)) {
    throw "Start script not found: $StartScript"
}
if (-not (Test-Path -LiteralPath $BasePath -PathType Container)) {
    throw "Installation folder not found: $BasePath"
}

$DesktopPath = [Environment]::GetFolderPath("Desktop")
if ([string]::IsNullOrWhiteSpace($DesktopPath) -or -not (Test-Path -LiteralPath $DesktopPath -PathType Container)) {
    throw "The current Windows desktop folder could not be resolved."
}

$PowerShellPath = Join-Path $env:WINDIR "System32\WindowsPowerShell\v1.0\powershell.exe"
if (-not (Test-Path -LiteralPath $PowerShellPath -PathType Leaf)) {
    throw "Windows PowerShell was not found: $PowerShellPath"
}

$ShortcutPath = Join-Path $DesktopPath "Start Local AI.lnk"
$Arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -BasePath "{1}"' -f $StartScript, $BasePath

$Shell = New-Object -ComObject WScript.Shell
$Shortcut = $Shell.CreateShortcut($ShortcutPath)
$Shortcut.TargetPath = $PowerShellPath
$Shortcut.Arguments = $Arguments
$Shortcut.WorkingDirectory = $BasePath
$Shortcut.Description = "Start the local llama.cpp AI server"
$Shortcut.WindowStyle = 1
$Shortcut.Save()

Write-Host ""
Write-Host "Desktop shortcut created:"
Write-Host "  $ShortcutPath"
Write-Host ""
Write-Host "Double-click 'Start Local AI' to start the server."
Write-Host "Keep its PowerShell window open while using Jan. Press Ctrl+C there to stop the server."
