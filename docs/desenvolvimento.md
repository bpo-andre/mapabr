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
uv run python dev/scripts/gerar_imagens.py        # imagens do README
uv run python dev/scripts/gerar_exemplo.py        # CSV fictício de exemplo
uv run python dev/scripts/build_geo.py <PASTA>    # base geográfica em assets/geo
```

`build_geo.py` espera, em `<PASTA>`:

| Arquivo | Origem |
|---|---|
| `municipios.csv`, `estados.csv` | pasta `csv/` de [kelvins/municipios-brasileiros](https://github.com/kelvins/municipios-brasileiros) |
| `ibge_mun.json` | https://servicodados.ibge.gov.br/api/v1/localidades/municipios |
| `ufs.geojson` | https://servicodados.ibge.gov.br/api/v3/malhas/paises/BR?formato=application/vnd.geo%2Bjson&intrarregiao=UF&qualidade=minima |

## Estrutura

```
app/        interface (Streamlit)
mapabr/     leitura, associação de cidades, desenho do SVG e verificação do ambiente
assets/geo/ municípios e contornos das UFs
data/       catálogo incluído no programa
themes/     identidades visuais (somente cores)
presets/    tipos de mapa
docs/       imagens do README e esta página
```

## Publicação

- O que for enviado à branch `main` chega aos usuários na próxima abertura do programa.
- O repositório é público. Tudo em `data/` fica visível e permanece no histórico, inclusive todas as
  planilhas e colunas de um Excel, mesmo as ocultas.
- Logos e fontes ficam fora do repositório.
- O endereço do repositório está em `install.ps1`, `install.sh`, `run.ps1`, `run.sh` e no README.
- A versão do `uv` usada na instalação é fixada em `install.ps1` e `install.sh`.
