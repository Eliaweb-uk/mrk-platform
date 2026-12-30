param(
    [string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
)

$ErrorActionPreference = 'Stop'
$release = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'upstream.json') -Raw | ConvertFrom-Json
$ver = $release.fileVersion

Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression

$artifacts = Join-Path $Root 'Artifacts-MRK'
$website = Join-Path $Root 'DNN Platform\Website'
$personaRoot = Join-Path $Root 'Dnn.AdminExperience\Library\Dnn.PersonaBar.UI\admin\personaBar'
$installPackage = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_Install.zip"
$output = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_ManualHotfix.zip"
$work = Join-Path ([System.IO.Path]::GetTempPath()) ('mrk-hotfix-' + [Guid]::NewGuid().ToString('N'))

try {
    # Source actual release files from the same tested upgrade package.
    $corePackage = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_CoreUpgrade.zip"
    $archive = [IO.Compression.ZipFile]::OpenRead($corePackage)
    try {
        foreach ($entry in $archive.Entries) {
            $name = $entry.FullName.Replace('\','/')
            if ($name -notmatch '^bin/(Mrk\.Security\.Membership|DotNetNuke(|\.Web|\.HttpModules|\.Website|\.WebUtility|\.WebControls)|System\.Web\.Http(|\.WebHost)|System\.Net\.Http\.Formatting|Dnn\.PersonaBar\.(?:Extensions|Library)|DNNConnect\.CKEditorProvider)\.dll$' -and
                $name -notmatch '^Install/(UpgradeWizard\.aspx|MrkWizard\.css|fonts/[\w.-]+\.(?:woff2|txt|config)|App_LocalResources/UpgradeWizard\.aspx(?:\.[\w-]+)?\.resx)$' -and
                $name -notmatch '^Portals/_default/Default Website\.template(\.[\w-]+\.resx)?$' -and
                $name -notmatch '^DesktopModules/Admin/Dnn\.PersonaBar/(index\.html|images/(?:eliaweb-mark\.png|mrk-eliaweb\.svg)|scripts/mrk-pbt\.js|Modules/Mrk\.Eliaweb/.+|(?:css|Modules)/.+\.css)$' -and
                $name -notmatch '^(App_GlobalResources/(Prompt(\.[\w-]+)?|SharedResources)|DesktopModules/Admin/Dnn\.PersonaBar/Modules/Dnn\.Prompt/App_LocalResources/Prompt(\.[\w-]+)?)\.resx$' -and
                $name -notmatch '^(favicon\.ico|images/eliaweb-site\.ico|Portals/_default/Skins/Aperture/(partials/_includes\.ascx|css/skin\.min\.css)|admin/Modules/Modulesettings\.ascx|LICENSE|NOTICE\.md|Licenses/.+)$') { continue }
            $target=Join-Path $work $name
            [IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$target,$true)
        }
    } finally { $archive.Dispose() }

    (@'
MRK Platform (DNN) $ver manual hotfix by Eliaweb

1. Back up the website files and database.
2. Stop the website application pool.
3. Extract this archive directly over the DNN website root and overwrite files.
4. Start/recycle the application pool.
5. Open the canonical domain and hard-refresh the browser.

The hotfix updates the runtime, upgrade wizard, starter template and administration styles for MRK Platform 10.5.0 installations. Existing published content stays in the database.
'@).Replace('$ver', $ver) | Set-Content -LiteralPath (Join-Path $work 'README-MRK-Hotfix.txt') -Encoding utf8NoBOM

    if (Test-Path -LiteralPath $output) {
        Remove-Item -LiteralPath $output -Force
    }

    [System.IO.Compression.ZipFile]::CreateFromDirectory(
        $work,
        $output,
        [System.IO.Compression.CompressionLevel]::Optimal,
        $false)

    & python (Join-Path $PSScriptRoot 'panel_package.py') $artifacts
    if($LASTEXITCODE){throw 'Panel update packaging failed.'}
    $hashFile = Join-Path $artifacts 'SHA256SUMS.txt'
    $packageNames = @(
        "MRK_Platform_DNN_${ver}_Eliaweb_Install.zip",
        "MRK_Platform_DNN_${ver}_Eliaweb_CoreUpgrade.zip",
        "MRK_Platform_DNN_${ver}_Eliaweb_Upgrade.zip",
        "MRK_Platform_DNN_${ver}_Eliaweb_ManualHotfix.zip",
        "MRK_Platform_DNN_${ver}_Eliaweb_PanelUpdate.zip"
    )
    $hashLines = foreach ($packageName in $packageNames) {
        $packagePath = Join-Path $artifacts $packageName
        if (Test-Path -LiteralPath $packagePath) {
            "$(Get-FileHash -LiteralPath $packagePath -Algorithm SHA256 | Select-Object -ExpandProperty Hash)  $packageName"
        }
    }

    $hashLines | Set-Content -LiteralPath $hashFile -Encoding ascii
}
finally {
    $resolvedWork = [System.IO.Path]::GetFullPath($work)
    $resolvedTemp = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    if ($resolvedWork.StartsWith($resolvedTemp, [StringComparison]::OrdinalIgnoreCase) -and
        (Test-Path -LiteralPath $resolvedWork)) {
        Remove-Item -LiteralPath $resolvedWork -Recurse -Force
    }
}
