# Abre o programa instalado como o atalho faz, confere a tela e encerra.
param([string]$App, [string]$Shell, [int]$Porta = 8600)
$ErrorActionPreference = 'Stop'
$env:STREAMLIT_SERVER_PORT = "$Porta"
$env:STREAMLIT_SERVER_HEADLESS = 'true'
if ($Shell -eq 'powershell') { $env:PSModulePath = $null }
$p = Start-Process $Shell -ArgumentList "-NoProfile -ExecutionPolicy RemoteSigned -File `"$App\run.ps1`"" -PassThru
try {
    $ok = $false
    foreach ($i in 1..180) {
        try { Invoke-WebRequest "http://localhost:$Porta/_stcore/health" -UseBasicParsing -TimeoutSec 3 | Out-Null; $ok = $true; break }
        catch { Start-Sleep 1 }
    }
    if (-not $ok) { throw 'FALHOU: o servidor nao respondeu' }
    Write-Host 'ok: servidor no ar'
} finally { taskkill /T /F /PID $p.Id | Out-Null }
$teste = Join-Path ([IO.Path]::GetTempPath()) 'tela_ci.py'
@'
from pathlib import Path
from streamlit.testing.v1 import AppTest
from mapabr import __version__
app = AppTest.from_file(str(Path.cwd() / "app" / "main.py"), default_timeout=120).run()
assert not app.exception, app.exception
assert any(__version__ in c.value for c in app.sidebar.caption), "versao ausente na tela"
print("ok: tela com a versao", __version__)
'@ | Set-Content $teste
Push-Location $App
try {
    $env:PYTHONPATH = $App
    & "$App\.venv\Scripts\python.exe" $teste
    if ($LASTEXITCODE) { throw 'FALHOU: a tela' }
} finally { Pop-Location; $env:PYTHONPATH = $null; Remove-Item $teste }
