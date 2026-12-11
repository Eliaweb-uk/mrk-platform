param([string[]]$Matrices,[string]$ManualUpgrade,[string]$Report,[int]$Concurrency=3)
$ErrorActionPreference='Stop'
$rows=foreach($matrix in $Matrices){Get-Content $matrix -Raw|ConvertFrom-Json|ForEach-Object {$_}}
$scriptFile=Join-Path $PSScriptRoot 'verify-ui.mjs'
$results=@($rows|ForEach-Object -ThrottleLimit $Concurrency -Parallel {
    $ErrorActionPreference='Stop'
    $item=$_;$script=$using:scriptFile;$site=Join-Path $item.folder site
    $css='Portals/_default/Skins/Aperture/css/skin.min.css'
    $iis=$null
    try{
        $zip=[IO.Compression.ZipFile]::OpenRead($using:ManualUpgrade)
        try{[IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry($css),(Join-Path $site $css),$true)}finally{$zip.Dispose()}
        $config=Join-Path $item.folder applicationhost.config
        $iis=Start-Process 'C:\Program Files\IIS Express\iisexpress.exe' -ArgumentList "/config:`"$config`" /site:WebSite1 /systray:false" -WindowStyle Hidden -PassThru
        Start-Sleep -Seconds 2
        $root="http://localhost:$($item.port)/"
        $dir=if([cultureinfo]::GetCultureInfo($item.culture).TextInfo.IsRightToLeft){'rtl'}else{'ltr'}
        & node $script $root $item.culture $dir $item.folder guest *> (Join-Path $item.folder final-home.log)
        if($LASTEXITCODE){throw "Guest render failed: $((Get-Content (Join-Path $item.folder final-home.log)|Select-String 'Anonymous home'|Select -Last 1).Line)"}
        [pscustomobject]@{culture=$item.culture;guest=$true;direction=$dir}
    }catch{[pscustomobject]@{culture=$item.culture;guest=$false;error=$_.Exception.Message}}
    finally{if($iis -and !$iis.HasExited){Stop-Process -Id $iis.Id}}
})
$results|ConvertTo-Json|Set-Content -LiteralPath $Report -Encoding utf8NoBOM
$results|Group-Object guest|Select-Object Name,Count
if(@($results|Where-Object {!$_.guest}).Count){exit 1}

