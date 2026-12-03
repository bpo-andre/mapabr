# Confere uma instalacao em $env:MAPABR_DIR.
param([switch]$Fixada, [string]$Sufixo = '')
$ErrorActionPreference = 'Stop'
$app = Join-Path $env:MAPABR_DIR 'app'
function Confirm-Que($condicao, $mensagem) { if (-not $condicao) { throw "FALHOU: $mensagem" } else { Write-Host "ok: $mensagem" } }

$codigo = [regex]::Match((Get-Content "$app\mapabr\__init__.py" -Raw), '__version__ = "([^"]+)"').Groups[1].Value
Confirm-Que ((Get-Content "$app\.versao") -eq "v$codigo$Sufixo") "versao registrada v$codigo$Sufixo igual a do codigo"
Confirm-Que ((Test-Path "$app\.fixada") -eq [bool]$Fixada) "versao fixada = $([bool]$Fixada)"
Confirm-Que (((Get-ChildItem "$env:MAPABR_DIR\uv").Name -join ',') -eq 'uv.exe') 'pasta do uv sem sobras'
Confirm-Que (-not (Test-Path "$env:MAPABR_DIR\install.log")) 'sem registro de erro'
Confirm-Que (-not (Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'mapabr-*')) 'sem temporarios'
$atalho = (New-Object -ComObject WScript.Shell).CreateShortcut("$env:MAPABR_DESKTOP\Mapas Brasil.lnk")
Confirm-Que ($atalho.Arguments -match 'ExecutionPolicy RemoteSigned') 'atalho criado'
