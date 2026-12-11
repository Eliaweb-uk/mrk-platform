param([string]$Package,[string]$Culture,[int]$Port,[string]$PreviousCore,[string]$UpgradePackage,[string]$WizardCulture=$Culture,[switch]$FromPreviousInstall,[ValidatePattern('^[a-zA-Z0-9_]*$')][string]$ObjectQualifier='')
$ErrorActionPreference='Stop'
$runId=[Guid]::NewGuid().ToString('N').Substring(0,10)
$testRoot=Join-Path ([IO.Path]::GetTempPath()) "mrk-qa-$Culture-$runId"
$site=Join-Path $testRoot 'site'
$db="MrkQA_$runId"
$server='(localdb)\EliawebDnn1041Test'
$base="http://localhost:$Port/"
$wizard=$base+'Install/InstallWizard.aspx'
[IO.Directory]::CreateDirectory($testRoot) | Out-Null
Write-Output "QA folder $testRoot"
[IO.Compression.ZipFile]::ExtractToDirectory($Package,$site)
& sqlcmd -S $server -E -C -b -Q "CREATE DATABASE [$db]"
if ($LASTEXITCODE) {throw 'LocalDB setup failed'}
if($FromPreviousInstall){
    # The old release probes its packaged SQL Express instance before it shows the form.
    $cfg=Join-Path $site 'web.config'
    $document=[xml](Get-Content -LiteralPath $cfg -Raw)
    $connection=$document.SelectSingleNode('/configuration/connectionStrings/add[@name="SiteSqlServer"]')
    $connection.SetAttribute('connectionString',"Data Source=$server;Initial Catalog=$db;Integrated Security=True;Connect Timeout=5")
    $document.Save($cfg)
}
$iisConfig=Join-Path $testRoot 'applicationhost.config'
$hostConfig=[xml](Get-Content -Raw 'C:/Program Files/IIS Express/config/templates/PersonalWebServer/applicationhost.config')
$web=$hostConfig.SelectSingleNode('/configuration/system.applicationHost/sites/site[@name="WebSite1"]')
$web.application.virtualDirectory.SetAttribute('physicalPath',$site)
$web.bindings.binding.SetAttribute('bindingInformation',":${Port}:localhost")
$hostConfig.Save($iisConfig)
$iis=Start-Process 'C:\Program Files\IIS Express\iisexpress.exe' -ArgumentList "/config:`"$iisConfig`" /site:WebSite1 /systray:false" -WindowStyle Hidden -PassThru
try {
    $w=[Microsoft.PowerShell.Commands.WebRequestSession]::new()

    $url=$wizard+'?culture='+$WizardCulture
    $startupTimeout=if($FromPreviousInstall){300}else{100}
    for($attempt=0;$attempt -lt 20;$attempt++){
        if($iis.HasExited){throw "IIS Express exited with $($iis.ExitCode)"}
        try{$result=Invoke-WebRequest -Uri $url -WebSession $w -TimeoutSec $startupTimeout -SkipHttpErrorCheck;break}
        catch [System.Net.Http.HttpRequestException]{if($attempt -eq 19){throw};Start-Sleep -Milliseconds 500}
    }
    if($result.StatusCode -ne 200){$result.Content | Set-Content (Join-Path $testRoot 'error.html');throw "Initial wizard failed $($result.StatusCode)"}
    $dir=if([cultureinfo]::GetCultureInfo($Culture).TextInfo.IsRightToLeft){'rtl'}else{'ltr'}
    if(!$FromPreviousInstall){
        & node (Join-Path $PSScriptRoot 'verify-ui.mjs') $base $Culture $dir $testRoot preview $WizardCulture
        if($LASTEXITCODE){throw 'Wizard preview failed'}
    }
    $pass='Site!5-'+[guid]::NewGuid().ToString('N')
    $settings=@{username='MrkTestHost';password=$pass;confirmPassword=$pass;email='qa@example.invalid';websiteName='MRK Test';websiteSsl='false';template='Default Website.template';language=$Culture;databaseSetup='advanced';threadCulture=$Culture;databaseServerName=$server;databaseFilename='';databaseType='standard';databaseName=$db;databaseObjectQualifier='';databaseSecurity='integrated';databaseUsername='';databasePassword='';databaseRunAsOwner='on'}
    $settings.threadCulture=$WizardCulture
    $settings.databaseObjectQualifier=$ObjectQualifier
    if($Culture -eq 'en-US') {
        $invalid=$settings.Clone();$invalid.password='';$invalid.confirmPassword=''
        $payload=@{installInfo=$invalid}|ConvertTo-Json -Compress
        $rejected=(Invoke-RestMethod -Uri "$wizard/ValidateInput" -Method Post -WebSession $w -ContentType 'application/json' -Body $payload).d
        if($rejected.Item1){throw 'Empty password accepted'}
    }
    foreach($method in 'ValidatePermissions','ValidateInput','VerifyDatabaseConnection'){
        $body=if($method -eq 'ValidatePermissions'){'{}'}else{@{installInfo=$settings}|ConvertTo-Json -Compress}
        $r=(Invoke-RestMethod -Uri "$wizard/$method" -WebSession $w -Method Post -ContentType 'application/json; charset=utf-8' -Body $body -TimeoutSec 120).d
        if(!$r.Item1){throw "$method failed: $($r.Item2)"}
    }
    $dir=if([cultureinfo]::GetCultureInfo($Culture).TextInfo.IsRightToLeft){'rtl'}else{'ltr'}
    $mode=if($FromPreviousInstall){'baseline'}else{'install'}
    & node (Join-Path $PSScriptRoot 'verify-ui.mjs') $base $Culture $dir $testRoot $mode $WizardCulture
    if($LASTEXITCODE){throw 'Browser smoke test failed'}
    & sqlcmd -S $server -d $db -E -C -b -Q "SELECT DefaultLanguage FROM dbo.[${ObjectQualifier}Portals]; SELECT HTTPAlias FROM dbo.[${ObjectQualifier}PortalAlias]; SELECT COUNT(*) AS PublishedContent FROM dbo.[${ObjectQualifier}HtmlText] WHERE IsPublished=1"
    if($LASTEXITCODE){throw 'Portal database validation failed'}
    $anonymous=Invoke-WebRequest -Uri $base -TimeoutSec 90
    if($anonymous.StatusCode -ne 200 -or $anonymous.BaseResponse.RequestMessage.RequestUri.AbsoluteUri -ne $base){throw 'Anonymous home failed'}
    if($anonymous.Content -match '(?i)<(?:script|link)[^>]+(?:MrkWizard\.css|Dnn\.PersonaBar\.UI/admin/personaBar|Dnn\.EditBar\.UI/editBar)'){throw 'Public page loaded admin assets'}
    $denied=Invoke-WebRequest -Uri ($base+'API/PersonaBar/Upgrades/List') -SkipHttpErrorCheck
    if($denied.StatusCode -notin 401,403){throw "Unauthorized upgrade listing returned $($denied.StatusCode)"}
    if(Test-Path (Join-Path $site 'Install\DotNetNuke.install.config')){throw 'Private setup data remained after installation'}
    $probe='qa-date-'+$runId+'.aspx'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'verify-date.aspx') -Destination (Join-Path $site $probe)
    try{
        $sample=Invoke-RestMethod -Uri ($base+$probe) -TimeoutSec 60
        if($sample.culture -ne $Culture -or !$sample.roundtrip){throw ('Date formatting or parsing failed '+($sample|ConvertTo-Json -Compress))}
        $sample|ConvertTo-Json -Compress|Write-Output
        $sample|ConvertTo-Json|Set-Content (Join-Path $testRoot 'calendar.json') -Encoding utf8NoBOM
    } finally {Remove-Item -LiteralPath (Join-Path $site $probe) -Force}
    $env:CHROME_PATH='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
    if ($PreviousCore -and $UpgradePackage) {
        Stop-Process -Id $iis.Id
        $iis.WaitForExit()
        $old=[IO.Compression.ZipFile]::OpenRead($PreviousCore)
        try {
            foreach($entryName in 'bin/DotNetNuke.dll','bin/DotNetNuke.Website.dll'){
                [IO.Compression.ZipFileExtensions]::ExtractToFile($old.GetEntry($entryName),(Join-Path $site $entryName),$true)
            }
        } finally {$old.Dispose()}
        $iis=Start-Process 'C:\Program Files\IIS Express\iisexpress.exe' -ArgumentList "/config:`"$iisConfig`" /site:WebSite1 /systray:false" -WindowStyle Hidden -PassThru
    }
    if($UpgradePackage) {
        $env:MRK_QA_PASSWORD=$pass
        $env:MRK_QA_COREZIP=$UpgradePackage
        & node (Join-Path $PSScriptRoot 'upgrade-ui.mjs') $base $Culture $dir $testRoot
        if($LASTEXITCODE){throw 'Panel upgrade failed'}
        $fileVersion=(Get-Item -LiteralPath (Join-Path $site 'bin/DotNetNuke.dll')).VersionInfo.FileVersion
        Write-Output "Upgraded DLL version $fileVersion"
        $expected=(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'upstream.json') -Raw|ConvertFrom-Json).fileVersion
        if($fileVersion -ne $expected){throw 'The core upgrade left the previous DLL in place'}
        if($UpgradePackage.EndsWith('_PanelUpdate.zip')){
            & python (Join-Path $PSScriptRoot 'panel_receipt.py') $UpgradePackage $site
            if($LASTEXITCODE){throw 'The panel installer did not deploy the expected release bytes'}
        }
        $after=Invoke-WebRequest $base -TimeoutSec 120
        if($after.StatusCode -ne 200 -or $after.BaseResponse.RequestMessage.RequestUri.AbsoluteUri -ne $base -or !$after.Content.Contains('aperture-divider')){throw 'Home did not survive upgrade'}
    }
    # R4: the module Settings page must compile against the deployed DotNetNuke.Website.dll.
    $probe='qa-modset-'+$runId+'.aspx'
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'verify-modulesettings.aspx') -Destination (Join-Path $site $probe)
    try{
        $ms=Invoke-RestMethod -Uri ($base+$probe) -TimeoutSec 120
        $ms|ConvertTo-Json -Compress|Write-Output
        if(!$ms.compiled -or !$ms.handler){throw ('Module Settings control does not compile: '+$ms.error)}
    } finally {Remove-Item -LiteralPath (Join-Path $site $probe) -Force}
    if ($Culture -eq 'en-GB') {
        & lighthouse.cmd $base --quiet --only-categories=performance --output=json "--output-path=$testRoot/performance.json" '--chrome-flags=--headless --disable-gpu --no-sandbox'
        if($LASTEXITCODE){throw 'Lighthouse failed'}
        $report=Get-Content -Raw "$testRoot/performance.json" | ConvertFrom-Json
        Write-Output "Lighthouse score $($report.categories.performance.score); LCP $($report.audits.'largest-contentful-paint'.displayValue); CLS $($report.audits.'cumulative-layout-shift'.displayValue)"
    }
    if ($Culture -eq 'en-GB' -and !$UpgradePackage) {
        # R3: adding a second language must keep the default language on the bare domain.
        $probe='qa-lang-'+$runId+'.aspx'
        Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'verify-languages.aspx') -Destination (Join-Path $site $probe)
        try{
            $lang=Invoke-RestMethod -Uri ($base+$probe+'?add=fa-IR') -TimeoutSec 120
            $lang|ConvertTo-Json -Depth 5|Set-Content (Join-Path $testRoot 'languages.json') -Encoding utf8NoBOM
            $lang|ConvertTo-Json -Compress -Depth 5|Write-Output
            if($lang.defaultHasCultureAlias){throw 'The default language received a culture alias'}
            if(!$lang.extraAlias){throw 'The extra language has no culture alias'}
            $home2=Invoke-WebRequest -Uri $base -TimeoutSec 120
            if($home2.StatusCode -ne 200 -or $home2.BaseResponse.RequestMessage.RequestUri.AbsoluteUri -ne $base){throw 'Default-language home moved after adding a language'}
            $extra=Invoke-WebRequest -Uri ('http://'+$lang.extraAlias+'/') -TimeoutSec 120 -SkipHttpErrorCheck
            Write-Output "Extra language home $($extra.StatusCode) $($extra.BaseResponse.RequestMessage.RequestUri.AbsoluteUri)"
            if($extra.StatusCode -ne 200){throw 'Extra-language home failed'}
        } finally {Remove-Item -LiteralPath (Join-Path $site $probe) -Force}
    }
} finally {if(!$iis.HasExited){Stop-Process -Id $iis.Id}}

