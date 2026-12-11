param([Parameter(Mandatory)][string]$InstallZip,[Parameter(Mandatory)][string]$ReportDir,[string[]]$Cultures,[int]$BasePort=57900,[int]$Concurrency=3)
$ErrorActionPreference='Stop'
$scriptPath=Join-Path $PSScriptRoot 'verify-install.ps1'
$brands=Get-Content -LiteralPath (Join-Path $PSScriptRoot 'brand-locales.json') -Raw | ConvertFrom-Json -AsHashtable
if(!$Cultures){$Cultures=@($brands.Keys)}
[IO.Directory]::CreateDirectory($ReportDir)|Out-Null
$workspace=$ReportDir
$all=@($Cultures)
$rows=@(0..($all.Count-1) | ForEach-Object -ThrottleLimit $Concurrency -Parallel {
    $index=$_;$langs=$using:all;$culture=$langs[$index]
    $port=$using:BasePort+$index;$dir=$using:workspace
    $logFile=Join-Path $dir "$culture.log"
    $runner=$using:scriptPath
    try {
        & $runner -Package $using:InstallZip -Culture $culture -Port $port *> $logFile
        $data=Get-Content -LiteralPath $logFile -Raw
        $qaPath=[regex]::Match($data,'QA folder ([^\r\n]+)').Groups[1].Value.Trim()
        $date=Get-Content -LiteralPath (Join-Path $qaPath 'calendar.json') -Raw|ConvertFrom-Json
        $out=[pscustomobject]@{culture=$culture;port=$port;passed=$true;calendar=$date.calendar;sample=$date.date;folder=$qaPath}
    } catch {
        $out=[pscustomobject]@{culture=$culture;port=$port;passed=$false;error=$_.Exception.Message}
        $_|Out-String|Add-Content -LiteralPath $logFile
    }
    $out|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $dir "$culture.json") -Encoding utf8NoBOM
    Write-Host "$culture $($out.passed)"
    $out
})
$rows|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $ReportDir 'matrix.json') -Encoding utf8NoBOM
if(@($rows|Where-Object {!$_.passed}).Count){exit 1}

