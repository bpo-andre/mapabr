"""Associação de cidades por nome, sem IA, e substituição determinística."""
import hashlib
import re
import unicodedata
from dataclasses import dataclass
from difflib import SequenceMatcher

from .geo import Municipio, municipios

NOTA_MINIMA = 0.86
FOLGA_MINIMA = 0.03

ESTADOS = dict(zip(
    "AC AL AP AM BA CE DF ES GO MA MT MS MG PA PB PR PE PI RJ RN RS RO RR SC SP SE TO".split(),
    ["Acre", "Alagoas", "Amapá", "Amazonas", "Bahia", "Ceará", "Distrito Federal", "Espírito Santo",
     "Goiás", "Maranhão", "Mato Grosso", "Mato Grosso do Sul", "Minas Gerais", "Pará", "Paraíba",
     "Paraná", "Pernambuco", "Piauí", "Rio de Janeiro", "Rio Grande do Norte", "Rio Grande do Sul",
     "Rondônia", "Roraima", "Santa Catarina", "São Paulo", "Sergipe", "Tocantins"],
))


def normalizar(texto: str) -> str:
    sem_acento = unicodedata.normalize("NFKD", texto).encode("ascii", "ignore").decode()
    return " ".join(re.sub(r"[^a-z0-9_]+", " ", sem_acento.lower()).split())


_POR_NOME_UF = {normalizar(nome): sigla for sigla, nome in ESTADOS.items()}


def sigla_uf(texto: str) -> str | None:
    t = texto.strip().upper()
    return t if t in ESTADOS else _POR_NOME_UF.get(normalizar(texto))


@dataclass(frozen=True)
class Resultado:
    uf: str
    cidade: str
    municipio: Municipio | None
    metodo: str  # codigo, exato, apelido, proximidade, substituta, sem_posicao
    nota: float = 0.0


def _compacto(nome: str) -> str:
    return nome.replace(" ", "")


def _procurar(uf, cidade, codigo, nomes, por_codigo, apelidos):
    if codigo in por_codigo and por_codigo[codigo].uf == uf:
        return por_codigo[codigo], "codigo", 1.0
    alvo = _compacto(normalizar(cidade))
    if alvo in nomes:
        return nomes[alvo], "exato", 1.0
    oficial = _compacto(apelidos.get((uf, normalizar(cidade)), ""))
    if oficial in nomes:
        return nomes[oficial], "apelido", 1.0
    notas = sorted(((SequenceMatcher(None, alvo, n).ratio(), n) for n in nomes), reverse=True)
    melhor, nome = notas[0]
    segundo = notas[1][0] if len(notas) > 1 else 0.0
    if alvo and melhor >= NOTA_MINIMA and melhor - segundo >= FOLGA_MINIMA:
        return nomes[nome], "proximidade", melhor
    return None, "sem_posicao", melhor


def associar(linhas, apelidos=None, substituir=True) -> dict:
    """{(uf informada, cidade informada): Resultado}.

    Cidades encontradas são resolvidas primeiro. Cada cidade não encontrada recebe, na mesma
    UF, um município que não seja capital nem esteja em uso, escolhido pelo SHA-256 de UF,
    nome e código. O resultado não depende da ordem das linhas.
    """
    por_uf: dict = {}
    por_codigo = {}
    for m in municipios():
        por_uf.setdefault(m.uf, {})[_compacto(normalizar(m.nome))] = m
        por_codigo[m.codigo] = m

    pedidos: dict = {}
    for r in linhas:
        chave = (r["uf"], r["cidade"])
        pedidos[chave] = pedidos.get(chave) or r.get("codigo_ibge", "")

    saida, pendentes, usados = {}, [], set()
    for (uf_txt, cidade), codigo in pedidos.items():
        uf = sigla_uf(uf_txt)
        if uf is None:
            saida[(uf_txt, cidade)] = Resultado(uf_txt, cidade, None, "sem_posicao")
            continue
        m, metodo, nota = _procurar(uf, cidade, codigo, por_uf[uf], por_codigo, apelidos or {})
        if m:
            usados.add(m.codigo)
            saida[(uf_txt, cidade)] = Resultado(uf, cidade, m, metodo, nota)
        else:
            pendentes.append((uf, normalizar(cidade), uf_txt, cidade, nota))

    trocas: dict = {}
    for uf, nome, uf_txt, cidade, nota in sorted(pendentes):
        if (uf, nome) not in trocas:
            livres = [m for m in por_uf[uf].values() if not m.capital and m.codigo not in usados]
            escolhida = None
            if substituir and livres:
                escolhida = min(livres, key=lambda m: hashlib.sha256(
                    f"{uf}|{nome}|{m.codigo}".encode()).digest())
                usados.add(escolhida.codigo)
            trocas[(uf, nome)] = escolhida
        m = trocas[(uf, nome)]
        saida[(uf_txt, cidade)] = Resultado(uf, cidade, m, "substituta" if m else "sem_posicao", nota)
    return saida
