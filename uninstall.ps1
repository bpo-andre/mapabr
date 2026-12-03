# Desinstalador do mapabr para Windows.
# Mensagens sem acento de proposito: o Windows PowerShell 5.1 pode troca-los.
& {
    $ErrorActionPreference = 'Stop'
    $raiz = if ($env:MAPABR_DIR) { $env:MAPABR_DIR } else { Join-Path $env:LOCALAPPDATA 'mapabr' }
    $app = Join-Path $raiz 'app'
    $pessoal = if ($env:MAPABR_HOME) { $env:MAPABR_HOME } else { Join-Path $env:APPDATA 'mapabr' }
    $desktop = if ($env:MAPABR_DESKTOP) { $env:MAPABR_DESKTOP } else { [Environment]::GetFolderPath('Desktop') }

    function Get-TamanhoMB($pasta) {
        if (-not (Test-Path $pasta)) { return 0 }
        $soma = (Get-ChildItem $pasta -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
        [math]::Round($soma / 1MB)
    }

    try {
        if (-not (Test-Path (Join-Path $raiz '.mapabr'))) {
            Write-Host "Nenhuma instalacao do mapabr encontrada em $raiz."
            return
        }
        Write-Host "Programa, Python e bibliotecas: $raiz (ate $(Get-TamanhoMB $raiz) MB)"
        Write-Host "Seus arquivos (logos, fontes, dados, presets): $pessoal ($(Get-TamanhoMB $pessoal) MB)"
        $registro = Join-Path $raiz 'instalacao.txt'
        if (Test-Path $registro) {
            Write-Host ''
            Write-Host 'O que a maquina ja tinha antes do mapabr (nao sera removido):'
            Get-Content $registro -Encoding UTF8 | ForEach-Object { Write-Host "  $_" }
        }
        Write-Host ''
        Write-Host '  1 - Remover o programa e o Python dele, mantendo os seus arquivos'
        Write-Host '  2 - Remover tudo, inclusive os seus arquivos'
        Write-Host '  0 - Cancelar'
        $opcao = if ($env:MAPABR_OPCAO) { $env:MAPABR_OPCAO } else { Read-Host 'Digite 1, 2 ou 0' }
        if ($opcao -notin '1', '2') { Write-Host 'Nada foi removido.'; return }
        if ($opcao -eq '2' -and -not $env:MAPABR_OPCAO) {
            if ((Read-Host 'Seus arquivos nao poderao ser recuperados. Digite APAGAR para confirmar') -cne 'APAGAR') {
                Write-Host 'Nada foi removido.'; return
            }
        }

        $emUso = Get-Process | Where-Object { $_.Path -and $_.Path.StartsWith("$raiz\", [StringComparison]::OrdinalIgnoreCase) }
        if ($emUso) { throw 'O mapabr esta aberto. Feche a janela dele e rode o desinstalador de novo.' }

        # Sai da pasta que sera apagada; a pasta atual do usuario e devolvida no fim.
        Push-Location ([IO.Path]::GetTempPath())
        $saiu = $true
        Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'mapabr-*' -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^mapabr-[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' } |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
        $atalho = Join-Path $desktop 'Mapas Brasil.lnk'
        if (Test-Path $atalho) {
            $alvo = (New-Object -ComObject WScript.Shell).CreateShortcut($atalho).Arguments
            if ($alvo -like "*$app\run.ps1*") { Remove-Item $atalho -Force }
        }
        # Apaga somente o que o instalador criou.
        foreach ($item in 'app', 'uv', 'python', 'cache', 'install.log', 'instalacao.txt', '.mapabr') {
            $caminho = Join-Path $raiz $item
            if (Test-Path $caminho) { Remove-Item $caminho -Recurse -Force }
        }
        if (-not (Get-ChildItem $raiz -Force)) { Remove-Item $raiz -Force }

        if ($opcao -eq '2') {
            foreach ($item in 'logos', 'fontes', 'dados', 'presets', 'temas') {
                $caminho = Join-Path $pessoal $item
                if (Test-Path $caminho) { Remove-Item $caminho -Recurse -Force }
            }
            if ((Test-Path $pessoal) -and -not (Get-ChildItem $pessoal -Force)) { Remove-Item $pessoal -Force }
            Write-Host 'mapabr e arquivos pessoais removidos.'
        } else {
            Write-Host "mapabr removido. Seus arquivos continuam em $pessoal."
        }
    } catch {
        Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red
        $global:LASTEXITCODE = 1
    } finally {
        if ($saiu) { Pop-Location -ErrorAction SilentlyContinue }
    }
}
