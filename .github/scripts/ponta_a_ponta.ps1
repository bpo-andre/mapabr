# Instala o pacote deste commit, abre, repara, fixa e desinstala. Para maquinas descartaveis.
param([string]$Shell = 'pwsh')
$ErrorActionPreference = 'Stop'
$base = Join-Path $env:RUNNER_TEMP 'ponta'
$temp = "$base\temp"
New-Item -ItemType Directory -Force $base, $temp, "$base\mesa" | Out-Null
git archive --format=zip --prefix=mapabr-ci/ -o "$base\pacote.zip" HEAD
$env:TEMP = $temp; $env:TMP = $temp
$env:MAPABR_DIR = "$base\inst"; $env:MAPABR_DESKTOP = "$base\mesa"; $env:MAPABR_HOME = "$base\pessoal"
$env:MAPABR_ZIP = "$base\pacote.zip"; $env:MAPABR_SEM_ABRIR = '1'
$modulos = $env:PSModulePath

function Invoke-Script($arquivo) {
    if ($Shell -eq 'powershell') { $env:PSModulePath = $null }
    try { & $Shell -NoProfile -ExecutionPolicy RemoteSigned -File $arquivo }
    finally { $env:PSModulePath = $modulos }
}

Write-Host '== instalacao nova'
Invoke-Script .\install.ps1
./.github/scripts/conferir.ps1 -Fixada:$false

Write-Host '== abrir'
New-Item -ItemType File "$env:MAPABR_DIR\app\.fixada" | Out-Null  # nao trocar pelo que esta publicado
./.github/scripts/abrir.ps1 -App "$env:MAPABR_DIR\app" -Shell $Shell
$env:PSModulePath = $modulos

Write-Host '== reparar com versao pedida'
$env:MAPABR_VERSAO = ([regex]::Match((Get-Content mapabr\__init__.py -Raw), '__version__ = "([^"]+)"').Groups[1].Value)
Invoke-Script .\install.ps1
./.github/scripts/conferir.ps1 -Fixada:$true
$env:MAPABR_VERSAO = $null

Write-Host '== desinstalar tudo'
$env:MAPABR_OPCAO = '2'
Invoke-Script "$env:MAPABR_DIR\app\uninstall.ps1"
if (Test-Path $env:MAPABR_DIR) { throw 'FALHOU: sobrou a pasta do programa' }
if (Test-Path "$base\mesa\Mapas Brasil.lnk") { throw 'FALHOU: sobrou o atalho' }
if (Get-ChildItem $temp -Filter 'mapabr-*') { throw 'FALHOU: sobraram temporarios' }
Write-Host 'ok: nada sobrou'
