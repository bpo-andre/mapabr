# Publica uma release: cria o rascunho, anexa os scripts, confere e so entao publica.
# Uso: ./.github/scripts/publicar.ps1 -Versao 1.0.1 -Notas notas.md [-Previa]
param(
    [Parameter(Mandatory)][string]$Versao,
    [string]$Notas,
    [switch]$Previa,
    [string]$SoGerar  # pasta: apenas gera os anexos, sem falar com o GitHub
)
$ErrorActionPreference = 'Stop'
$raiz = (Resolve-Path "$PSScriptRoot\..\..").Path
$repo = 'bpo-andre/mapabr'
if ($Versao -notmatch '^\d+\.\d+\.\d+$') { throw 'Use o formato 1.0.1.' }
$tag = "v$Versao" + $(if ($Previa) { '-previa' } else { '' })
$codigo = [regex]::Match((Get-Content "$raiz\mapabr\__init__.py" -Raw), '__version__ = "([^"]+)"').Groups[1].Value
if ($codigo -ne $Versao) { throw "O codigo esta na versao $codigo, nao $Versao." }

$pasta = if ($SoGerar) { $SoGerar } else { Join-Path ([IO.Path]::GetTempPath()) "publicar-$([guid]::NewGuid())" }
New-Item -ItemType Directory -Force $pasta | Out-Null
try {
    function Write-Anexo($nome, $texto) {
        [IO.File]::WriteAllText((Join-Path $pasta $nome), ($texto -replace "`r`n", "`n"))
    }
    foreach ($nome in 'install.ps1', 'install.sh', 'uninstall.ps1', 'uninstall.sh') {
        Write-Anexo $nome (Get-Content "$raiz\$nome" -Raw -Encoding utf8)
    }
    foreach ($par in @(('install.ps1', 'install-fixo.ps1', "`$versaoFixa = ''", "`$versaoFixa = '$tag'"),
            ('install.sh', 'install-fixo.sh', 'local versao_fixa=""', "local versao_fixa=`"$tag`""))) {
        $texto = Get-Content "$raiz\$($par[0])" -Raw -Encoding utf8
        if (-not $texto.Contains($par[2])) { throw "Marcador de versao ausente em $($par[0])." }
        Write-Anexo $par[1] $texto.Replace($par[2], $par[3])
    }
    if ($SoGerar) { return }

    Push-Location $raiz
    try {
        $sha = git rev-parse HEAD
        if (-not (git branch -r --contains $sha)) { throw 'Envie o commit ao GitHub antes de publicar.' }
        $base = "https://github.com/$repo/releases"
        $corpo = @"
## Instalar esta versao (fica fixada)

Windows (PowerShell):
``````powershell
irm $base/download/$tag/install-fixo.ps1 | iex
``````
Mac (Terminal):
``````bash
curl -LsSf $base/download/$tag/install-fixo.sh | bash
``````

## Instalar a ultima versao (atualiza sozinho)

``````powershell
irm $base/latest/download/install.ps1 | iex
``````
``````bash
curl -LsSf $base/latest/download/install.sh | bash
``````

"@
        $corpo = $corpo.Replace('Instalar esta versao', "Instalar esta vers$([char]0xE3)o").Replace('a ultima versao', "a $([char]0xFA)ltima vers$([char]0xE3)o")
        if ($Notas) { $corpo += Get-Content $Notas -Raw -Encoding utf8 }
        $arquivoNotas = Join-Path $pasta 'notas.txt'
        [IO.File]::WriteAllText($arquivoNotas, $corpo)
        $anexos = Get-ChildItem $pasta -File | Where-Object Name -Match '\.(ps1|sh)$'
        gh release create $tag --repo $repo --draft --target $sha --title "mapabr $($tag.TrimStart('v'))" --notes-file $arquivoNotas @($anexos.FullName)
        if ($LASTEXITCODE) { throw 'Falha ao criar o rascunho.' }
        $enviados = @(gh release view $tag --repo $repo --json assets --jq '.assets[].name')
        $faltam = $anexos.Name | Where-Object { $_ -notin $enviados }
        if ($faltam -or $enviados.Count -ne 6) { throw "Anexos incompletos; a release continua em rascunho. Faltam: $faltam" }
        if ($Previa) { gh release edit $tag --repo $repo --draft=false --prerelease }
        else { gh release edit $tag --repo $repo --draft=false --latest }
        if ($LASTEXITCODE) { throw 'Falha ao publicar.' }
    } finally { Pop-Location }
} finally {
    if (-not $SoGerar) { Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue }
}
