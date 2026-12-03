import base64
import csv
import io
import os
import sys
from dataclasses import asdict
from pathlib import Path

import streamlit as st

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from mapabr import config, data, servidor  # noqa: E402
from mapabr.match import ESTADOS  # noqa: E402
from mapabr.paths import pasta_usuario  # noqa: E402
from mapabr.pipeline import preparar  # noqa: E402
from mapabr.render import CANTOS, FORMATOS, Opcoes, renderizar, titulo_automatico_barras  # noqa: E402
from mapabr.scale import ESCALAS  # noqa: E402

REGIOES = {"Norte": "AC AM AP PA RO RR TO", "Nordeste": "AL BA CE MA PB PE PI RN SE",
           "Centro-Oeste": "DF GO MS MT", "Sudeste": "ES MG RJ SP", "Sul": "PR RS SC"}
IMAGENS = (".png", ".jpg", ".jpeg", ".webp", ".svg")
FONTES = (".ttf", ".otf", ".woff", ".woff2")

st.set_page_config(page_title="Mapas Brasil", layout="wide")
USUARIO = pasta_usuario()
LOGO_APP = "https://dash.bpone.group/images/brand/bp-one-color.svg"

st.logo(LOGO_APP, size="large")
# texto escuro nos botões amarelos, para manter o contraste
st.html("<style>[data-testid^='stBaseButton-primary'] *, [data-testid^='stBaseButton-primary']"
        "{color:#0e0f12 !important}</style>")


def arquivos(pasta, extensoes):
    return {p.name: p for p in sorted((USUARIO / pasta).iterdir()) if p.suffix.lower() in extensoes}


def enviar(rotulo, pasta, extensoes):
    novo = st.file_uploader(rotulo, type=[e[1:] for e in extensoes])
    if novo:
        (USUARIO / pasta / Path(novo.name).name).write_bytes(novo.getvalue())


@st.cache_data(show_spinner="Localizando cidades...")
def processar(linhas, indicador, apelidos, substituir):
    return preparar(linhas, indicador, apelidos, substituir)


if st.session_state.get("encerrar"):
    # Tela cheia: cobre os restos da página anterior e o aviso de conexão perdida do Streamlit.
    st.html("<style>[data-testid='stDialog']{display:none !important}</style>"
            "<div style='position:fixed;inset:0;z-index:2147483647;background:#0e0f12;color:#fff;"
            "display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px'>"
            "<div style='font-size:28px;font-weight:700;color:#ffbd00'>mapabr encerrado</div>"
            "<div>Pode fechar esta aba.</div>"
            "<div style='color:#a2a6b0'>Para abrir de novo, use o atalho Mapas Brasil.</div></div>")
    servidor.encerrar()
    st.stop()

with st.sidebar:
    with st.popover("⏻ Encerrar mapabr", width="stretch"):
        st.write(f"Servidor rodando em `http://localhost:{st.get_option('server.port')}` "
                 f"(processo {os.getpid()}).")
        st.caption("Encerrar desliga o programa neste computador. Presets salvos são mantidos.")
        st.button("Confirmar encerramento", type="primary",
                  on_click=lambda: st.session_state.update(encerrar=True))
    st.header("Dados")
    catalogo = data.catalogo()
    origem = st.radio("Origem", ["Catálogo", "Enviar arquivo"], horizontal=True)
    conteudo = None
    if origem == "Catálogo" and catalogo:
        grupo = st.selectbox("Grupo", sorted(catalogo))
        conjunto = st.selectbox("Conjunto", sorted(catalogo[grupo]),
                                format_func=lambda c: catalogo[grupo][c]["titulo"])
        versoes = catalogo[grupo][conjunto]["versoes"]
        conteudo = versoes[st.selectbox("Versão", list(versoes))].read_bytes()
    elif origem == "Enviar arquivo":
        avulso = st.file_uploader("Excel ou CSV com uf, cidade, nome_indicador e indicador",
                                  type=[e[1:] for e in data.EXTENSOES])
        conteudo = avulso.getvalue() if avulso else None

if conteudo is None:
    st.info("Escolha ou envie um arquivo Excel ou CSV para começar.")
    st.stop()
try:
    tabelas = {t.planilha: t for t in data.ler_tabelas(conteudo)}
except ValueError as erro:
    st.error(str(erro))
    st.stop()
with st.sidebar:
    planilha = next(iter(tabelas))
    if len(tabelas) > 1:
        planilha = st.selectbox("Planilha", list(tabelas))
    tabela = tabelas[planilha]
    onde = f"planilha '{planilha}', " if planilha else ""
    st.caption(f"Cabeçalho encontrado: {onde}linha {tabela.linha_cabecalho}.")
linhas, erros = tabela.linhas, tabela.erros
if not linhas:
    st.error("Não há linhas válidas abaixo do cabeçalho.")
    for erro in erros[:20]:
        st.warning(erro)
    st.stop()

with st.sidebar:
    indicador = st.selectbox("Indicador", list(dict.fromkeys(r["nome_indicador"] for r in linhas)))
    substituir = st.checkbox("Substituir cidades não encontradas", value=True,
                             help="Usa outra cidade da mesma UF, nunca a capital.")
    regioes = st.multiselect("Regiões (vazio = Brasil)", list(REGIOES), placeholder="Brasil inteiro")
    escolhidas = st.multiselect("UFs (vazio = todas)", list(ESTADOS), placeholder="Todas")

    st.header("Estilo")
    presets = config.presets()
    nome_preset = st.selectbox("Tipo de mapa / preset", list(presets))
    preset = presets[nome_preset]
    k = f"{nome_preset}:"  # trocar de preset recria os controles
    temas = config.temas()
    nomes = list(temas)
    tema = st.selectbox("Identidade", nomes, key=k + "tema",
                        index=nomes.index(preset["tema"]) if preset.get("tema") in nomes else 0)
    modo = st.radio("Modo", ["claro", "escuro"], index=int(preset.get("modo") == "escuro"),
                    horizontal=True, key=k + "modo")
    o = asdict(Opcoes.de_dict(preset.get("opcoes", {})))

    def escolha(rotulo, campo, opcoes, formato=str):
        o[campo] = st.selectbox(rotulo, list(opcoes), index=list(opcoes).index(o[campo]),
                                format_func=formato, key=k + campo)

    def marca(rotulo, campo):
        o[campo] = st.checkbox(rotulo, value=o[campo], key=k + campo)

    def faixa(rotulo, campo, minimo, maximo, passo):
        inicial = min(max(type(minimo)(o[campo]), minimo), maximo)
        o[campo] = st.slider(rotulo, minimo, maximo, inicial, passo, key=k + campo)

    def texto(rotulo, campo, mostrar, dica=None):
        """Caixa que liga o texto e, abaixo, o conteúdo."""
        marca(f"Mostrar {rotulo.lower()}", mostrar)
        o[campo] = st.text_input(rotulo, o[campo], key=k + campo, placeholder=dica,
                                 disabled=not o[mostrar], label_visibility="collapsed")

    escolha("Formato", "formato", FORMATOS)
    marca("Com fundo", "fundo")
    with st.expander("Bolhas", expanded=True):
        escolha("Escala", "escala", ESCALAS, ESCALAS.get)
        faixa("Multiplicador", "multiplicador", 0.2, 5.0, 0.1)
        faixa("Raio mínimo", "raio_min", 0.5, 20.0, 0.5)
        faixa("Raio máximo", "raio_max", 2.0, 60.0, 1.0)
        faixa("Opacidade", "opacidade", 0.1, 1.0, 0.05)
        faixa("Borda", "borda", 0.0, 4.0, 0.2)
        o["valor_minimo"] = st.number_input("Valor mínimo para aparecer",
                                            value=float(o["valor_minimo"]), key=k + "minimo")
    logo = fonte = None
    with st.expander("Logo"):
        marca("Mostrar logo", "logo")
        enviar("Adicionar imagem (fica só neste computador)", "logos", IMAGENS)
        logos = arquivos("logos", IMAGENS)
        if logos:
            logo = logos[st.selectbox("Imagem", list(logos))]
        elif o["logo"]:
            st.caption("Envie uma imagem para exibir o logo.")
        escolha("Canto", "logo_canto", CANTOS, CANTOS.get)
        faixa("Altura", "logo_altura", 30, 160, 5)
    with st.expander("Card"):
        marca("Mostrar card", "card")
        texto("Título", "titulo", "mostrar_titulo", "Título do card")
        texto("Subtítulo", "subtitulo", "mostrar_subtitulo", "Subtítulo do card")
        marca("Mostrar número", "mostrar_soma")
        escolha("Número do card", "card_valor", ["cidades", "soma"],
                {"cidades": "Quantidade de cidades", "soma": "Soma do indicador"}.get)
        texto("Legenda do número", "rotulo_soma", "mostrar_rotulo_soma", "Legenda do número")
    with st.expander("Gráfico por UF"):
        marca("Mostrar gráfico", "barras")
        escolha("Lado", "barras_lado", ["direita", "esquerda"])
        escolha("Medida", "barras_metrica", ["cidades", "soma"],
                {"cidades": "Quantidade de cidades", "soma": "Soma do indicador"}.get)
        texto("Título do gráfico", "titulo_barras", "mostrar_titulo_barras",
              titulo_automatico_barras(o["barras_metrica"]))
        marca("Mostrar siglas das UFs", "barras_siglas")
        marca("Rótulos de dados", "barras_rotulos")
    with st.expander("Fonte"):
        enviar("Adicionar fonte (fica só neste computador)", "fontes", FONTES)
        fontes = arquivos("fontes", FONTES)
        fonte = fontes.get(st.selectbox("Fonte", ["Padrão do sistema", *fontes]))

    opcoes = Opcoes.de_dict(o)
    with st.expander("Salvar preset"):
        novo_nome = st.text_input("Nome do preset")
        if st.button("Salvar") and novo_nome.strip():
            config.salvar_preset(novo_nome.strip(), opcoes, tema, modo)
            st.success("Preset salvo.")
    st.caption(f"Arquivos locais: {USUARIO}")

pontos, relatorio, totais = processar(linhas, indicador, data.apelidos(), substituir)
filtro = set(escolhidas) | {u for r in regioes for u in REGIOES[r].split()}
ufs = sorted(filtro or ESTADOS)
total = sum(v for u, v in totais.items() if not filtro or u in filtro)
atendidas = [p for p in pontos if p.uf in ufs and p.valor >= opcoes.valor_minimo]
svg = renderizar(atendidas, ufs, opcoes, temas[tema][modo], logo, fonte, total)
no_grafico = sum(p.valor for p in atendidas)

st.html(f'<img style="width:100%;max-height:85vh;object-fit:contain" '
        f'src="data:image/svg+xml;base64,{base64.b64encode(svg.encode()).decode()}">')
a, b, c = st.columns(3)
a.metric("Cidades no mapa", len(atendidas))
b.metric("UFs", len({p.uf for p in atendidas}))
c.download_button("Baixar SVG", svg, "mapa.svg", "image/svg+xml", type="primary")
if (opcoes.card and opcoes.barras and opcoes.mostrar_soma
        and opcoes.card_valor != opcoes.barras_metrica):
    st.info("O card e o gráfico estão com medidas diferentes (cidades e soma). "
            "Para os números baterem, escolha a mesma nos dois.")
elif opcoes.card and opcoes.mostrar_soma and opcoes.card_valor == "soma" and abs(total - no_grafico) > 1e-6:
    st.caption("A soma do card inclui todo o indicador; cidades fora do mapa ou abaixo do valor "
               "mínimo não entram no gráfico.")

if erros:
    with st.expander(f"{len(erros)} linha(s) ignorada(s) no arquivo", expanded=True):
        st.text("\n".join(erros[:200]))
if relatorio:
    trocadas = sum(r["situacao"] == "substituta" for r in relatorio)
    fora = sum(r["situacao"] == "sem_posicao" for r in relatorio)
    st.subheader("Conferência de cidades")
    st.write(f"{trocadas} substituída(s), {fora} fora do mapa, "
             f"{len(relatorio) - trocadas - fora} associada(s) por apelido ou proximidade.")
    st.dataframe(relatorio, hide_index=True)
    saida = io.StringIO()
    w = csv.DictWriter(saida, fieldnames=list(relatorio[0]), delimiter=";")
    w.writeheader()
    w.writerows(relatorio)
    st.download_button("Baixar conferência", saida.getvalue().encode("utf-8-sig"), "conferencia.csv")
