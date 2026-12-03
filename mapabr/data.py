"""Leitura de CSV e XLSX e catálogo grupo > conjunto > versão."""
import csv
import io
import re
from dataclasses import dataclass

from openpyxl import load_workbook

from .match import normalizar
from .paths import RAIZ, ler_json, pasta_usuario

COLUNAS = ("uf", "cidade", "nome_indicador", "indicador")
EXTENSOES = (".csv", ".xlsx", ".xlsm")
LINHAS_ATE_CABECALHO = 100
# textos que sistemas de origem gravam no lugar da cidade quando ela falta (já normalizados)
SEM_CIDADE = ("cidade nao informada", "nao informada", "nao informado")


@dataclass
class Tabela:
    planilha: str  # vazio em CSV
    linha_cabecalho: int
    linhas: list
    erros: list


def numero(valor) -> float:
    """Converte número do Excel ou texto em formato brasileiro ('1.234,5')."""
    if isinstance(valor, bool):
        raise ValueError(valor)
    if isinstance(valor, (int, float)):
        n = float(valor)
    else:
        t = str(valor).strip().replace("R$", "").replace("\xa0", "").replace(" ", "")
        if "," in t and t.rfind(",") > t.rfind("."):
            t = t.replace(".", "").replace(",", ".")
        elif re.fullmatch(r"-?[1-9]\d{0,2}(\.\d{3})+", t):
            t = t.replace(".", "")
        else:
            t = t.replace(",", "")
        n = float(t)
    if n != n or n in (float("inf"), float("-inf")):
        raise ValueError(valor)
    return n


def _texto(valor) -> str:
    if valor is None:
        return ""
    if isinstance(valor, float) and valor.is_integer():
        valor = int(valor)  # codigo_ibge costuma vir como número
    return str(valor).strip()


def _nome_coluna(valor) -> str:
    return "_".join(normalizar(_texto(valor)).replace("_", " ").split())


def _achar_cabecalho(matriz):
    """(posição, {coluna: índice}) da primeira linha com todas as colunas, ou (None, faltando)."""
    faltando = list(COLUNAS)
    for posicao, campos in enumerate(matriz[:LINHAS_ATE_CABECALHO]):
        indices: dict = {}
        for i, campo in enumerate(campos):
            indices.setdefault(_nome_coluna(campo), i)
        ausentes = [c for c in COLUNAS if c not in indices]
        if not ausentes:
            usadas = {c: indices[c] for c in (*COLUNAS, "codigo_ibge") if c in indices}
            return posicao, usadas
        if len(ausentes) < len(faltando):
            faltando = ausentes
    return None, faltando


def _ler_dados(matriz, posicao, indices, planilha) -> Tabela:
    linhas, erros = [], []
    onde = f"Planilha '{planilha}', linha" if planilha else "Linha"
    for n, campos in enumerate(matriz[posicao + 1:], start=posicao + 2):
        bruto = {c: campos[i] if i < len(campos) else None for c, i in indices.items()}
        if not any(_texto(v) for v in bruto.values()):
            continue
        r = {c: _texto(bruto.get(c)) for c in (*COLUNAS, "codigo_ibge")}
        if normalizar(r["cidade"]).startswith(SEM_CIDADE):
            erros.append(f"{onde} {n}: removida, cidade não informada")
            continue
        vazias = [c for c in COLUNAS if not r[c]]
        if vazias:
            erros.append(f"{onde} {n}: ignorada, sem {', '.join(vazias)}")
            continue
        try:
            r["indicador"] = numero(bruto["indicador"])
        except ValueError:
            erros.append(f"{onde} {n}: indicador inválido ({r['indicador']!r})")
            continue
        linhas.append(r)
    return Tabela(planilha, posicao + 1, linhas, erros)


def _decodificar(conteudo: bytes) -> str:
    """UTF-8 ou, para arquivos salvos pelo Excel em português, Windows-1252."""
    try:
        return conteudo.decode("utf-8-sig")
    except UnicodeDecodeError:
        return conteudo.decode("cp1252", errors="replace")


def _matrizes_csv(conteudo: bytes):
    texto = _decodificar(conteudo)
    for separador in ";\t,":
        try:
            yield "", list(csv.reader(io.StringIO(texto, newline=""), delimiter=separador))
        except csv.Error as erro:
            raise ValueError("O arquivo não é um CSV válido.") from erro


def _matrizes_xlsx(conteudo: bytes):
    try:
        # data_only: usa o resultado gravado das fórmulas
        livro = load_workbook(io.BytesIO(conteudo), read_only=True, data_only=True)
    except Exception as erro:
        raise ValueError("Não foi possível abrir o Excel. Verifique se o arquivo é .xlsx, "
                         "sem senha e não está corrompido.") from erro
    try:
        for aba in sorted(livro.worksheets, key=lambda a: a.sheet_state != "visible"):
            aba.reset_dimensions()  # alguns geradores gravam o tamanho errado
            try:
                matriz = [list(linha) for linha in aba.iter_rows(values_only=True)]
            except Exception as erro:
                raise ValueError(f"Não foi possível ler a planilha '{aba.title}'.") from erro
            yield aba.title, matriz
    finally:
        livro.close()


def ler_tabelas(conteudo: bytes) -> list[Tabela]:
    """Todas as tabelas com cabeçalho válido: uma por planilha, ou uma no caso de CSV.

    O cabeçalho pode estar em qualquer das primeiras linhas e as colunas em qualquer ordem.
    """
    if conteudo.startswith(b"\xd0\xcf\x11\xe0"):
        raise ValueError("Arquivo .xls antigo ou protegido por senha. Salve como .xlsx sem senha.")
    excel = conteudo.startswith(b"PK")
    tabelas, faltas = [], []
    for planilha, matriz in (_matrizes_xlsx if excel else _matrizes_csv)(conteudo):
        posicao, achado = _achar_cabecalho(matriz)
        if posicao is None:
            faltas.append((planilha, achado))
            continue
        tabelas.append(_ler_dados(matriz, posicao, achado, planilha))
        if not excel:
            break
    if tabelas:
        return tabelas
    if excel:
        detalhe = "; ".join(f"'{p}' (falta {', '.join(f)})" for p, f in faltas)
    else:
        detalhe = "falta " + ", ".join(min((f for _, f in faltas), key=len))
    raise ValueError(f"Cabeçalho não encontrado. São necessárias as colunas {', '.join(COLUNAS)} "
                     f"em uma mesma linha, entre as {LINHAS_ATE_CABECALHO} primeiras: {detalhe}.")


def catalogo() -> dict:
    """{grupo: {conjunto: {"titulo": str, "versoes": {nome: Path}}}}, versão mais nova primeiro."""
    saida: dict = {}
    for raiz in (RAIZ / "data", pasta_usuario() / "dados"):
        for arquivo in sorted(raiz.glob("*/*/*")):
            if arquivo.suffix.lower() not in EXTENSOES or arquivo.name.startswith("~$"):
                continue  # ~$ é o arquivo temporário do Excel aberto
            pasta = arquivo.parent
            titulo = (ler_json(pasta / "info.json") or {}).get("titulo", pasta.name)
            versoes = saida.setdefault(pasta.parent.name, {}).setdefault(
                pasta.name, {"titulo": titulo, "versoes": {}})["versoes"]
            nome = arquivo.name if arquivo.stem in versoes else arquivo.stem
            versoes[nome] = arquivo
    for grupo in saida.values():
        for conjunto in grupo.values():
            conjunto["versoes"] = dict(sorted(conjunto["versoes"].items(), reverse=True))
    return saida


def apelidos() -> dict:
    """data/aliases.csv e o do usuário: uf;nome;nome_oficial."""
    saida = {}
    for arquivo in (RAIZ / "data" / "aliases.csv", pasta_usuario() / "dados" / "aliases.csv"):
        if arquivo.exists():
            texto = _decodificar(arquivo.read_bytes())
            for r in csv.DictReader(io.StringIO(texto, newline=""), delimiter=";"):
                uf, nome, oficial = (r.get(c) or "" for c in ("uf", "nome", "nome_oficial"))
                if uf and nome and oficial:
                    saida[(uf.strip().upper(), normalizar(nome))] = normalizar(oficial)
    return saida
