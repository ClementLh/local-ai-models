param(
    [string]$BasePath,
    [string]$ModelPath,
    [string]$ServerPath,
    [int]$ContextSize = 8192,
    [int]$Threads = 6,
    [int]$Port = 9931
)

$ErrorActionPreference = "Stop"

# Resolve the repository from this script, not from caller-defined variables.
$RepoRoot = Split-Path $PSScriptRoot -Parent
if ([string]::IsNullOrWhiteSpace($BasePath)) {
    if ((Split-Path $RepoRoot -Leaf) -ieq "local-ai-models") {
        $BasePath = Split-Path $RepoRoot -Parent
    } else {
        $BasePath = $RepoRoot
    }
}
$BasePath = [System.IO.Path]::GetFullPath($BasePath)

if (-not (Test-Path -LiteralPath $BasePath -PathType Container)) {
    throw "Base folder not found: $BasePath"
}

Write-Host "Installation folder : $BasePath"
Write-Host "Repository          : $RepoRoot"

# Locate the assembled GGUF. Prefer Qwen when both supported models are present.
if ([string]::IsNullOrWhiteSpace($ModelPath)) {
    $ModelFiles = @(Get-ChildItem -LiteralPath $BasePath -Recurse -File -Filter "*.gguf" -ErrorAction SilentlyContinue)
    $Model = $ModelFiles | Where-Object { $_.Name -ieq "Qwen3-4B-Q4_K_M.gguf" } | Select-Object -First 1
    if (-not $Model) {
        $Model = $ModelFiles | Where-Object { $_.Name -ieq "granite-4.2-3b-Q4_K_M.gguf" } | Select-Object -First 1
    }
    if (-not $Model -and $ModelFiles.Count -eq 1) {
        $Model = $ModelFiles[0]
    }
    if (-not $Model) {
        if ($ModelFiles.Count -gt 1) {
            Write-Host "Several GGUF models were found:"
            $ModelFiles | ForEach-Object { Write-Host " - $($_.FullName)" }
            throw "Pass the model to use with -ModelPath."
        }
        throw "No assembled .gguf model was found under $BasePath. Reassemble the downloaded .part files first; the fragments cannot be used directly."
    }
    $ModelPath = $Model.FullName
} else {
    $ModelPath = [System.IO.Path]::GetFullPath($ModelPath)
}

if (-not (Test-Path -LiteralPath $ModelPath -PathType Leaf)) {
    throw "Model file not found: $ModelPath"
}
if ([System.IO.Path]::GetExtension($ModelPath) -ine ".gguf") {
    throw "The model must be an assembled .gguf file, not a split fragment."
}

# Locate llama-server.exe. If only the official CPU ZIP is present, extract it.
if ([string]::IsNullOrWhiteSpace($ServerPath)) {
    $Server = Get-ChildItem -LiteralPath $BasePath -Recurse -File -Filter "llama-server.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $Server) {
        $Zip = Get-ChildItem -LiteralPath $BasePath -Recurse -File -Filter "*llama*cpu*.zip" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($Zip) {
            $ExtractPath = Join-Path $BasePath "llama.cpp"
            New-Item -ItemType Directory -Force -Path $ExtractPath | Out-Null
            Write-Host "Extracting CPU runtime: $($Zip.FullName)"
            Expand-Archive -LiteralPath $Zip.FullName -DestinationPath $ExtractPath -Force
            $Server = Get-ChildItem -LiteralPath $ExtractPath -Recurse -File -Filter "llama-server.exe" -ErrorAction SilentlyContinue | Select-Object -First 1
        }
    }
    if (-not $Server) {
        throw "llama-server.exe was not found. Extract the official llama.cpp CPU ZIP under $BasePath, then run this script again."
    }
    $ServerPath = $Server.FullName
} else {
    $ServerPath = [System.IO.Path]::GetFullPath($ServerPath)
}

if (-not (Test-Path -LiteralPath $ServerPath -PathType Leaf)) {
    throw "llama-server.exe not found: $ServerPath"
}

Write-Host ""
Write-Host "Model  : $ModelPath"
Write-Host "Server : $ServerPath"
Write-Host "API    : http://127.0.0.1:$Port/v1"
Write-Host "Health : http://127.0.0.1:$Port/health"
Write-Host ""

# Launch the native executable directly. Do not invoke a second PowerShell
# script here: nested unsigned scripts may be blocked by execution policy.
$ModelAlias = [System.IO.Path]::GetFileNameWithoutExtension($ModelPath)
$ServerArguments = @(
    "--alias", $ModelAlias,
    "--model", $ModelPath,
    "--ctx-size", "$ContextSize",
    "--threads", "$Threads",
    "--n-gpu-layers", "0",
    "--reasoning", "off",
    "--host", "127.0.0.1",
    "--port", "$Port"
)

Write-Host "Starting llama.cpp directly (no nested PowerShell script)."
& $ServerPath @ServerArguments
