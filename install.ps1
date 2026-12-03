# Instalador do mapabr para Windows. Pode ser executado de novo para reparar ou atualizar.
# Mensagens sem acento de proposito: o Windows PowerShell 5.1 pode troca-los.
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    $repo = 'bpo-andre/mapabr'
    $raiz = if ($env:MAPABR_DIR) { $env:MAPABR_DIR } else { Join-Path $env:LOCALAPPDATA 'mapabr' }
    $app = Join-Path $raiz 'app'
    $uvVersao = '0.13.12'
    $uvHashes = @{
        'x86_64'  = '12c4aa5774d2924cbc8b9b7a6b351951f9dfc5d7f11995742ed558434114bd1d'
        'aarch64' = '7c824762c7e6b38f30b3284876b58aa891373e67b759f9b70e0dfc2b4d2e2765'
    }
    # Restos de instalacoes interrompidas: so pastas com o nome exato criado por este instalador.
    Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'mapabr-*' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^mapabr-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' -and $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ('mapabr-' + [guid]::NewGuid())
    # Numa primeira instalacao que falhe, o que nao existia antes e removido.
    $primeira = -not (Test-Path (Join-Path $app '.instalado'))
    $criaveis = @('app', 'uv', 'python', 'cache' | Where-Object { -not (Test-Path (Join-Path $raiz $_)) })
    New-Item -ItemType Directory -Force $raiz, $tmp | Out-Null
    # A linha de instalacao roda na janela do usuario: guarda o que sera alterado para devolver no fim.
    # Preenchida na publicacao do arquivo install-fixo.ps1 de cada release.
    $versaoFixa = ''
    # Versao pedida (opcional). Vale so para esta execucao.
    $pedida = if ($env:MAPABR_VERSAO) { $env:MAPABR_VERSAO } else { $versaoFixa }
    $env:MAPABR_VERSAO = $null
    $anterior = @{}
    foreach ($nome in 'Path', 'PYTHONPATH', 'PYTHONHOME', 'VIRTUAL_ENV', 'UV_PROJECT_ENVIRONMENT', 'UV_PYTHON',
        'UV_PYTHON_INSTALL_DIR', 'UV_CACHE_DIR', 'UV_PYTHON_PREFERENCE', 'UV_PYTHON_INSTALL_BIN',
        'UV_PYTHON_INSTALL_REGISTRY') {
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
            # Pacote oficial do uv, em versao fixa: baixado como arquivo e conferido antes de extrair.
            $maquina = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
            $arq = switch ($maquina) { 'AMD64' { 'x86_64' } 'ARM64' { 'aarch64' } default { throw "Processador nao suportado: $maquina" } }
            $pacote = Join-Path $tmp 'uv.zip'
            if ($env:MAPABR_UV_PACOTE) { Copy-Item $env:MAPABR_UV_PACOTE $pacote }
            else { Invoke-WebRequest "https://github.com/astral-sh/uv/releases/download/$uvVersao/uv-$arq-pc-windows-msvc.zip" -OutFile $pacote -UseBasicParsing }
            $fluxo = [IO.File]::OpenRead($pacote)
            try { $hash = -join ([Security.Cryptography.SHA256]::Create().ComputeHash($fluxo) | ForEach-Object { $_.ToString('x2') }) }
            finally { $fluxo.Dispose() }
            if ($hash -ne $uvHashes[$arq]) { throw 'O pacote do uv nao confere com o esperado. Nada foi executado.' }
            Expand-Archive $pacote (Join-Path $tmp 'uv')
            New-Item -ItemType Directory -Force $uvProprio | Out-Null
            Copy-Item (Join-Path $tmp 'uv\uv.exe') $uv
            Remove-Item $pacote -Force
        }

        Write-Host '2 de 4: baixando o programa...'
        $zip = Join-Path $tmp 'mapabr.zip'
        $tag = $null
        if ($pedida) {
            if ($pedida -notmatch '^v?(\d+\.\d+)(\.\d+)?(-previa)?$') { throw "Versao invalida: $pedida. Use o formato 1.0.0." }
            $tag = 'v' + $Matches[1] + $(if ($Matches[2]) { $Matches[2] } else { '.0' }) + $Matches[3]
        }
        if ($env:MAPABR_ZIP) { Copy-Item $env:MAPABR_ZIP $zip }
        else {
            if (-not $tag) {
                # A pagina "latest" redireciona para a ultima release publicada.
                $r = Invoke-WebRequest "https://github.com/$repo/releases/latest" -Method Head -UseBasicParsing -TimeoutSec 20
                $final = if ($r.BaseResponse.ResponseUri) { $r.BaseResponse.ResponseUri } else { $r.BaseResponse.RequestMessage.RequestUri }
                if ("$final" -notmatch '/releases/tag/(v[\d.]+)$') { throw 'Nenhuma versao publicada foi encontrada.' }
                $tag = $Matches[1]
            }
            Write-Host "Versao: $tag"
            try { Invoke-WebRequest "https://github.com/$repo/archive/refs/tags/$tag.zip" -OutFile $zip -UseBasicParsing }
            catch { throw "Nao foi possivel baixar a versao $tag. Confira se ela existe em https://github.com/$repo/releases" }
        }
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
        if (-not $tag) {
            $tag = 'v' + [regex]::Match((Get-Content (Join-Path $app 'mapabr\__init__.py') -Raw), '__version__ = "([^"]+)"').Groups[1].Value
        }
        Set-Content (Join-Path $app '.versao') $tag
        # Versao escolhida pelo usuario fica fixada: o programa nao a troca sozinho.
        if ($pedida) { New-Item -ItemType File -Force (Join-Path $app '.fixada') | Out-Null }

        # Limpeza: instalador anterior, versoes antigas das bibliotecas no cache e registro de erros.
        Remove-Item (Join-Path $uvProprio 'uvx.exe'), (Join-Path $uvProprio 'uvw.exe'), (Join-Path $raiz 'install.log') -Force -ErrorAction SilentlyContinue
        try { & $uv cache prune } catch { Write-Host 'Aviso: o cache nao foi reduzido.' }

        Write-Host '4 de 4: criando o atalho...'
        if (-not $env:MAPABR_SEM_ATALHO) {
            $mesa = if ($env:MAPABR_DESKTOP) { $env:MAPABR_DESKTOP } else { [Environment]::GetFolderPath('Desktop') }
            $atalho = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $mesa 'Mapas Brasil.lnk'))
            $atalho.TargetPath = 'powershell.exe'
            $atalho.Arguments = "-NoProfile -ExecutionPolicy RemoteSigned -File `"$app\run.ps1`""
            $atalho.WorkingDirectory = $raiz
            $atalho.Save()
        }
        Write-Host 'Pronto! Use o atalho "Mapas Brasil" na area de trabalho.'
        if (-not $env:MAPABR_SEM_ABRIR) {
            Start-Process powershell.exe "-NoProfile -ExecutionPolicy RemoteSigned -File `"$app\run.ps1`""
        }
    } catch {
        "$(Get-Date -Format s) $($_ | Out-String)" | Add-Content (Join-Path $raiz 'install.log')
        Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "Confira a internet e tente de novo. Detalhes em $raiz\install.log"
        $global:LASTEXITCODE = 1
        if ($primeira) {
            foreach ($item in $criaveis) {
                Remove-Item (Join-Path $raiz $item) -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    } finally {
        foreach ($nome in $anterior.Keys) { [Environment]::SetEnvironmentVariable($nome, $anterior[$nome], 'Process') }
        Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
