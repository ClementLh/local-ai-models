param(
    [Parameter(Mandatory = $true)]
    [string]$ModelPath,
    [string]$ServerPath = "C:\IA\llama.cpp\llama-server.exe",
    [int]$ContextSize = 8192,
    [int]$Threads = 6,
    [int]$Port = 9931
)
$ErrorActionPreference = "Stop"
if (-not (Test-Path -LiteralPath $ModelPath -PathType Leaf)) { throw "Model file not found: $ModelPath" }
if (-not (Test-Path -LiteralPath $ServerPath -PathType Leaf)) { throw "llama-server.exe not found: $ServerPath" }
if ($ContextSize -lt 1024) { throw "ContextSize must be at least 1024." }
if ($Threads -lt 1) { throw "Threads must be at least 1." }
Write-Host "Starting local llama.cpp server"
Write-Host "Model:   $ModelPath"
Write-Host "Context: $ContextSize"
Write-Host "Threads: $Threads"
Write-Host "API:     http://127.0.0.1:$Port/v1"
Write-Host "Press Ctrl+C to stop."
& $ServerPath --model $ModelPath --ctx-size $ContextSize --threads $Threads --n-gpu-layers 0 --host 127.0.0.1 --port $Port
