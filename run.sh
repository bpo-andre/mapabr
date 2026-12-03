#!/usr/bin/env bash
# Abre o mapabr no navegador. Nas cópias instaladas, atualiza antes.
main() {
  local repo="bpo-andre/mapabr" app remota
  app="$(cd "$(dirname "$0")" && pwd)"
  export PATH="$HOME/.local/bin:$PATH"
  if [ -f "$app/.instalado" ]; then
    local raiz
    raiz="$(dirname "$app")"
    export PATH="$raiz/uv:$PATH"
    unset PYTHONPATH PYTHONHOME VIRTUAL_ENV UV_PROJECT_ENVIRONMENT UV_PYTHON
    export UV_PYTHON_INSTALL_DIR="$raiz/python" UV_CACHE_DIR="$raiz/cache"
    export UV_PYTHON_PREFERENCE=only-managed UV_PYTHON_INSTALL_BIN=0
    rm -f "$raiz/uv/uvx"  # sobra de instalações anteriores
    remota=""
    if [ ! -f "$app/.fixada" ]; then
      remota="$(curl -fsSLI -m 5 -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest" 2>/dev/null)"
      remota="${remota##*/releases/tag/}"
    fi
    if [[ "$remota" =~ ^v[0-9.]+$ ]] && [ "$remota" != "$(cat "$app/.versao" 2>/dev/null)" ]; then
      echo "Nova versão encontrada, atualizando..."
      MAPABR_DIR="$(dirname "$app")" MAPABR_SEM_ABRIR=1 MAPABR_VERSAO= bash "$app/install.sh" ||
        echo "Não foi possível atualizar. Abrindo a versão instalada."
    fi
  fi
  cd "$app" || exit 1
  echo "Abrindo no navegador. Mantenha esta janela aberta durante o uso."
  uv run --frozen --no-dev streamlit run app/main.py
}

main "$@"
exit
