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

    # Ajusta o que instalacoes anteriores deixaram. Nenhuma falha aqui impede a abertura.
    try {
        Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'mapabr-*' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^mapabr-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -and $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        Remove-Item (Join-Path $raiz 'uv\uvx.exe'), (Join-Path $raiz 'uv\uvw.exe') -Force -ErrorAction SilentlyContinue
        $mesa = if ($env:MAPABR_DESKTOP) { $env:MAPABR_DESKTOP } else { [Environment]::GetFolderPath('Desktop') }
        $lnk = Join-Path $mesa 'Mapas Brasil.lnk'
        if (Test-Path $lnk) {
            $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
            if ($atalho.Arguments -like "*$app\run.ps1*" -and $atalho.Arguments -match 'ExecutionPolicy\s+Bypass') {
                $atalho.Arguments = $atalho.Arguments -replace 'ExecutionPolicy\s+Bypass', 'ExecutionPolicy RemoteSigned'
                $atalho.Save()
                $uv = Join-Path $raiz 'uv\uv.exe'
                if (Test-Path $uv) { & $uv cache prune }
            }
        }
    } catch { Write-Host 'Aviso: a limpeza de versoes anteriores nao foi concluida.' }
}

if ((Test-Path (Join-Path $app '.instalado')) -and -not (Test-Path (Join-Path $app '.fixada'))) {
    try {
        $r = Invoke-WebRequest "https://github.com/$repo/releases/latest" -Method Head -UseBasicParsing -TimeoutSec 5
        $final = if ($r.BaseResponse.ResponseUri) { $r.BaseResponse.ResponseUri } else { $r.BaseResponse.RequestMessage.RequestUri }
        if ("$final" -notmatch '/releases/tag/(v[\d.]+)$') { throw 'sem release' }
        $remota = $Matches[1]
        $arquivo = Join-Path $app '.versao'
        $local = if (Test-Path $arquivo) { Get-Content $arquivo -TotalCount 1 } else { '' }
        if ($remota -ne $local) {
            Write-Host 'Nova versao encontrada, atualizando...'
            $env:MAPABR_DIR = Split-Path $app
            $env:MAPABR_SEM_ABRIR = '1'
            $env:MAPABR_VERSAO = $null
            & (Join-Path $app 'install.ps1')
        }
    } catch { Write-Host 'Nao foi possivel atualizar. Abrindo a versao instalada.' }
}

Set-Location $app
Write-Host 'Abrindo no navegador. Mantenha esta janela aberta durante o uso.'
uv run --frozen --no-dev streamlit run app/main.py
if ($LASTEXITCODE) { Read-Host 'O programa parou com erro. Pressione Enter para fechar' }
