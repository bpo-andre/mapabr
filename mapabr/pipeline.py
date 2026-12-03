"""Das linhas do CSV aos pontos do mapa."""
from .match import associar
from .render import Ponto


def preparar(linhas, indicador, apelidos=None, substituir=True):
    """Retorna (pontos, relatório, total por UF) do indicador escolhido.

    A associação considera o arquivo inteiro, para a mesma cidade cair no mesmo lugar em
    todos os indicadores.
    """
    resultados = associar(linhas, apelidos, substituir)
    pontos: dict = {}
    relatorio: dict = {}
    totais: dict = {}
    for r in linhas:
        if r["nome_indicador"] != indicador:
            continue
        res = resultados[(r["uf"], r["cidade"])]
        totais[res.uf] = totais.get(res.uf, 0) + r["indicador"]
        m = res.municipio
        if res.metodo not in ("exato", "codigo"):
            relatorio[(res.uf, res.cidade)] = {
                "uf": res.uf, "cidade_informada": res.cidade, "situacao": res.metodo,
                "cidade_no_mapa": m.nome if m else "", "similaridade": round(res.nota, 2)}
        if m is None:
            continue
        p = pontos.setdefault(m.codigo, Ponto(m.uf, m.nome, m.lat, m.lon, 0.0))
        p.valor += r["indicador"]
        if res.metodo == "substituta" and res.cidade not in p.substitui:
            p.substitui.append(res.cidade)
    return list(pontos.values()), list(relatorio.values()), totais
