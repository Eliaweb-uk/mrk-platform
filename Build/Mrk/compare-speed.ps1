param([Parameter(Mandatory)][string]$Site,[int]$Port,[string]$Label)
$ErrorActionPreference='Stop'
$Site=(Resolve-Path -LiteralPath $Site).Path
$reportDir=Join-Path ([IO.Path]::GetTempPath()) ("mrk-speed-"+$Label+"-"+[guid]::NewGuid().ToString('N').Substring(0,8))
[IO.Directory]::CreateDirectory($reportDir)|Out-Null
$iis=Start-Process 'C:\Program Files\IIS Express\iisexpress.exe' -ArgumentList "/path:`"$Site`" /port:$Port /systray:false" -WindowStyle Hidden -PassThru
try {
    $url="http://localhost:$Port/"
    $r=Invoke-WebRequest $url -TimeoutSec 90
    if($r.StatusCode -ne 200 -or $r.BaseResponse.RequestMessage.RequestUri.AbsoluteUri -ne $url){throw 'Incorrect baseline home'}
    $env:CHROME_PATH='C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe'
    Write-Output "REPORT $reportDir"
    foreach($i in 1..3){
        $file=Join-Path $reportDir "performance-$i.json"
        & lighthouse.cmd $url --quiet --only-categories=performance --output=json "--output-path=$file" '--chrome-flags=--headless --disable-gpu --no-sandbox'
        if($LASTEXITCODE){throw 'Lighthouse failed'}
        $r=Get-Content $file -Raw|ConvertFrom-Json
        $requests=@($r.audits.'network-requests'.details.items)
        $admin=@($requests|Where-Object url -match 'MrkWizard|Dnn\.PersonaBar|Dnn\.EditBar')
        [pscustomobject]@{label=$Label;run=$i;score=$r.categories.performance.score;lcp=$r.audits.'largest-contentful-paint'.numericValue;cls=$r.audits.'cumulative-layout-shift'.numericValue;publicAdminRequests=$admin.Count;totalBytes=($requests|Measure-Object -Sum transferSize).Sum}|ConvertTo-Json -Compress
    }
} finally {if(!$iis.HasExited){Stop-Process -Id $iis.Id}}

