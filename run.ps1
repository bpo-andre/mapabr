# Abre o mapabr no navegador. Nas copias instaladas, atualiza antes.
$ErrorActionPreference = 'Stop'
$repo = 'bpo-andre/mapabr'
$app = $PSScriptRoot
$env:Path = "$env:USERPROFILE\.local\bin;$env:Path"

if (Test-Path (Join-Path $app '.instalado')) {
    $raiz = Split-Path $app
    $env:Path = "$(Join-Path $raiz 'uv');$env:Path"
    $env:PYTHONPATH = $null
    $env:PYTHONHOME = $null
    $env:VIRTUAL_ENV = $null
    $env:UV_PROJECT_ENVIRONMENT = $null
    $env:UV_PYTHON = $null
    $env:UV_PYTHON_INSTALL_DIR = Join-Path $raiz 'python'
    $env:UV_CACHE_DIR = Join-Path $raiz 'cache'
    $env:UV_PYTHON_PREFERENCE = 'only-managed'
    $env:UV_PYTHON_INSTALL_BIN = '0'
    $env:UV_PYTHON_INSTALL_REGISTRY = '0'
}

if (Test-Path (Join-Path $app '.instalado')) {
    try {
        $remota = (Invoke-RestMethod "https://api.github.com/repos/$repo/commits/main" -TimeoutSec 5).sha
        $arquivo = Join-Path $app '.versao'
        $local = if (Test-Path $arquivo) { Get-Content $arquivo -TotalCount 1 } else { '' }
        if ($remota -ne $local) {
            Write-Host 'Nova versao encontrada, atualizando...'
            $env:MAPABR_DIR = Split-Path $app
            $env:MAPABR_SEM_ABRIR = '1'
            Invoke-Expression (Get-Content (Join-Path $app 'install.ps1') -Raw)
        }
    } catch { Write-Host 'Nao foi possivel atualizar. Abrindo a versao instalada.' }
}

Set-Location $app
Write-Host 'Abrindo no navegador. Mantenha esta janela aberta durante o uso.'
uv run --frozen --no-dev streamlit run app/main.py
if ($LASTEXITCODE) { Read-Host 'O programa parou com erro. Pressione Enter para fechar' }
