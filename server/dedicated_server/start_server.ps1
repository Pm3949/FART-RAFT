param(
    [int]$Port = 7777,
    [string]$GodotExe = "Godot_v4.7.2-stable_win64.exe"
)

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Write-Host "Starting FART RAFT Dedicated Server on UDP port $Port..."
& $GodotExe --headless --path $RepoRoot -- --server --port=$Port
