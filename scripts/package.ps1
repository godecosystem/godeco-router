$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$addons = Join-Path $root 'godot\addons'
$godot = Join-Path $root 'godot'
$outputDir = Join-Path $root 'build'
$output = Join-Path $outputDir 'godeco-router-2.0.0-local.zip'

if (Test-Path -LiteralPath $output) {
    throw "Package already exists: $output. Remove it explicitly before rebuilding."
}
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::Open($output, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($file in (Get-ChildItem -LiteralPath $addons -File -Recurse | Sort-Object FullName)) {
        $entry = $file.FullName.Substring($godot.Length + 1).Replace('\', '/')
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $file.FullName, $entry) | Out-Null
    }
}
finally {
    $zip.Dispose()
}
Write-Output "Created local candidate: $output"
