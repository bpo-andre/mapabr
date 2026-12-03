# Desenvolvimento

Anotações de manutenção. Para instalar e usar o mapabr, veja o [README](../README.md).

Os comandos são executados na raiz do projeto e exigem o [uv](https://docs.astral.sh/uv/).

## Ambiente e aplicativo

```bash
uv sync                                # cria ou atualiza o ambiente virtual
uv run streamlit run app/main.py       # abre o aplicativo
uv run python -m mapabr.verificar      # confere o ambiente
```

## Dependências

```bash
uv add <pacote>        # acrescenta
uv remove <pacote>     # retira
uv lock                # regrava o uv.lock depois de editar o pyproject.toml
```

Os instaladores usam `--locked`: um `uv.lock` desatualizado impede a instalação.

## Testes e scripts auxiliares

Os comandos abaixo dependem da pasta local `dev/`, que **não é versionada**.

```bash
uv run --with pytest pytest -c dev/pytest.ini -p no:cacheprovider
uv run python dev/scripts/gerar_imagens.py        # imagens SVG do README
uv run --with playwright python dev/scripts/capturar_tela.py <URL>  # captura da interface
uv run python dev/scripts/gerar_exemplo.py        # CSV fictício de exemplo
uv run python dev/scripts/build_geo.py <PASTA>    # base geográfica em assets/geo
```

`build_geo.py` espera, em `<PASTA>`:

| Arquivo | Origem |
|---|---|
| `municipios.csv`, `estados.csv` | pasta `csv/` de [kelvins/municipios-brasileiros](https://github.com/kelvins/municipios-brasileiros) |
| `ibge_mun.json` | https://servicodados.ibge.gov.br/api/v1/localidades/municipios |
| `ufs.geojson` | https://servicodados.ibge.gov.br/api/v3/malhas/paises/BR?formato=application/vnd.geo%2Bjson&intrarregiao=UF&qualidade=minima |

## Comportamentos a preservar

- Os scripts `.ps1` rodam na janela do usuário: devolvem as variáveis de ambiente e a pasta atual.
- O botão de encerrar sai com código 0, para `run.ps1` fechar sem acusar erro.
- Linhas cuja cidade é um texto de "não informada" são removidas na leitura (`SEM_CIDADE`, em
  `mapabr/data.py`).
- Em "cidades", card e gráfico contam os mesmos pontos desenhados.
- Cada texto do card e do gráfico tem uma opção própria para ocultar.

- A área principal mostra somente o mapa: sem tabelas, contadores ou avisos sobre linhas e cidades.

- Fora a linha de instalação do README, nada baixa e executa script: sem `Invoke-Expression`, sem
  `ExecutionPolicy Bypass`, e o `uv` vem do pacote oficial com SHA-256 fixado nos instaladores.
  Ao mudar a versão do `uv`, atualize os quatro hashes.
- Não teste instaladores iniciando um terminal com download e execução na linha de comando.
- Todo temporário criado pelos scripts é apagado, com sucesso ou erro.

## Estrutura

```
app/        interface (Streamlit)
mapabr/     leitura, associação de cidades, desenho do SVG, verificação do ambiente
            e encerramento do servidor
assets/geo/ municípios e contornos das UFs
data/       catálogo incluído no programa
themes/     identidades visuais (somente cores)
presets/    tipos de mapa
docs/       imagens do README e esta página
```

## Publicação

- A captura da interface deve ser feita com `MAPABR_HOME` apontando para uma pasta vazia.
- Os usuários recebem **releases**: a linha de instalação baixa o instalador anexado a elas, e nada
  que eles executam vem do `main`. (A linha antiga, pelo `main`, ainda funciona para quem a copiou.)
- Para publicar a versão `X.Y.Z`:
  1. atualize `__version__` em `mapabr/__init__.py` e `version` em `pyproject.toml`, e rode `uv lock`;
  2. envie para um branch `preparo/X.Y.Z` e espere o workflow `testes` passar;
  3. `./.github/scripts/publicar.ps1 -Versao X.Y.Z -Previa` e
     `gh workflow run testes.yml --ref preparo/X.Y.Z -f tag=vX.Y.Z-previa`;
  4. passando, `./.github/scripts/publicar.ps1 -Versao X.Y.Z -Notas <notas.md>`, no mesmo commit, e
     leve-o ao `main`;
  5. `gh workflow run testes.yml -f tag=vX.Y.Z` e apague o pré-lançamento
     (`gh release delete vX.Y.Z-previa --cleanup-tag`) e o branch.
- Não crie releases à mão: sem os anexos, a linha de instalação da última versão deixa de funcionar.
- O workflow usa só os executores padrão, gratuitos em repositório público.
- O repositório é público. Tudo em `data/` fica visível e permanece no histórico, inclusive todas as
  planilhas e colunas de um Excel, mesmo as ocultas.
- Logos e fontes ficam fora do repositório.
- O endereço do repositório está em `install.ps1`, `install.sh`, `run.ps1`, `run.sh` e no README.
- A versão do `uv` usada na instalação é fixada em `install.ps1` e `install.sh`.
