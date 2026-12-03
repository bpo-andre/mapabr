#!/usr/bin/env bash
# Desinstalador do mapabr para Mac.
set -euo pipefail

tamanho() {
  if [ -d "$1" ]; then du -sh "$1" | cut -f1; else echo 0; fi
}

perguntar() {
  local resposta=""
  # Com "curl | bash" a entrada padrão é o próprio script, por isso lê do terminal.
  read -r -p "$1" resposta </dev/tty || true
  printf '%s' "$resposta"
}

main() {
  local raiz="${MAPABR_DIR:-$HOME/mapabr-app}"
  local app="$raiz/app"
  local pessoal="${MAPABR_HOME:-$HOME/Library/Application Support/mapabr}"
  local atalho="${MAPABR_DESKTOP:-$HOME/Desktop}/Mapas Brasil.command"
  local opcao item

  if [ ! -f "$raiz/.mapabr" ]; then
    echo "Nenhuma instalação do mapabr encontrada em $raiz."
    return 0
  fi
  echo "Programa, Python e bibliotecas: $raiz ($(tamanho "$raiz"))"
  echo "Seus arquivos (logos, fontes, dados, presets): $pessoal ($(tamanho "$pessoal"))"
  if [ -f "$raiz/instalacao.txt" ]; then
    echo
    echo "O que a máquina já tinha antes do mapabr (não será removido):"
    sed 's/^/  /' "$raiz/instalacao.txt"
  fi
  echo
  echo "  1 - Remover o programa e o Python dele, mantendo os seus arquivos"
  echo "  2 - Remover tudo, inclusive os seus arquivos"
  echo "  0 - Cancelar"
  opcao="${MAPABR_OPCAO:-$(perguntar 'Digite 1, 2 ou 0: ')}"
  case "$opcao" in 1 | 2) ;; *) echo "Nada foi removido."; return 0 ;; esac
  if [ "$opcao" = 2 ] && [ -z "${MAPABR_OPCAO:-}" ]; then
    if [ "$(perguntar 'Seus arquivos não poderão ser recuperados. Digite APAGAR para confirmar: ')" != APAGAR ]; then
      echo "Nada foi removido."
      return 0
    fi
  fi

  if command -v pgrep >/dev/null && pgrep -f "$app/.venv" >/dev/null; then
    echo "ERRO: o mapabr está aberto. Feche a janela dele e rode o desinstalador de novo."
    return 1
  fi

  cd /
  if [ -f "$atalho" ] && grep -qF "$app/run.sh" "$atalho"; then rm -f "$atalho"; fi
  # Apaga somente o que o instalador criou.
  for item in app uv python cache install.log instalacao.txt .mapabr; do rm -rf "${raiz:?}/$item"; done
  rmdir "$raiz" 2>/dev/null || true

  if [ "$opcao" = 2 ]; then
    for item in logos fontes dados presets temas; do rm -rf "${pessoal:?}/$item"; done
    rm -f "$pessoal/.DS_Store"
    rmdir "$pessoal" 2>/dev/null || true
    echo "mapabr e arquivos pessoais removidos."
  else
    echo "mapabr removido. Seus arquivos continuam em $pessoal."
  fi
}

main "$@"
exit
