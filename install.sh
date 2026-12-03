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

limpar() {
  find "$1" -mindepth 1 -maxdepth 1 ! -name .venv -exec rm -rf {} +
}

main() {
  local repo="bpo-andre/mapabr"
  local raiz="${MAPABR_DIR:-$HOME/mapabr-app}"
  local app="$raiz/app" tmp novo
  tmp="$(mktemp -d)"
  mkdir -p "$raiz"
  trap 'echo "ERRO: a instalação parou. Confira a internet e as mensagens acima e tente de novo."' ERR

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
  if [ ! -x "$raiz/uv/uv" ] && [ ! -x "$raiz/uv/uv.exe" ]; then
    curl -LsSf https://astral.sh/uv/0.13.12/install.sh | env UV_UNMANAGED_INSTALL="$raiz/uv" sh
  fi

  echo "2 de 4: baixando o programa..."
  if [ -n "${MAPABR_ZIP:-}" ]; then cp "$MAPABR_ZIP" "$tmp/mapabr.zip"
  else curl -LsSf -o "$tmp/mapabr.zip" "https://github.com/$repo/archive/refs/heads/main.zip"; fi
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
  curl -fsS -m 5 -H "Accept: application/vnd.github.sha" \
    "https://api.github.com/repos/$repo/commits/main" > "$app/.versao" 2>/dev/null || true

  echo "4 de 4: criando o atalho..."
  if [ -z "${MAPABR_SEM_ATALHO:-}" ]; then
    local atalho="$HOME/Desktop/Mapas Brasil.command"
    printf '#!/usr/bin/env bash\nexec bash "%s/run.sh"\n' "$app" > "$atalho"
    chmod +x "$atalho"
  fi
  rm -rf "$tmp"
  echo 'Pronto! Use o atalho "Mapas Brasil" na área de trabalho.'
  [ -n "${MAPABR_SEM_ABRIR:-}" ] || exec bash "$app/run.sh"
}

main "$@"
