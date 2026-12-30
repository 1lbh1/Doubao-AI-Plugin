param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$AiArgs
)

$ErrorActionPreference = 'Stop'
$homeDir = if ($env:AI_MOUSE_HOME) { $env:AI_MOUSE_HOME } else { 'D:\AI电脑助手' }
$ai = Join-Path $homeDir 'ai.exe'
$server = Join-Path $homeDir 'AI鼠标.exe'

if (-not (Test-Path -LiteralPath $ai)) {
    Write-Error "找不到 AI 鼠标客户端：$ai"
    exit 1
}

function Test-AiMouseOnline {
    try {
        $null = & $ai ping 2>$null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

if (-not (Test-AiMouseOnline)) {
    if (-not (Test-Path -LiteralPath $server)) {
        Write-Error "找不到 AI 鼠标服务：$server"
        exit 1
    }
    Start-Process -FilePath $server | Out-Null
    $ready = $false
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 200
        if (Test-AiMouseOnline) { $ready = $true; break }
    }
    if (-not $ready) {
        $log = Join-Path $homeDir '日志\AI鼠标.log'
        Write-Error "AI鼠标服务启动失败（可能内存不足或端口 38675 被占用），详见日志：$log"
        exit 1
    }
}

if (-not $AiArgs -or $AiArgs.Count -eq 0) {
    & $ai status
    exit $LASTEXITCODE
}

& $ai @AiArgs
exit $LASTEXITCODE
