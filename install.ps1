# Instalador do mapabr para Windows. Pode ser executado de novo para reparar ou atualizar.
# Mensagens sem acento de proposito: o Windows PowerShell 5.1 pode troca-los.
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $repo = 'bpo-andre/mapabr'
    $raiz = if ($env:MAPABR_DIR) { $env:MAPABR_DIR } else { Join-Path $env:LOCALAPPDATA 'mapabr' }
    $app = Join-Path $raiz 'app'
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('mapabr-' + [guid]::NewGuid())
    New-Item -ItemType Directory -Force $raiz, $tmp | Out-Null
    # A linha de instalacao roda na janela do usuario: guarda o que sera alterado para devolver no fim.
    $anterior = @{}
    foreach ($nome in 'Path', 'PYTHONPATH', 'PYTHONHOME', 'VIRTUAL_ENV', 'UV_PROJECT_ENVIRONMENT', 'UV_PYTHON',
        'UV_PYTHON_INSTALL_DIR', 'UV_CACHE_DIR', 'UV_PYTHON_PREFERENCE', 'UV_PYTHON_INSTALL_BIN',
        'UV_PYTHON_INSTALL_REGISTRY', 'UV_UNMANAGED_INSTALL') {
        $anterior[$nome] = [Environment]::GetEnvironmentVariable($nome, 'Process')
    }
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072

        New-Item -ItemType File -Force (Join-Path $raiz '.mapabr') | Out-Null

        # Memoriza, so na primeira instalacao, o que a maquina ja tinha.
        $registro = Join-Path $raiz 'instalacao.txt'
        if (-not (Test-Path $registro)) {
            $pythons = foreach ($nome in 'python', 'python3', 'py') {
                $cmd = Get-Command $nome -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
                if (-not $cmd) { continue }
                # O atalho da Microsoft Store existe sem haver Python: so conta se responder a versao.
                try { $versao = "$(& $cmd.Source --version 2>&1)" } catch { continue }
                if ($versao -match '^Python \d') { "$versao em $($cmd.Source)" }
            }
            $uvAntes = Get-Command uv -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            @(
                "primeira_instalacao=$(Get-Date -Format s)"
                "python_anterior=$(if ($pythons) { @($pythons | Select-Object -Unique) -join '; ' } else { 'nenhum encontrado' })"
                "uv_anterior=$(if ($uvAntes) { $uvAntes.Source } else { 'nenhum encontrado' })"
            ) | Set-Content $registro -Encoding UTF8
        }

        # uv, Python, cache e ambiente virtual ficam dentro da pasta do mapabr: nada global e usado ou alterado.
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

        Write-Host '1 de 4: verificando o uv...'
        $uvProprio = Join-Path $raiz 'uv'
        $uv = Join-Path $uvProprio 'uv.exe'
        if (-not (Test-Path $uv)) {
            $env:UV_UNMANAGED_INSTALL = $uvProprio
            try { powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://astral.sh/uv/0.13.12/install.ps1 | iex" }
            finally { $env:UV_UNMANAGED_INSTALL = $null }
            if (-not (Test-Path $uv)) { throw 'Falha ao baixar o uv.' }
        }

        Write-Host '2 de 4: baixando o programa...'
        $zip = Join-Path $tmp 'mapabr.zip'
        if ($env:MAPABR_ZIP) { Copy-Item $env:MAPABR_ZIP $zip }
        else { Invoke-WebRequest "https://github.com/$repo/archive/refs/heads/main.zip" -OutFile $zip -UseBasicParsing }
        Expand-Archive $zip (Join-Path $tmp 'x')
        $novo = (Get-ChildItem (Join-Path $tmp 'x') -Directory | Select-Object -First 1).FullName
        if (-not (Test-Path (Join-Path $novo 'app\main.py'))) { throw 'Pacote baixado incompleto.' }
        $copia = $null
        if (Test-Path $app) {
            if (-not (Test-Path (Join-Path $app '.instalado'))) { throw "A pasta $app existe e nao foi criada por este instalador." }
            $copia = Join-Path $tmp 'anterior'
            New-Item -ItemType Directory $copia | Out-Null
            Get-ChildItem $app -Force | Where-Object Name -NE '.venv' | Copy-Item -Destination $copia -Recurse -Force
        } else { New-Item -ItemType Directory $app | Out-Null }

        Write-Host '3 de 4: instalando Python e dependencias (pode demorar na primeira vez)...'
        try {
            Get-ChildItem $app -Force | Where-Object Name -NotIn '.venv', '.instalado' | Remove-Item -Recurse -Force
            New-Item -ItemType File -Force (Join-Path $app '.instalado') | Out-Null
            Get-ChildItem $novo -Force | Copy-Item -Destination $app -Recurse -Force
            Push-Location $app
            try {
                & $uv sync --locked --no-dev
                if ($LASTEXITCODE) { throw 'Falha ao instalar as dependencias.' }
                & $uv run --frozen --no-dev python -m mapabr.verificar
                if ($LASTEXITCODE) { throw 'O ambiente instalado nao passou na verificacao.' }
            } finally { Pop-Location }
        } catch {
            if ($copia) {
                Write-Host 'Restaurando a versao anterior...'
                Get-ChildItem $app -Force | Where-Object Name -NE '.venv' | Remove-Item -Recurse -Force
                Get-ChildItem $copia -Force | Copy-Item -Destination $app -Recurse -Force
            }
            throw
        }
        try { (Invoke-RestMethod "https://api.github.com/repos/$repo/commits/main" -TimeoutSec 5).sha | Set-Content (Join-Path $app '.versao') } catch {}

        Write-Host '4 de 4: criando o atalho...'
        if (-not $env:MAPABR_SEM_ATALHO) {
            $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut(
                (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Mapas Brasil.lnk'))
            $atalho.TargetPath = 'powershell.exe'
            $atalho.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$app\run.ps1`""
            $atalho.WorkingDirectory = $raiz
            $atalho.Save()
        }
        Write-Host 'Pronto! Use o atalho "Mapas Brasil" na area de trabalho.'
        if (-not $env:MAPABR_SEM_ABRIR) {
            Start-Process powershell.exe "-NoProfile -ExecutionPolicy Bypass -File `"$app\run.ps1`""
        }
    } catch {
        "$(Get-Date -Format s) $($_ | Out-String)" | Add-Content (Join-Path $raiz 'install.log')
        Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Confira a internet e tente de novo. Detalhes em $raiz\install.log"
        $global:LASTEXITCODE = 1
    } finally {
        foreach ($nome in $anterior.Keys) { [Environment]::SetEnvironmentVariable($nome, $anterior[$nome], 'Process') }
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
