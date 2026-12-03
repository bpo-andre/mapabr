"""Composição do SVG. Cada peça reserva sua área, então nada cobre o mapa."""
import base64
from dataclasses import dataclass, field, fields
from pathlib import Path
from xml.sax.saxutils import escape, quoteattr

from .geo import contornos, enquadrar
from .scale import ESCALAS, formatar, raio

FORMATOS = {"16:9": (1600, 900), "1:1": (1200, 1200), "4:5": (1080, 1350)}
CANTOS = {"superior_esquerdo": "Superior esquerdo", "superior_direito": "Superior direito",
          "inferior_esquerdo": "Inferior esquerdo", "inferior_direito": "Inferior direito"}
FONTE_PADRAO = "Segoe UI, Helvetica Neue, Arial, sans-serif"
_MIME = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".webp": "image/webp",
         ".svg": "image/svg+xml", ".ttf": "font/ttf", ".otf": "font/otf", ".woff": "font/woff",
         ".woff2": "font/woff2"}


@dataclass
class Opcoes:
    formato: str = "16:9"
    fundo: bool = True
    escala: str = "area"
    multiplicador: float = 1.0
    raio_min: float = 3.0
    raio_max: float = 16.0
    opacidade: float = 0.75
    borda: float = 0.8
    valor_minimo: float = 1.0
    logo: bool = False
    logo_canto: str = "superior_direito"
    logo_altura: int = 70
    card: bool = False
    mostrar_titulo: bool = True
    titulo: str = "Cidades atendidas"
    mostrar_subtitulo: bool = True
    subtitulo: str = ""
    mostrar_soma: bool = True  # o número do card
    card_valor: str = "cidades"  # cidades | soma
    mostrar_rotulo_soma: bool = True
    rotulo_soma: str = "Total"
    barras: bool = False
    mostrar_titulo_barras: bool = True
    titulo_barras: str = ""  # vazio: título automático conforme a medida
    barras_siglas: bool = True
    barras_lado: str = "direita"
    barras_metrica: str = "cidades"  # cidades | soma
    barras_rotulos: bool = True

    @classmethod
    def de_dict(cls, d: dict) -> "Opcoes":
        """Ignora chaves desconhecidas e valores de tipo ou opção inválidos."""
        padrao, validos = cls(), {}
        escolhas = {"formato": FORMATOS, "escala": ESCALAS, "logo_canto": CANTOS,
                    "barras_lado": ("direita", "esquerda"), "barras_metrica": ("cidades", "soma"),
                    "card_valor": ("cidades", "soma")}
        for f in fields(cls):
            if f.name not in d:
                continue
            valor, atual = d[f.name], getattr(padrao, f.name)
            if isinstance(atual, bool) or isinstance(atual, str):
                ok = type(valor) is type(atual) and (f.name not in escolhas or valor in escolhas[f.name])
            else:
                ok = type(valor) in (int, float)
            if ok:
                validos[f.name] = valor
        return cls(**validos)


@dataclass
class Ponto:
    uf: str
    cidade: str
    lat: float
    lon: float
    valor: float
    substitui: list = field(default_factory=list)


def data_uri(arquivo: Path) -> str:
    tipo = _MIME[arquivo.suffix.lower()]
    return f"data:{tipo};base64,{base64.b64encode(arquivo.read_bytes()).decode()}"


def _paradas(cores) -> list:
    g = cores.get("gradiente")
    return g if isinstance(g, list) and len(g) > 1 and all(isinstance(c, str) for c in g) else []


def _texto(x, y, conteudo, tamanho, cor, largura=None, peso=400, ancora="start"):
    if largura:  # encolhe o texto para caber na largura estimada
        tamanho = min(tamanho, largura / max(len(conteudo) * 0.58, 1))
    return (f'<text x="{x:.1f}" y="{y:.1f}" font-size="{tamanho:.1f}" font-weight="{peso}" '
            f'fill={quoteattr(cor)} text-anchor="{ancora}">{escape(conteudo)}</text>')


def _gradiente(identificador, paradas, x1, x2):
    """Gradiente horizontal em coordenadas do desenho: a cor varia com a posição."""
    stops = "".join(f'<stop offset="{i / (len(paradas) - 1):.3f}" stop-color={quoteattr(c)}/>'
                    for i, c in enumerate(paradas))
    return (f'<linearGradient id="{identificador}" gradientUnits="userSpaceOnUse" '
            f'x1="{x1:.1f}" y1="0" x2="{x2:.1f}" y2="0">{stops}</linearGradient>')


def titulo_automatico_barras(metrica: str) -> str:
    return "Cidades por UF" if metrica == "cidades" else "Total por UF"


def _barras(pontos, op, cores, x, y, w, h):
    totais = {}
    for p in pontos:
        totais[p.uf] = totais.get(p.uf, 0) + (1 if op.barras_metrica == "cidades" else p.valor)
    ordem = sorted(((v, u) for u, v in totais.items()), key=lambda t: (-t[0], t[1]))
    saida, cabecalho = [], 0
    if op.mostrar_titulo_barras:
        titulo = op.titulo_barras.strip() or titulo_automatico_barras(op.barras_metrica)
        saida.append(_texto(x, y + 18, titulo, 18, cores["texto"], w, 600))
        cabecalho = 34
    if not ordem:
        return saida
    passo = min((h - cabecalho) / len(ordem), 34)
    corpo = min(passo * 0.7, 15)
    rotulo = max(len(formatar(v)) for v, _ in ordem) * corpo * 0.62 + 6 if op.barras_rotulos else 0
    margem = 34 if op.barras_siglas else 0
    inicio, maximo = x + margem, max(max(v for v, _ in ordem), 1e-9)
    preenchimento = quoteattr(cores["barra"])
    if _paradas(cores):
        saida.append(f'<defs>{_gradiente("grad-barras", _paradas(cores), inicio, x + w)}</defs>')
        preenchimento = '"url(#grad-barras)"'
    for i, (valor, uf) in enumerate(ordem):
        topo = y + cabecalho + i * passo
        comprimento = max(valor, 0) / maximo * (w - margem - rotulo)
        base = topo + passo * 0.36 + corpo * 0.35
        if op.barras_siglas:
            saida.append(_texto(x, base, uf, corpo, cores["texto_suave"]))
        saida.append(f'<rect x="{inicio:.1f}" y="{topo:.1f}" width="{comprimento:.1f}" '
                     f'height="{passo * 0.72:.1f}" rx="2" fill={preenchimento}/>')
        if op.barras_rotulos:
            saida.append(_texto(inicio + comprimento + 6, base, formatar(valor), corpo, cores["texto"]))
    return saida


def _card(op, cores, x, y, w, numero):
    h = 112
    largura_numero = min(w * 0.34, 240) if op.mostrar_soma else 0
    largura_texto = w - 48 - largura_numero
    titulo = op.titulo if op.mostrar_titulo else ""
    subtitulo = op.subtitulo if op.mostrar_subtitulo else ""
    legenda = op.rotulo_soma if op.mostrar_rotulo_soma else ""
    itens = [f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill={quoteattr(cores["card"])}/>']
    if titulo:
        itens.append(_texto(x + 24, y + (50 if subtitulo else 68), titulo, 34,
                            cores["texto"], largura_texto, 700))
    if subtitulo:
        itens.append(_texto(x + 24, y + (84 if titulo else 63), subtitulo, 19,
                            cores["texto_suave"], largura_texto))
    if op.mostrar_soma:
        fim = x + w - 24
        itens.append(_texto(fim, y + (62 if legenda else 70), formatar(numero), 40, cores["destaque"],
                            largura_numero - 16, 700, "end"))
        if legenda:
            itens.append(_texto(fim, y + 88, legenda, 16, cores["texto_suave"],
                                largura_numero - 16, 400, "end"))
    return f'<g id="card">{"".join(itens)}</g>', h


def renderizar(pontos, ufs, op: Opcoes, cores: dict, logo: Path | None = None,
               fonte: Path | None = None, total: float | None = None) -> str:
    W, H = FORMATOS[op.formato]
    m = 40
    topo, base = m, H - m
    camadas = []
    familia, estilo = FONTE_PADRAO, ""
    if fonte:
        familia = f"mapabr-local, {FONTE_PADRAO}"
        estilo = f'<style>@font-face{{font-family:mapabr-local;src:url({data_uri(fonte)})}}</style>'
    if op.fundo:
        camadas.append(f'<g id="fundo"><rect width="{W}" height="{H}" fill={quoteattr(cores["fundo"])}/></g>')

    # Logo: faixa própria no topo ou na base, no canto escolhido.
    # o card e o gráfico contam exatamente as mesmas cidades desenhadas
    visiveis = [p for p in pontos if p.uf in ufs and p.valor >= op.valor_minimo]
    com_logo = op.logo and logo is not None
    em_cima = op.logo_canto.startswith("superior")
    a_esquerda = op.logo_canto.endswith("esquerdo")
    logo_w = op.logo_altura * 3
    if com_logo:
        lx = m if a_esquerda else W - m - logo_w
        ly = m if em_cima else H - m - op.logo_altura
        alinhar = "xMinYMid" if a_esquerda else "xMaxYMid"
        camadas.append(f'<g id="logo"><image x="{lx}" y="{ly}" width="{logo_w}" height="{op.logo_altura}" '
                       f'preserveAspectRatio="{alinhar} meet" href="{data_uri(logo)}"/></g>')

    # Card: faixa superior, desviando do logo quando os dois estão em cima.
    if op.card:
        cx, cw = m, W - 2 * m
        if com_logo and em_cima:
            cw -= logo_w + 24
            if a_esquerda:
                cx += logo_w + 24
        if W > H:
            cw = min(cw, 760)
        soma = total if total is not None else sum(p.valor for p in pontos)
        numero = len(visiveis) if op.card_valor == "cidades" else soma
        card, altura = _card(op, cores, cx, m, cw, numero)
        camadas.append(card)
        topo = m + altura + 24
    if com_logo and em_cima:
        topo = max(topo, m + op.logo_altura + 24)
    if com_logo and not em_cima:
        base = H - m - op.logo_altura - 24

    # Gráfico: coluna lateral própria.
    esquerda, direita = m, W - m
    if op.barras:
        bw = round(W * (0.24 if W > H else 0.28))
        bx = esquerda if op.barras_lado == "esquerda" else direita - bw
        camadas.append(f'<g id="grafico">{"".join(_barras(visiveis, op, cores, bx, topo, bw, base - topo))}</g>')
        if op.barras_lado == "esquerda":
            esquerda += bw + 32
        else:
            direita -= bw + 32

    maximo = max((p.valor for p in visiveis), default=0)
    # Com todos os valores iguais o tamanho não informa nada: usa o raio mínimo para não cobrir o mapa.
    escala = "fixo" if len(visiveis) > 1 and len({p.valor for p in visiveis}) == 1 else op.escala
    raios = [raio(p.valor, maximo, escala, op.raio_min, op.raio_max, op.multiplicador) for p in visiveis]
    folga = max(raios, default=0)
    converter = enquadrar(ufs, esquerda + folga, topo + folga,
                          max(direita - esquerda - 2 * folga, 50), max(base - topo - 2 * folga, 50))

    estados = []
    for uf in ufs:
        caminho = "".join(
            "M" + "L".join("{:.1f} {:.1f}".format(*converter(*p)) for p in anel) + "Z"
            for anel in contornos()[uf])
        estados.append(f'<path id="uf-{uf}" d="{caminho}"/>')
    camadas.append(f'<g id="estados" fill={quoteattr(cores["mapa"])} stroke={quoteattr(cores["divisa"])} '
                   f'stroke-width="1" stroke-linejoin="round" fill-rule="evenodd">{"".join(estados)}</g>')

    bolhas = []
    for p, r in sorted(zip(visiveis, raios), key=lambda t: (-t[1], t[0].uf, t[0].cidade)):
        x, y = converter(p.lon, p.lat)
        marca = f' data-substitui={quoteattr("; ".join(p.substitui))}' if p.substitui else ""
        bolhas.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r:.2f}"{marca}>'
                      f'<title>{escape(f"{p.cidade}/{p.uf}: {formatar(p.valor)}")}</title></circle>')
    preenchimento = quoteattr(cores["bolha"])
    if _paradas(cores) and visiveis:
        xs = [converter(p.lon, p.lat)[0] for p in visiveis]
        camadas.append(f'<defs>{_gradiente("grad-bolhas", _paradas(cores), min(xs), max(max(xs), min(xs) + 1))}</defs>')
        preenchimento = '"url(#grad-bolhas)"'
    camadas.append(f'<g id="bolhas" fill={preenchimento} fill-opacity="{op.opacidade}" '
                   f'stroke={quoteattr(cores["borda_bolha"])} stroke-width="{op.borda}">{"".join(bolhas)}</g>')

    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
            f'font-family={quoteattr(familia)}>{estilo}{"".join(camadas)}</svg>')
