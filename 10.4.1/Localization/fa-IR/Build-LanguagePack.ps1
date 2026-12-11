param(
    [string] $OutputPath = (Join-Path $PSScriptRoot '../../DNN Platform/Website/Install/Language/Platform.Core.fa-IR.resources')
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$resources = Join-Path $PSScriptRoot 'Resources'
$manifestPath = Join-Path $PSScriptRoot 'Platform.Core.fa-IR.dnn'
$manifest = [xml]::new()
$manifest.Load($manifestPath)
$package = $manifest.SelectSingleNode('/dotnetnuke/packages/package')
$languageFiles = $package.SelectSingleNode('components/component/languageFiles')

foreach ($previousFile in @($languageFiles.SelectNodes('languageFile'))) {
    [void]$languageFiles.RemoveChild($previousFile)
}

$resourcePaths = @(
    Get-ChildItem -LiteralPath $resources -Recurse -File -Filter '*.fa-IR.resx' |
        Sort-Object FullName | ForEach-Object {
            [pscustomobject]@{
                FullName = $_.FullName
                Entry = $_.FullName.Substring($resources.Length + 1).Replace('\', '/')
            }
        }
)
if ($resourcePaths.Count -eq 0) { throw 'No Persian resources were found.' }

$wizardDirectory = Join-Path $PSScriptRoot '../../DNN Platform/Website/Install/App_LocalResources'
$wizardPaths = @('Installwizard.aspx.fa-IR.resx', 'UpgradeWizard.aspx.fa-IR.resx') | ForEach-Object {
    [pscustomobject]@{ FullName = (Join-Path $wizardDirectory $_); Entry = "Install/App_LocalResources/$_" }
}
$sourcePaths = $resourcePaths + $wizardPaths

foreach ($resource in $sourcePaths) {
    $document = [xml]::new()
    $document.Load($resource.FullName)
    $names = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($item in $document.SelectNodes('/root/data')) {
        if (!$names.Add($item.GetAttribute('name')) -or !$item.SelectSingleNode('value')) {
            throw "Invalid or duplicate RESX entry in $($resource.Entry)."
        }
    }
    $languageFile = $manifest.CreateElement('languageFile')
    $folder = $manifest.CreateElement('path')
    $folder.InnerText = [IO.Path]::GetDirectoryName($resource.Entry).Replace('/', '\')
    [void]$languageFile.AppendChild($folder)
    $name = $manifest.CreateElement('name')
    $name.InnerText = [IO.Path]::GetFileName($resource.Entry)
    [void]$languageFile.AppendChild($name)
    [void]$languageFiles.AppendChild($languageFile)
}

$output = [IO.Path]::GetFullPath($OutputPath)
$temporary = "$output.$([Guid]::NewGuid().ToString('N')).tmp"
try {
    $archive = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $entry = $archive.CreateEntry('Platform.Core.fa-IR.dnn')
        $stream = $entry.Open()
        try { $manifest.Save($stream) } finally { $stream.Dispose() }
        foreach ($resource in $sourcePaths) {
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive, $resource.FullName, $resource.Entry, [IO.Compression.CompressionLevel]::Optimal)
        }
    }
    finally { $archive.Dispose() }
    Move-Item -LiteralPath $temporary -Destination $output -Force
}
finally {
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary }
}
Write-Output "Packaged $($sourcePaths.Count) Persian resource files in $output"
