<#
Upgrade by hand (Upgrade.zip): run this once, after the files are copied over the site and before the site is opened.

    powershell -ExecutionPolicy Bypass -File Install\Update-WebConfig.ps1

New library versions come with the files, but the site's web.config still points at the old ones, so the site answers
"Could not load file or assembly" and the upgrade wizard cannot open. This script sets each existing bindingRedirect to
the version of the DLL that is in bin. It changes nothing else and keeps a copy of web.config in App_Data.
The upgrade from the Persona Bar (CoreUpgrade.zip) does this by itself.
#>
param([string]$Site = (Split-Path -Parent $PSScriptRoot))
$ErrorActionPreference = 'Stop'
$Site = (Resolve-Path -LiteralPath $Site).ProviderPath
$file = Join-Path $Site 'web.config'
if (-not (Test-Path -LiteralPath $file) -or -not (Test-Path -LiteralPath (Join-Path $Site 'bin\DotNetNuke.dll'))) { throw "This is not the root of a DNN site: $Site" }
$xml = New-Object System.Xml.XmlDocument
$xml.PreserveWhitespace = $true
$xml.Load($file)
$changed = 0
foreach ($node in $xml.SelectNodes("//*[local-name()='dependentAssembly']")) {
    $identity = $node.SelectSingleNode("*[local-name()='assemblyIdentity']")
    $redirect = $node.SelectSingleNode("*[local-name()='bindingRedirect']")
    if (-not $identity -or -not $redirect) { continue }
    $dll = Join-Path $Site ('bin\' + $identity.GetAttribute('name') + '.dll')
    if (-not (Test-Path -LiteralPath $dll)) { continue }
    $assembly = [Reflection.AssemblyName]::GetAssemblyName($dll)
    $token = (($assembly.GetPublicKeyToken() | ForEach-Object { $_.ToString('x2') }) -join '')
    if ($token -ne $identity.GetAttribute('publicKeyToken')) { continue }
    $new = $assembly.Version
    $old = $redirect.GetAttribute('newVersion')
    if ($old -eq "$new") { continue }
    $range = $redirect.GetAttribute('oldVersion').Split('-')
    if ($range.Count -eq 2 -and [version]$range[1] -lt $new) { $redirect.SetAttribute('oldVersion', $range[0] + '-' + $new) }
    $redirect.SetAttribute('newVersion', "$new")
    "$($identity.GetAttribute('name')): $old to $new"
    $changed++
}
if ($changed) {
    $copy = Join-Path $Site ('App_Data\web.config.before-upgrade-' + (Get-Date).ToString('yyyyMMdd-HHmmss', [Globalization.CultureInfo]::InvariantCulture) + '.config')
    Copy-Item -LiteralPath $file -Destination $copy
    $xml.Save($file)
    "web.config updated: $changed. Copy of the old file: $copy"
}
else { 'web.config is already right.' }
'Now open /Install/UpgradeWizard.aspx and sign in as superuser.'
