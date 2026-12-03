#!/usr/bin/env bash
# Instalador do mapabr para Mac. Pode ser executado de novo para reparar ou atualizar.
set -euo pipefail

# Descreve o Python que a máquina já tinha, sem disparar a instalação das ferramentas da Apple.
python_existente() {
  local nome caminho versao achados=""
  for nome in python3 python; do
    caminho="$(command -v "$nome" 2>/dev/null)" || continue
    if [ "$caminho" = /usr/bin/python3 ] && [ "$(uname)" = Darwin ] && ! xcode-select -p >/dev/null 2>&1; then
      continue
    fi
    versao="$("$caminho" --version 2>&1)" || continue
    case "$versao" in "Python "[0-9]*) achados="$achados$versao em $caminho; " ;; esac
  done
  printf '%s' "${achados:-nenhum encontrado}"
}

# Pacote oficial do uv, em versão fixa: baixado como arquivo e conferido antes de extrair.
instalar_uv() {
  local destino="$1" versao="0.13.12" alvo esperado calculado
  case "$(uname -s)-$(uname -m)" in
    Darwin-arm64) alvo="aarch64-apple-darwin"; esperado="d905e1a64548255c3ed1235fc933e5f7d0d5b7351d2b458c715d47577fe1412c" ;;
    Darwin-x86_64) alvo="x86_64-apple-darwin"; esperado="ed4e96c5b2c69dc1d3f0866ad5e3b659eeb6bd3e0f2dcf60b7c7d8fa39e77e72" ;;
    *) echo "ERRO: sistema não suportado: $(uname -s) $(uname -m)."; return 1 ;;
  esac
  if [ -n "${MAPABR_UV_PACOTE:-}" ]; then cp "$MAPABR_UV_PACOTE" "$TMP_MAPABR/uv.tar.gz"
  else
    curl -LsSf -o "$TMP_MAPABR/uv.tar.gz" \
      "https://github.com/astral-sh/uv/releases/download/$versao/uv-$alvo.tar.gz"
  fi
  if command -v shasum >/dev/null; then calculado="$(shasum -a 256 "$TMP_MAPABR/uv.tar.gz")"
  else calculado="$(sha256sum "$TMP_MAPABR/uv.tar.gz")"; fi
  if [ "${calculado%% *}" != "$esperado" ]; then
    echo "ERRO: o pacote do uv não confere com o esperado. Nada foi executado."
    return 1
  fi
  tar -xzf "$TMP_MAPABR/uv.tar.gz" -C "$TMP_MAPABR"
  mkdir -p "$destino"
  cp "$TMP_MAPABR/uv-$alvo/uv" "$destino/uv"
  chmod +x "$destino/uv"
}

# Sempre apaga os temporários; numa primeira instalação que falhe, apaga também o que ela criou.
ao_sair() {
  local codigo=$?
  rm -rf "${TMP_MAPABR:-}"
  if [ "$codigo" -ne 0 ]; then
    local item
    for item in ${CRIADOS_MAPABR:-}; do rm -rf "${RAIZ_MAPABR:?}/$item"; done
    echo "ERRO: a instalação parou. Confira a internet e as mensagens acima e tente de novo."
  fi
}

limpar() {
  find "$1" -mindepth 1 -maxdepth 1 ! -name .venv -exec rm -rf {} +
}

main() {
  local repo="bpo-andre/mapabr"
  local raiz="${MAPABR_DIR:-$HOME/mapabr-app}"
  local app="$raiz/app" tmp novo item
  TMP_MAPABR="$(mktemp -d "${TMPDIR:-/tmp}/mapabr.XXXXXXXX")"
  tmp="$TMP_MAPABR"
  RAIZ_MAPABR="$raiz"
  CRIADOS_MAPABR=""
  if [ ! -f "$app/.instalado" ]; then
    for item in app uv python cache; do [ -e "$raiz/$item" ] || CRIADOS_MAPABR="$CRIADOS_MAPABR $item"; done
  fi
  trap ao_sair EXIT
  mkdir -p "$raiz"

  touch "$raiz/.mapabr"

  # Memoriza, só na primeira instalação, o que a máquina já tinha.
  if [ ! -f "$raiz/instalacao.txt" ]; then
    {
      echo "primeira_instalacao=$(date +%Y-%m-%dT%H:%M:%S)"
      echo "python_anterior=$(python_existente)"
      echo "uv_anterior=$(command -v uv || echo 'nenhum encontrado')"
    } > "$raiz/instalacao.txt"
  fi

  # uv, Python, cache e ambiente virtual ficam dentro da pasta do mapabr: nada global é usado ou alterado.
  unset PYTHONPATH PYTHONHOME VIRTUAL_ENV UV_PROJECT_ENVIRONMENT UV_PYTHON
  export UV_PYTHON_INSTALL_DIR="$raiz/python" UV_CACHE_DIR="$raiz/cache"
  export UV_PYTHON_PREFERENCE=only-managed UV_PYTHON_INSTALL_BIN=0

  echo "1 de 4: verificando o uv..."
  export PATH="$raiz/uv:$PATH"
  if [ ! -x "$raiz/uv/uv" ]; then instalar_uv "$raiz/uv"; fi

  echo "2 de 4: baixando o programa..."
  # Preenchida na publicação do arquivo install-fixo.sh de cada release.
  local versao_fixa=""
  local pedida="${MAPABR_VERSAO:-$versao_fixa}" tag=""
  unset MAPABR_VERSAO
  if [ -n "$pedida" ]; then
    [[ "$pedida" =~ ^v?[0-9]+\.[0-9]+(\.[0-9]+)?(-previa)?$ ]] || { echo "ERRO: versão inválida: $pedida. Use o formato 1.0.0."; exit 1; }
    tag="v${pedida#v}"
    [[ "$tag" =~ ^v[0-9]+\.[0-9]+$ ]] && tag="$tag.0"
  fi
  if [ -n "${MAPABR_ZIP:-}" ]; then cp "$MAPABR_ZIP" "$tmp/mapabr.zip"
  else
    if [ -z "$tag" ]; then
      # A página "latest" redireciona para a última release publicada.
      tag="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest")"
      tag="${tag##*/releases/tag/}"
      [[ "$tag" =~ ^v[0-9.]+$ ]] || { echo "ERRO: nenhuma versão publicada foi encontrada."; exit 1; }
    fi
    echo "Versão: $tag"
    curl -LsSf -o "$tmp/mapabr.zip" "https://github.com/$repo/archive/refs/tags/$tag.zip" ||
      { echo "ERRO: não foi possível baixar a versão $tag. Confira em https://github.com/$repo/releases"; exit 1; }
  fi
  unzip -q "$tmp/mapabr.zip" -d "$tmp/x"
  novo="$(find "$tmp/x" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
  [ -f "$novo/app/main.py" ] || { echo "ERRO: pacote baixado incompleto."; exit 1; }
  local copia=""
  if [ -d "$app" ]; then
    [ -f "$app/.instalado" ] || { echo "ERRO: $app existe e não foi criada por este instalador."; exit 1; }
    copia="$tmp/anterior"
    mkdir "$copia"
    find "$app" -mindepth 1 -maxdepth 1 ! -name .venv -exec cp -R {} "$copia/" \;
  else mkdir -p "$app"; fi

  echo "3 de 4: instalando Python e dependências (pode demorar na primeira vez)..."
  if ! { limpar "$app" && touch "$app/.instalado" && cp -R "$novo/." "$app/" &&
         (cd "$app" && "$raiz/uv/uv" sync --locked --no-dev &&
          "$raiz/uv/uv" run --frozen --no-dev python -m mapabr.verificar); }; then
    if [ -n "$copia" ]; then
      echo "Restaurando a versão anterior..."
      limpar "$app"
      cp -R "$copia/." "$app/"
    fi
    echo "ERRO: não foi possível instalar. Confira a internet e as mensagens acima e tente de novo."
    exit 1
  fi
  [ -n "$tag" ] || tag="v$(sed -n 's/^__version__ = "\(.*\)"/\1/p' "$app/mapabr/__init__.py" | tr -d '\r')"
  echo "$tag" > "$app/.versao"
  # Versão escolhida pelo usuário fica fixada: o programa não a troca sozinho.
  if [ -n "$pedida" ]; then touch "$app/.fixada"; fi

  # Limpeza: sobras do instalador anterior e versões antigas das bibliotecas no cache.
  rm -f "$raiz/uv/uvx" "$raiz/install.log"
  "$raiz/uv/uv" cache prune || echo "Aviso: o cache não foi reduzido."

  echo "4 de 4: criando o atalho..."
  if [ -z "${MAPABR_SEM_ATALHO:-}" ]; then
    local atalho="$HOME/Desktop/Mapas Brasil.command"
    printf '#!/usr/bin/env bash\nexec bash "%s/run.sh"\n' "$app" > "$atalho"
    chmod +x "$atalho"
  fi
  rm -rf "$tmp"
  trap - EXIT
  echo 'Pronto! Use o atalho "Mapas Brasil" na área de trabalho.'
  [ -n "${MAPABR_SEM_ABRIR:-}" ] || exec bash "$app/run.sh"
}

main "$@"
exit
