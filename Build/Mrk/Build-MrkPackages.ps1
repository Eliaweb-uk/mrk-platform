param(
    [string]$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
)

$ErrorActionPreference = 'Stop'
$release = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'upstream.json') -Raw | ConvertFrom-Json
$ver = $release.fileVersion

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$artifacts = Join-Path $Root 'Artifacts-MRK'
$platform = $release.platformVersion
# 10.5.0 is written as 10.05.00 in the names of the nested extension packages.
$padded = '{0:00}.{1:00}.{2:00}' -f ([version]$platform).Major, ([version]$platform).Minor, ([version]$platform).Build
# The untouched DNN release this edition is built on: the two ZIPs of its GitHub release, checked against upstream.json.
$upstream = Join-Path $Root '_upstream'
$officialInstall = Join-Path $upstream "DNN_Platform_${platform}_Install.zip"
$officialUpgrade = Join-Path $upstream "DNN_Platform_${platform}_Upgrade.zip"
foreach ($pair in @(@($officialInstall, $release.installSha256), @($officialUpgrade, $release.upgradeSha256))) {
    if (-not (Test-Path -LiteralPath $pair[0])) { throw "Required package was not found: $($pair[0])" }
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $pair[0]).Hash -ne $pair[1]) {
        throw "The base package differs from the pinned DNN $platform release: $($pair[0])"
    }
}
$installRelease = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_Install.zip"
$upgradeOutput = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_CoreUpgrade.zip"
$website = Join-Path $Root 'DNN Platform\Website'
# Files of this edition that do not come from the website source (right-to-left styles, fonts, starter templates).
# Everything else is taken from the official packages, so a new DNN release is never overwritten by an older file.
$overlay = Join-Path $PSScriptRoot 'Overlay'
[System.IO.Directory]::CreateDirectory($artifacts) | Out-Null

$work = Join-Path ([System.IO.Path]::GetTempPath()) ('mrk-package-' + [Guid]::NewGuid().ToString('N'))
$installStage = Join-Path $work 'install'
$upgradeStage = Join-Path $work 'upgrade'

function Expand-Zip([string]$zip, [string]$destination) {
    [System.IO.Directory]::CreateDirectory($destination) | Out-Null
    [System.IO.Compression.ZipFile]::ExtractToDirectory($zip, $destination)
}

function Compress-Directory([string]$source, [string]$destination) {
    if (Test-Path -LiteralPath $destination) {
        Remove-Item -LiteralPath $destination -Force
    }

    [System.IO.Compression.ZipFile]::CreateFromDirectory(
        $source,
        $destination,
        [System.IO.Compression.CompressionLevel]::Optimal,
        $false)
}

function Copy-MrkOverlay([string]$stage) {
    Get-ChildItem -LiteralPath $overlay -Recurse -File | ForEach-Object {
        $target = Join-Path $stage $_.FullName.Substring($overlay.Length).TrimStart('\')
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
        Copy-Item -LiteralPath $_.FullName -Destination $target -Force
    }
    # Website files that MRK changed in the source itself.
    foreach ($file in @('ErrorPage.aspx','apple-touch-icon.png','favicon-32x32.png','images\eliaweb-mark.png','admin\Modules\Modulesettings.ascx','Install\Install.htm','Install\Install.template.htm','Install\UnderConstruction.template.htm','Install\App_LocalResources\Locales.xml','Install\App_LocalResources\Installwizard.aspx.resx','Install\App_LocalResources\UpgradeWizard.aspx.resx')) {
        $target = Join-Path $stage $file
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
        Copy-Item -LiteralPath (Join-Path $website $file) -Destination $target -Force
    }
    $languages = Join-Path $stage 'Install\Language'
    [System.IO.Directory]::CreateDirectory($languages) | Out-Null
    Copy-Item -Path (Join-Path $website 'Install\Language\Platform.Core.*.resources') -Destination $languages -Force
}

function Update-ResourcesPackage(
    [string]$package,
    [string]$sourceRoot,
    [string[]]$files) {
    $packageWork = Join-Path $work ('package-' + [Guid]::NewGuid().ToString('N'))
    $packageStage = Join-Path $packageWork 'package'
    $resourcesStage = Join-Path $packageWork 'resources'
    Expand-Zip $package $packageStage

    $resourcesZip = Join-Path $packageStage 'Resources.zip'
    Expand-Zip $resourcesZip $resourcesStage
    foreach ($relative in $files) {
        $source = Join-Path $sourceRoot ($relative.Replace('/', '\'))
        if (-not (Test-Path -LiteralPath $source)) {
            throw "MRK resource was not found: $source"
        }

        $target = Join-Path $resourcesStage ($relative.Replace('/', '\'))
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }

    Compress-Directory $resourcesStage $resourcesZip
    if ((Split-Path -Leaf $package) -like 'Dnn.PersonaBar.UI_*') {
        # MRK: Persona Bar root items include the Eliaweb group (Dnn.PersonaBar.Library PersonaBarContainer).
        Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\bin\Dnn.PersonaBar.Library.dll') -Destination (Join-Path $packageStage 'bin\Dnn.PersonaBar.Library.dll') -Force
    }
    $replacement = "$package.new"
    Compress-Directory $packageStage $replacement
    Move-Item -LiteralPath $replacement -Destination $package -Force
}

function Add-StylesToResourcesPackage(
    [string]$package,
    [string]$marker,
    [string]$styles) {
    $packageWork = Join-Path $work ('package-' + [Guid]::NewGuid().ToString('N'))
    $packageStage = Join-Path $packageWork 'package'
    $resourcesStage = Join-Path $packageWork 'resources'
    Expand-Zip $package $packageStage

    $resourcesZip = Join-Path $packageStage 'Resources.zip'
    Expand-Zip $resourcesZip $resourcesStage
    Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\bin\Dnn.PersonaBar.Extensions.dll') -Destination (Join-Path $packageStage 'bin\Dnn.PersonaBar.Extensions.dll') -Force
    # Base English texts of the Prompt help.
    Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\admin\personaBar\Dnn.Prompt\App_LocalResources\Prompt.resx') -Destination (Join-Path $resourcesStage 'Dnn.Prompt\App_LocalResources\Prompt.resx') -Force
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    Get-ChildItem -LiteralPath $resourcesStage -Recurse -File -Filter '*.css' | Where-Object {
        $relative = $_.FullName.Substring($resourcesStage.Length).TrimStart('\').Replace('\', '/')
        $relative -match '^Dnn\.[^/]+/css/.+\.css$'
    } | ForEach-Object {
        $current = [System.IO.File]::ReadAllText($_.FullName)
        if (-not $current.Contains($marker)) {
            [System.IO.File]::AppendAllText($_.FullName, "`r`n$styles`r`n", $utf8NoBom)
        }
    }

    Compress-Directory $resourcesStage $resourcesZip
    if ((Split-Path -Leaf $package) -like 'Dnn.PersonaBar.UI_*') {
        # MRK: Persona Bar root items include the Eliaweb group (Dnn.PersonaBar.Library PersonaBarContainer).
        Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\bin\Dnn.PersonaBar.Library.dll') -Destination (Join-Path $packageStage 'bin\Dnn.PersonaBar.Library.dll') -Force
    }
    $replacement = "$package.new"
    Compress-Directory $packageStage $replacement
    Move-Item -LiteralPath $replacement -Destination $package -Force
}

function Copy-LatestCoreBinaries([string]$stage) {
    Copy-Item -LiteralPath (Join-Path $website 'favicon.ico') -Destination (Join-Path $stage 'favicon.ico') -Force
    Copy-Item -LiteralPath (Join-Path $website 'favicon.ico') -Destination (Join-Path $stage 'images\eliaweb-site.ico') -Force
    foreach ($file in @('InstallWizard.aspx','UpgradeWizard.aspx','MrkWizard.css')) {
        Copy-Item -LiteralPath (Join-Path $website "Install\$file") -Destination (Join-Path $stage "Install\$file") -Force
    }
    # Wizard fonts (Inter + Vazirmatn, OFL) are only requested by MrkWizard.css.
    $fontStage = Join-Path $stage 'Install\fonts'
    [System.IO.Directory]::CreateDirectory($fontStage) | Out-Null
    Copy-Item -Path (Join-Path $website 'Install\fonts\*') -Destination $fontStage -Force
    # Base English texts that MRK added to; the DNN release has the old files.
    foreach ($file in @('Prompt.resx','SharedResources.resx')) {
        Copy-Item -LiteralPath (Join-Path $website "App_GlobalResources\$file") -Destination (Join-Path $stage "App_GlobalResources\$file") -Force
    }
    & python (Join-Path $PSScriptRoot 'localize_home.py') $stage $Root
    if ($LASTEXITCODE) { throw 'Starter template preparation failed.' }
    $localeSource = Join-Path $Root 'Localization\MRK-10.4.1.2'
    $releaseMetadata=Join-Path $stage 'App_Data\MRK-release.json'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'upstream.json') -Destination $releaseMetadata -Force
    $deployLocalizations = @()
    if ($stage -eq $upgradeStage) { $deployLocalizations = @('--deploy') }
    & python (Join-Path $PSScriptRoot 'pack_locales.py') --root $Root --stage $stage --locales (Join-Path $localeSource 'UI') --demo (Join-Path $localeSource 'Demo') --exports (Join-Path $artifacts "LanguagePacks-$ver") @deployLocalizations
    if ($LASTEXITCODE) { throw 'Language pack generation failed.' }
    foreach ($file in @('DotNetNuke.dll','DotNetNuke.Web.dll','DotNetNuke.HttpModules.dll','DotNetNuke.Website.dll','DotNetNuke.WebControls.dll','DotNetNuke.WebUtility.dll','System.Web.Http.dll','System.Web.Http.WebHost.dll','System.Net.Http.Formatting.dll')) {
        $source = Join-Path $website "bin\$file"
        $target = Join-Path $stage "bin\$file"
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
    # Argon2id membership provider (MRK R5+). DotNetNuke.dll references it for the password history.
    $argon = Join-Path $website 'bin\Mrk.Security.Membership.dll'
    if (-not (Test-Path -LiteralPath $argon)) {
        $argon = Join-Path $Root 'DNN Platform\Providers\MembershipProviders\Mrk.Security.Membership\bin\Release\net472\Mrk.Security.Membership.dll'
    }
    if (-not (Test-Path -LiteralPath $argon)) { throw "Mrk.Security.Membership.dll was not built: $argon" }
    Copy-Item -LiteralPath $argon -Destination (Join-Path $stage 'bin\Mrk.Security.Membership.dll') -Force
}

function Copy-PersonaBarAssetsToWebsiteStage(
    [string]$stage,
    [string]$sourceRoot,
    [string[]]$files) {
    $targetRoot = Join-Path $stage 'DesktopModules\Admin\Dnn.PersonaBar'
    foreach ($relative in $files) {
        $source = Join-Path $sourceRoot ($relative.Replace('/', '\'))
        if (-not (Test-Path -LiteralPath $source)) {
            throw "MRK Persona Bar asset was not found: $source"
        }

        $target = Join-Path $targetRoot ($relative.Replace('/', '\'))
        [System.IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
}

try {
    Expand-Zip $officialInstall $installStage
    Copy-MrkOverlay $installStage
    Copy-LatestCoreBinaries $installStage
    Copy-Item -LiteralPath (Join-Path $website 'Install\DotNetNuke.install.config.resources') -Destination (Join-Path $installStage 'Install\DotNetNuke.install.config.resources') -Force
    Copy-Item -LiteralPath (Join-Path $website 'Install\InstallWizard.aspx.cs') -Destination (Join-Path $installStage 'Install\InstallWizard.aspx.cs') -Force
    $configPath = Join-Path $installStage 'web.config'
    $config = [xml]::new()
    $config.PreserveWhitespace = $true
    $config.Load($configPath)
    $config.SelectSingleNode('/configuration/connectionStrings/add[@name="SiteSqlServer"]').SetAttribute('connectionString','Data Source=;Integrated Security=True')
    # New sites store passwords as Argon2id (OWASP m=19 MiB, t=2, p=1).
    $membership = $config.SelectSingleNode('/configuration/system.web/membership/providers/add[@name="AspNetSqlMembershipProvider"]')
    if ($null -eq $membership) { throw 'The membership provider entry was not found in web.config.' }
    $membership.SetAttribute('type','Mrk.Security.Membership.Argon2SqlMembershipProvider, Mrk.Security.Membership')
    # Minimum password length 8 (NIST SP 800-63B / NCSC); the provider also enforces this floor at runtime.
    if ([int]$membership.GetAttribute('minRequiredPasswordLength') -lt 8) { $membership.SetAttribute('minRequiredPasswordLength','8') }
    # No persistent anonymous-visitor cookie before consent (PECR); nothing in MRK uses Request.AnonymousID.
    $anon = $config.SelectSingleNode('/configuration/system.web/anonymousIdentification')
    if ($null -ne $anon) { $anon.SetAttribute('enabled','false') }
    # Uploads up to 200 MB (videos, client packs).
    $config.SelectSingleNode('/configuration/system.webServer/security/requestFiltering/requestLimits').SetAttribute('maxAllowedContentLength','209715200')
    $config.SelectSingleNode('/configuration/system.web/httpRuntime').SetAttribute('maxRequestLength','204800')
    $machineKey = $config.SelectSingleNode('/configuration/system.web/machineKey')
    $machineKey.SetAttribute('validation','HMACSHA256')
    $machineKey.SetAttribute('decryption','AES')
    $machineKey.SetAttribute('validationKey','AutoGenerate,IsolateApps')
    $machineKey.SetAttribute('decryptionKey','AutoGenerate,IsolateApps')
    # R3: static and dynamic compression (ignored by IIS when the module is not installed) and
    # two response headers that cost nothing. Existing values are never overwritten.
    $webServer = $config.SelectSingleNode('/configuration/system.webServer')
    if (-not $webServer.SelectSingleNode('urlCompression')) {
        $compression = $config.CreateElement('urlCompression')
        $compression.SetAttribute('doStaticCompression','true')
        $compression.SetAttribute('doDynamicCompression','true')
        [void]$webServer.AppendChild($compression)
    }
    $headers = $config.SelectSingleNode('/configuration/system.webServer/httpProtocol/customHeaders')
    if ($headers) {
        foreach ($pair in @(@('X-Content-Type-Options','nosniff'), @('Referrer-Policy','strict-origin-when-cross-origin'))) {
            if (-not $headers.SelectSingleNode("add[@name='$($pair[0])']")) {
                $header = $config.CreateElement('add')
                $header.SetAttribute('name',$pair[0])
                $header.SetAttribute('value',$pair[1])
                [void]$headers.AppendChild($header)
            }
        }
    }
    $config.Save($configPath)
    $editor = [IO.Compression.ZipFile]::OpenRead((Join-Path $installStage "Install\Provider\DNNConnect.CKEditorProvider_${padded}_Install.zip"))
    try {
        [IO.Compression.ZipFileExtensions]::ExtractToFile($editor.GetEntry('bin/DNNConnect.CKEditorProvider.dll'), (Join-Path $installStage 'bin\DNNConnect.CKEditorProvider.dll'), $true)
    } finally { $editor.Dispose() }
    foreach ($doc in 'LICENSE','NOTICE.md') { Copy-Item -LiteralPath (Join-Path $Root $doc) -Destination $installStage -Force }

    $personaRoot = Join-Path $Root 'Dnn.AdminExperience\Library\Dnn.PersonaBar.UI\admin\personaBar'
    $personaFiles = @('index.html', 'css/theme.css', 'css/main.css', 'css/personaBarContainer.css', 'images/eliaweb-mark.png', 'images/mrk-eliaweb.svg', 'scripts/mrk-pbt.js', 'Modules/Mrk.Eliaweb/MrkPages.html', 'Modules/Mrk.Eliaweb/scripts/MrkPages.js', 'Modules/Mrk.Eliaweb/css/MrkPages.css')
    Update-ResourcesPackage `
        (Join-Path $installStage "Install\Module\Dnn.PersonaBar.UI_${padded}_Install.zip") `
        $personaRoot `
        $personaFiles

    $formControlMarker = 'MRK Platform Persona Bar form controls'
    $formControlStyles = @'
/* MRK Platform Persona Bar form controls */
input.dnn-ui-common-single-line-input,
input[type="text"]:not([class*="tag-input"]):not([class*="token-input"]),
input[type="email"],
input[type="password"],
input[type="search"],
input[type="tel"],
input[type="url"],
input[type="number"] {
    box-sizing: border-box;
    max-width: 100%;
    padding-block: 8px !important;
    padding-inline: 12px !important;
}
textarea,
textarea.dnn-ui-common-multi-line-input {
    box-sizing: border-box;
    max-width: 100%;
    padding-block: 10px !important;
    padding-inline: 12px !important;
}
select {
    box-sizing: border-box;
    max-width: 100%;
}
.dnn-grid-system,
.dnn-grid-cell,
.dnn-ui-common-input-group,
.input-tooltip-container {
    min-width: 0;
    max-width: 100%;
}
'@
    Add-StylesToResourcesPackage `
        (Join-Path $installStage "Install\Module\Dnn.PersonaBar.Extensions_${padded}_Install.zip") `
        $formControlMarker `
        $formControlStyles

    $editBarRoot = Join-Path $Root 'Dnn.AdminExperience\EditBar\Dnn.EditBar.UI\editBar'
    Update-ResourcesPackage `
        (Join-Path $installStage "Install\Module\Dnn.EditBar.UI_${padded}_Install.zip") `
        $editBarRoot `
        @('css/theme.css', 'css/main.css')

    $skinPackage=Join-Path $installStage "Install\Skin\Aperture_${platform}_install.zip"
    $apertureStage=Join-Path $work 'aperture-package'
    $skinStage=Join-Path $work 'aperture-skin'
    Expand-Zip $skinPackage $apertureStage
    $skinArchive=Join-Path $apertureStage 'skin.zip'
    Expand-Zip $skinArchive $skinStage
    $includes=Join-Path $Root 'DNN Platform\Skins\Aperture\partials\_includes.ascx'
    Copy-Item -LiteralPath $includes -Destination (Join-Path $skinStage 'partials\_includes.ascx') -Force
    $skinCss=Join-Path $skinStage 'css/skin.min.css'
    $style=[IO.File]::ReadAllText($skinCss)
    $systemFont='font-family:var(--dnn-font-family,system-ui,-apple-system,"Segoe UI",Tahoma,Arial,sans-serif)'
    if(!$style.Contains('font-family:Ubuntu,Helvetica,sans-serif') -and !$style.Contains($systemFont)){throw 'Unexpected Aperture font declaration.'}
    [IO.File]::WriteAllText($skinCss,$style.Replace('font-family:Ubuntu,Helvetica,sans-serif',$systemFont))
    Compress-Directory $skinStage $skinArchive
    Compress-Directory $apertureStage $skinPackage
    $newInstall = Join-Path $work 'MRK-Install.zip'
    Compress-Directory $installStage $newInstall
    Move-Item -LiteralPath $newInstall -Destination $installRelease -Force

    # The upgrade starts from the official upgrade package; the nested packages that MRK changed come from the install stage.
    Expand-Zip $officialUpgrade $upgradeStage
    Copy-MrkOverlay $upgradeStage
    foreach ($folder in @('AuthSystem', 'JavaScriptLibrary', 'Library', 'Module', 'Provider', 'Skin')) {
        $source = Join-Path $installStage "Install\$folder"
        if (Test-Path -LiteralPath $source) {
            $target = Join-Path $upgradeStage "Install\$folder"
            [System.IO.Directory]::CreateDirectory($target) | Out-Null
            Get-ChildItem -LiteralPath $source -File | Copy-Item -Destination $target -Force
        }
    }

    Copy-LatestCoreBinaries $upgradeStage
    foreach($bundled in (Get-ChildItem -LiteralPath (Join-Path $installStage 'Install\Language') -File -Filter 'Platform.Core.*.resources')){
        Copy-Item -LiteralPath $bundled.FullName -Destination (Join-Path $upgradeStage "Install\Language\$($bundled.Name)") -Force
    }
    Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\bin\Dnn.PersonaBar.Extensions.dll') -Destination (Join-Path $upgradeStage 'bin\Dnn.PersonaBar.Extensions.dll') -Force
    Copy-Item -LiteralPath (Join-Path $Root 'Dnn.AdminExperience\Dnn.PersonaBar.Extensions\bin\Dnn.PersonaBar.Library.dll') -Destination (Join-Path $upgradeStage 'bin\Dnn.PersonaBar.Library.dll') -Force
    $livePartial=Join-Path $upgradeStage 'Portals\_default\Skins\Aperture\partials\_includes.ascx'
    [IO.Directory]::CreateDirectory((Split-Path -Parent $livePartial))|Out-Null
    Copy-Item -LiteralPath $includes -Destination $livePartial -Force
    $liveCss=Join-Path $upgradeStage 'Portals\_default\Skins\Aperture\css\skin.min.css'
    [IO.Directory]::CreateDirectory((Split-Path -Parent $liveCss))|Out-Null
    Copy-Item -LiteralPath $skinCss -Destination $liveCss -Force
    foreach ($doc in 'LICENSE','NOTICE.md','bin\DNNConnect.CKEditorProvider.dll') {
        Copy-Item -LiteralPath (Join-Path $installStage $doc) -Destination (Join-Path $upgradeStage $doc) -Force
    }

    # DNN 10.2+ validates core upgrades from Settings > Servers > System Info > Upgrades by reading the
    # DotNetNuke.dll file version. The official minimum version and exclusions of the DNN release stay as they are.
    $upgradeSettingsPath = Join-Path $upgradeStage 'App_Data\Upgrade\upgrade.json'
    $upgradeSettings = Get-Content -LiteralPath $upgradeSettingsPath -Raw | ConvertFrom-Json

    # A site may already have the same version of the Persona Bar package registered, so DNN may
    # correctly skip reinstalling a same-version nested extension during a core upgrade.
    # Place the admin-only assets at their final website paths as well. Extracting the MRK
    # upgrade package therefore applies visual fixes without requiring a fresh installation.
    Copy-PersonaBarAssetsToWebsiteStage $upgradeStage $personaRoot $personaFiles
    $adminExtension = Join-Path $installStage "Install\Module\Dnn.PersonaBar.Extensions_${padded}_Install.zip"
    $moduleStage = Join-Path $work 'deployed-extension'
    $deployed = Join-Path $work 'deployed-css'
    Expand-Zip $adminExtension $moduleStage
    Expand-Zip (Join-Path $moduleStage 'Resources.zip') $deployed
    foreach ($sheet in (Get-ChildItem -LiteralPath $deployed -File -Recurse -Filter '*.css')) {
        $relative = [IO.Path]::GetRelativePath($deployed, $sheet.FullName)
        if ($relative -match '^Dnn\.[^\\]+\\css\\') {
            $target = Join-Path $upgradeStage "DesktopModules\Admin\Dnn.PersonaBar\Modules\$relative"
            [IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
            Copy-Item -LiteralPath $sheet.FullName -Destination $target -Force
        }
    }
    $promptTexts = Join-Path $upgradeStage 'DesktopModules\Admin\Dnn.PersonaBar\Modules\Dnn.Prompt\App_LocalResources\Prompt.resx'
    [IO.Directory]::CreateDirectory((Split-Path -Parent $promptTexts)) | Out-Null
    Copy-Item -LiteralPath (Join-Path $deployed 'Dnn.Prompt\App_LocalResources\Prompt.resx') -Destination $promptTexts -Force
    $newUpgrade = Join-Path $work 'MRK-Upgrade.zip'
    Compress-Directory $upgradeStage $newUpgrade
    Move-Item -LiteralPath $newUpgrade -Destination $upgradeOutput -Force

    # Manual extraction cannot apply the Persona Bar's per-path exclusions.
    # Build a separate ZIP that physically omits those files.
    $manualUpgrade = Join-Path $artifacts "MRK_Platform_DNN_${ver}_Eliaweb_Upgrade.zip"
    $manualStage = Join-Path $work 'manual-upgrade'
    [IO.Directory]::CreateDirectory($manualStage) | Out-Null
    foreach ($item in (Get-ChildItem -LiteralPath $upgradeStage -File -Recurse)) {
        $rel = [IO.Path]::GetRelativePath($upgradeStage,$item.FullName).Replace('\','/')
        if (@($upgradeSettings.upgradeExclude | Where-Object { $rel.StartsWith($_,[StringComparison]::OrdinalIgnoreCase) }).Count) { continue }
        $target = Join-Path $manualStage $rel
        [IO.Directory]::CreateDirectory((Split-Path -Parent $target)) | Out-Null
        [IO.File]::Copy($item.FullName,$target)
    }
    # The wizard cannot open before the binding redirects of the old web.config match the new DLLs; CoreUpgrade does this itself.
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Update-WebConfig.ps1') -Destination (Join-Path $manualStage 'Install\Update-WebConfig.ps1')
    Compress-Directory $manualStage (Join-Path $work 'legacy.zip')
    Move-Item -LiteralPath (Join-Path $work 'legacy.zip') -Destination $manualUpgrade -Force
    $installHash = (Get-FileHash -LiteralPath $installRelease -Algorithm SHA256).Hash
    $upgradeHash = (Get-FileHash -LiteralPath $upgradeOutput -Algorithm SHA256).Hash
    @(
        "$installHash  $(Split-Path -Leaf $installRelease)",
        "$upgradeHash  $(Split-Path -Leaf $upgradeOutput)"
    ) | Set-Content -LiteralPath (Join-Path $artifacts 'SHA256SUMS.txt') -Encoding ascii
}
finally {
    $resolvedWork = [System.IO.Path]::GetFullPath($work)
    $resolvedTemp = [System.IO.Path]::GetFullPath([System.IO.Path]::GetTempPath())
    if ($resolvedWork.StartsWith($resolvedTemp, [StringComparison]::OrdinalIgnoreCase) -and
        (Test-Path -LiteralPath $resolvedWork)) {
        Remove-Item -LiteralPath $resolvedWork -Recurse -Force
    }
}
