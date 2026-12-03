<a id="topo"></a>

<div align="center">

# 🗺️ mapabr

**Mapas do Brasil em SVG a partir de uma planilha, direto no navegador.**

Excel ou CSV na entrada · bolhas por cidade · temas claro e escuro · Windows e Mac

<img src="docs/img/completo.svg" alt="Mapa do Brasil em tema escuro com bolhas por cidade, card com total e gráfico de cidades por UF" width="100%">

<sub>Todas as imagens desta página usam dados fictícios.</sub>

</div>

---

## Índice

- [⚡ Início rápido](#-início-rápido)
- [💻 Uso local e responsabilidade](#-uso-local-e-responsabilidade)
- [📦 Instalação](#-instalação)
  - [Windows](#windows) · [Mac](#mac) · [Máquina limpa ou já com Python](#máquina-limpa-ou-já-com-python) · [Iniciar e encerrar](#iniciar-e-encerrar) · [No dia a dia](#no-dia-a-dia)
- [🚀 Como usar](#-como-usar)
- [📊 Preparar os dados](#-preparar-os-dados)
  - [Seus próprios catálogos](#seus-próprios-catálogos)
- [🎨 Tipos de mapa](#-tipos-de-mapa)
- [🧩 Logos, fontes, cores e presets](#-logos-fontes-cores-e-presets)
- [📍 Como as cidades são localizadas](#-como-as-cidades-são-localizadas)
- [🔧 Problemas comuns](#-problemas-comuns)
- [🧹 Desinstalar e liberar espaço](#-desinstalar-e-liberar-espaço)
  - [Windows](#desinstalar-no-windows) · [Mac](#desinstalar-no-mac) · [Remoção manual](#remoção-manual) · [E o Python?](#e-o-python)
- [🙏 Créditos](#-créditos)

## ⚡ Início rápido

**Uma linha, e o mapabr abre no navegador.** Não instale nada antes: nem Python, nem pip, nem Git,
nem `uv`.

| Sistema | Abra | Cole e aperte Enter |
|---|---|---|
| Windows | PowerShell | `irm https://github.com/bpo-andre/mapabr/releases/latest/download/install.ps1 \| iex` |
| Mac | Terminal | `curl -LsSf https://github.com/bpo-andre/mapabr/releases/latest/download/install.sh \| bash` |

O instalador faz o resto: baixa o pacote oficial do `uv` (um programa único, que não depende de
Python), confere se está íntegro, o `uv` baixa
o Python, monta o ambiente virtual, verifica e abre a ferramenta.

É preciso apenas internet, com acesso a `github.com`, `astral.sh` e `pypi.org` (e aos servidores de
download deles).

> [!WARNING]
> **Antivírus.** Alguns antivírus podem bloquear a instalação ou acusar ameaça. Isso acontece porque a
> linha de instalação **baixa um script da internet e o executa**, técnica também usada em golpes, e o
> mapabr não tem assinatura digital. Antes de instalar, você pode ler o script
> ([Windows](install.ps1) · [Mac](install.sh)). Copie a linha somente desta página. **Se houver alerta,
> não desative o antivírus:** pare e fale com a equipe de TI, informando a mensagem exibida.

A linha instala a **última versão publicada**. Para escolher outra, veja [Versões](#versões).

> [!NOTE]
> **Mac:** o mapabr ainda não foi testado em um Mac real. Quem instalar no Mac fará o primeiro teste.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 💻 Uso local e responsabilidade

O mapabr é uma ferramenta de **uso local**: roda no seu computador e é distribuído como está. Este
projeto não aceita contribuições nem alterações de usuários.

- **Seus arquivos ficam com você.** Planilhas, logos, fontes, cores, apelidos e presets que você criar
  não são enviados a lugar nenhum pelo mapabr.
- **O cuidado é seu:** guarde cópias de segurança, controle quem tem acesso e confira os mapas antes de
  usá-los.
- **Use a [pasta local](#-logos-fontes-cores-e-presets) para tudo o que for seu.** Não crie nem edite
  arquivos na pasta do programa: as atualizações a substituem.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 📦 Instalação

Você **não precisa** ter Python, Git ou qualquer outra ferramenta. Precisa de internet na primeira
vez.

### Windows

1. Abra o menu **Iniciar**, digite `PowerShell` e abra o **Windows PowerShell**.
2. Copie a linha abaixo, cole na janela (botão direito do mouse) e aperte **Enter**:

   ```powershell
   irm https://github.com/bpo-andre/mapabr/releases/latest/download/install.ps1 | iex
   ```

3. Aguarde as 4 etapas. A terceira pode demorar alguns minutos.
4. O mapabr abre no navegador, e o atalho **Mapas Brasil** fica na área de trabalho.

### Mac

1. Aperte **Cmd + Espaço**, digite `Terminal` e aperte **Enter**.
2. Copie a linha abaixo, cole (**Cmd + V**) e aperte **Enter**:

   ```bash
   curl -LsSf https://github.com/bpo-andre/mapabr/releases/latest/download/install.sh | bash
   ```

3. Aguarde as 4 etapas. A terceira pode demorar alguns minutos.
4. O mapabr abre no navegador, e o atalho **Mapas Brasil** fica na área de trabalho.

### Versões

- **Qual estou usando?** O número aparece no alto da barra lateral, como *mapabr versão 1.0.0*.
- **Quais existem?** Veja a [lista de versões](https://github.com/bpo-andre/mapabr/releases), com as
  mudanças de cada uma.
- **Última versão:** é o que a linha de instalação normal instala, e o programa a acompanha sozinho.
- **Uma versão específica:** na lista de versões, cada uma traz a própria linha. O formato é este,
  trocando o número (vale da 1.0.1 em diante):

  ```powershell
  # Windows (PowerShell)
  irm https://github.com/bpo-andre/mapabr/releases/download/v1.0.1/install-fixo.ps1 | iex
  ```

  ```bash
  # Mac (Terminal)
  curl -LsSf https://github.com/bpo-andre/mapabr/releases/download/v1.0.1/install-fixo.sh | bash
  ```

Uma versão instalada assim fica **fixada**: o programa não a troca sozinho, e a barra lateral avisa.
Para voltar a acompanhar a última, rode a linha de instalação normal.

### Máquina limpa ou já com Python

A instalação é a mesma nos dois casos e **não usa nem altera** o Python, o `uv` ou os pacotes que já
existam no computador. Tudo fica na pasta do mapabr:

| Item | Onde fica |
|---|---|
| `uv` próprio, em versão fixa | `uv/` |
| Python próprio | `python/` |
| Ambiente virtual, só com as dependências do programa | `app/.venv/` |
| Cache de downloads | `cache/` |
| Registro do que a máquina já tinha | `instalacao.txt` |

- As versões das dependências são as travadas no `uv.lock`.
- Arquivos temporários são apagados ao fim, com sucesso ou erro. Se a **primeira** instalação
  falhar, o que ela baixou também é removido, e fica só o registro do erro.
- Depois de instalar ou atualizar, sobras de versões anteriores são removidas do cache. Se a janela
  for fechada no meio, os temporários são apagados numa próxima execução (no Mac, pelo sistema).
- Ao fim de cada instalação ou atualização, o ambiente é verificado. Se falhar em uma atualização, a
  versão anterior é restaurada.
- Variáveis como `PYTHONPATH` e `VIRTUAL_ENV` são ignoradas pelo mapabr, sem alterar sua configuração.
- O `instalacao.txt` é gravado na primeira instalação e mostrado pelo desinstalador.

### Iniciar e encerrar

O mapabr tem duas partes: a **janela do terminal**, que é o programa rodando, e a **aba do
navegador**, que é só a tela.

**Para iniciar**

1. Dê dois cliques no atalho **Mapas Brasil** na área de trabalho. Logo após instalar, ele já abre
   sozinho.
2. Aguarde o navegador abrir. O endereço costuma ser `http://localhost:8501`; o terminal mostra o
   endereço correto.

Sem o atalho, use o terminal:

```powershell
# Windows (PowerShell)
powershell -ExecutionPolicy RemoteSigned -File "$env:LOCALAPPDATA\mapabr\app\run.ps1"
```

```bash
# Mac (Terminal)
bash ~/mapabr-app/app/run.sh
```

**Para encerrar**

1. Na barra lateral, clique em **⏻ Encerrar mapabr**. Ali aparecem o endereço e o processo do
   servidor em uso.
2. Clique em **Confirmar encerramento**.
3. Quando aparecer o aviso, feche a aba. No Windows, a janela do terminal aberta pelo atalho se
   fecha sozinha; no Mac, ela pode continuar aberta, já sem o programa rodando.

Se a tela não responder, feche a janela do terminal ou aperte **Ctrl + C** nela (**Control + C** no
Mac).

**Atenção**

- Fechar só a aba do navegador **não encerra** o programa. Para voltar à tela, abra o endereço
  mostrado no terminal.
- Abrir o atalho de novo sem encerrar cria uma segunda cópia, em outro endereço. O botão encerra
  apenas a cópia mostrada naquela aba.

### No dia a dia

| Quero... | Faça |
|---|---|
| Abrir ou fechar | veja [Iniciar e encerrar](#iniciar-e-encerrar) |
| Atualizar | nada: ao abrir, ele procura a última [versão](#versões) publicada. Para fazer na hora, veja [Atualizar agora](#atualizar-agora) |
| Reparar | rode a linha de instalação de novo |
| Desinstalar | veja [Desinstalar e liberar espaço](#-desinstalar-e-liberar-espaço) |

### Atualizar agora

Não é preciso desinstalar. Encerre o mapabr e rode a linha de instalação outra vez: ela troca os
arquivos do programa pela última versão publicada, reaproveita o Python e as dependências já baixados
(só busca o que mudou nelas) e mantém seus logos, fontes, dados, presets e temas. Se algo falhar, a
versão anterior é restaurada. Ao terminar, o programa abre sozinho.

```powershell
# Windows (PowerShell)
irm https://github.com/bpo-andre/mapabr/releases/latest/download/install.ps1 | iex
```

```bash
# Mac (Terminal)
curl -fsSL https://github.com/bpo-andre/mapabr/releases/latest/download/install.sh | bash
```

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🚀 Como usar

<img src="docs/img/interface.png" alt="Tela do mapabr com os controles à esquerda e o mapa à direita" width="100%">

Os controles ficam na barra lateral, de cima para baixo:

1. **Escolha os dados.** Em *Catálogo*, selecione **Grupo → Conjunto → Versão** (a mais recente vem
   primeiro). Em *Enviar arquivo*, arraste um Excel ou CSV; ele não é gravado no projeto.
2. **Escolha o indicador** que define o tamanho das bolhas.
3. **Filtre**, se quiser, por regiões ou UFs. O mapa se ajusta à área escolhida.
4. **Escolha o tipo de mapa**, a identidade e o modo claro ou escuro. Identidades incluídas:
   Amarelo, Laranja, Verde, Azul e Gradiente Roxo/Vermelho Rebrand.
5. **Ajuste o visual:**

   | Bloco | Controles |
   |---|---|
   | Geral | formato (16:9, 1:1 ou 4:5), com ou sem fundo |
   | Bolhas | escala, multiplicador, raio mínimo e máximo, opacidade, borda, valor mínimo |
   | Logo | imagem, canto e altura |
   | Card | título, subtítulo, número (quantidade de cidades ou soma do indicador) e legenda |
   | Gráfico por UF | lado, quantidade de cidades ou soma, título, siglas das UFs, rótulos de dados |
   | Fonte | fonte do sistema ou uma enviada por você |

   Cada texto tem sua caixa **Mostrar…**: desmarque para ocultar, sem precisar apagar o que escreveu.
   Com o título do gráfico em branco, ele usa o automático (*Cidades por UF* ou *Total por UF*).

6. Clique em **Baixar SVG**, no alto da barra lateral. A área principal mostra somente o mapa.
7. Para desligar o programa, use **⏻ Encerrar mapabr**, no alto da barra lateral.

> 💡 Para um mapa só de **cidades atendidas**, use a escala **Tamanho fixo** com valor mínimo **1**.
> Nessa escala, o tamanho é o raio mínimo vezes o multiplicador.

| Escala | Quando usar |
|---|---|
| Área proporcional | padrão; comparação visual mais fiel |
| Raio linear | para acentuar as diferenças |
| Logarítmica | quando poucas cidades concentram quase tudo |
| Tamanho fixo | só presença ou ausência |

Quando todos os valores são iguais, as bolhas usam automaticamente o raio mínimo.

**Para o card e o gráfico baterem**, use a mesma medida nos dois. Em **Quantidade de cidades**, o
número do card é o total das barras: as cidades desenhadas no mapa, respeitando os filtros e o valor
mínimo. Linhas que caem no mesmo município contam uma vez, e cidades fora do mapa não contam. Em
**Soma do indicador**, o card soma o indicador inteiro, inclusive o de cidades fora do mapa.

O SVG abre no navegador, no Figma, no Illustrator e no Inkscape, com camadas nomeadas (`fundo`,
`logo`, `card`, `grafico`, `estados`, `bolhas`). Para deixá-lo transparente, desmarque
**Com fundo**.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 📊 Preparar os dados

Uma linha por cidade e indicador:

| uf | cidade | nome_indicador | indicador |
|----|--------|----------------|-----------|
| SP | Campinas | Serviços prestados | 142 |
| SP | Campinas | Clientes atendidos | 37 |
| MG | Uberlândia | Serviços prestados | 58 |

- **Formatos:** `.xlsx`, `.xlsm` e `.csv`. Não aceita `.xls` antigo nem arquivo com senha.
- **Cabeçalho:** pode estar em qualquer planilha, nas 100 primeiras linhas, com as colunas em
  qualquer ordem. Havendo mais de uma planilha válida, a tela deixa escolher.
- **Números:** formato brasileiro (`1.234,5`) ou número nativo do Excel.
- **UF:** sigla ou nome do estado.
- **Coluna opcional:** `codigo_ibge`, a forma mais segura de identificar a cidade.
- **Linhas incompletas** (como totais) são ignoradas.
- **Cidade não informada:** linhas com textos como `CIDADE NAO INFORMADA NA IMPORTACAO` são
  removidas automaticamente e não entram no mapa nem na soma.
- **Cidades repetidas** têm os valores somados.
- **Fórmulas:** vale o último resultado salvo pelo Excel.

### Seus próprios catálogos

O programa vem com o catálogo **atendimento → Cidades atendidas** (presença por cidade, sem
volumes) e um de exemplo, com dados fictícios. Para ter os seus conjuntos e versões no seletor, crie esta
estrutura dentro de `dados/`, na [pasta local](#-logos-fontes-cores-e-presets):

```
dados/
└─ <grupo>/
   └─ <conjunto>/
      ├─ info.json          {"titulo": "Nome que aparece na tela"}   (opcional)
      ├─ 2026-11-01.xlsx
      └─ 2026-12-03.xlsx    cada arquivo é uma versão
```

Para um mapa avulso, basta usar **Enviar arquivo** na tela.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🎨 Tipos de mapa

<table>
<tr>
<td width="50%" align="center"><img src="docs/img/mapa.svg" alt="Apenas o mapa" width="100%"><br><b>Apenas mapa</b></td>
<td width="50%" align="center"><img src="docs/img/card.svg" alt="Mapa com card" width="100%"><br><b>Mapa com card</b></td>
</tr>
<tr>
<td colspan="2" align="center"><img src="docs/img/grafico.svg" alt="Mapa com gráfico por UF" width="100%"><br><b>Mapa com gráfico por UF</b></td>
</tr>
</table>

Há também **Mapa com logo** e **Infográfico completo**. Logo, card e gráfico podem ser combinados
livremente, e cada peça reserva seu próprio espaço sem cobrir o mapa.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🧩 Logos, fontes, cores e presets

Seus arquivos ficam em uma pasta local, separada do programa, que não é apagada nas atualizações. O caminho aparece no fim da barra lateral.

| Sistema | Pasta local |
|---|---|
| Windows | `%APPDATA%\mapabr` |
| Mac | `~/Library/Application Support/mapabr` |

| Subpasta | Conteúdo |
|---|---|
| `logos/` | imagens PNG, JPG, WEBP ou SVG (também dá para enviar pela tela) |
| `fontes/` | fontes TTF, OTF ou WOFF, embutidas no SVG (confira se a licença permite o uso) |
| `dados/` | seus catálogos e um `aliases.csv` opcional |
| `presets/` | presets salvos pela tela |
| `temas/` | suas identidades visuais |

**Presets** guardam estilo, textos, identidade e modo. A imagem do logo e a fonte são escolhidas à
parte. Um preset recém-salvo aparece na lista na próxima interação.

**Identidade visual** é um arquivo JSON com as cores. Salve o seu em `temas/`:

```json
{
  "nome": "Minha marca",
  "claro":  {"fundo": "#ffffff", "mapa": "#eeeeee", "bolha": "#e11d48", "destaque": "#e11d48"},
  "escuro": {"fundo": "#111111", "mapa": "#222222", "bolha": "#fb7185", "destaque": "#fb7185"}
}
```

Cores disponíveis: `fundo`, `mapa`, `divisa`, `bolha`, `borda_bolha`, `barra`, `card`, `texto`,
`texto_suave` e `destaque`. As que faltarem vêm do tema Amarelo Rebrand. A chave opcional `gradiente`, com duas ou mais
cores, pinta bolhas e barras em degradê.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 📍 Como as cidades são localizadas

Sem inteligência artificial, sempre dentro da UF informada, nesta ordem:

1. código IBGE;
2. nome sem acentos, maiúsculas, espaços e pontuação;
3. apelido cadastrado em `dados/aliases.csv`, na pasta local (colunas `uf;nome;nome_oficial`);
4. proximidade de texto, apenas quando há um resultado claramente melhor.

> [!IMPORTANT]
> Sem correspondência segura, o ponto vai para **outro município da mesma UF**, que não seja a
> capital nem esteja em uso. A escolha é determinística: o mesmo arquivo gera o mesmo mapa.
> **Esse ponto não indica atendimento naquele local.** O mapa é aproximado. O SVG marca cada troca
> no atributo `data-substitui`, e a opção **Substituir cidades não encontradas** pode ser desligada.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🔧 Problemas comuns

| Sintoma | O que fazer |
|---|---|
| A instalação falhou no Windows | confira a internet e rode a linha de novo; os detalhes ficam em `%LOCALAPPDATA%\mapabr\install.log` |
| A instalação falhou no Mac | confira a internet e rode a linha de novo; os detalhes aparecem no Terminal |
| Quero desligar o programa | use **⏻ Encerrar mapabr** ([detalhes](#iniciar-e-encerrar)) |
| O navegador não abriu | copie para o navegador o endereço `http://localhost:...` mostrado no terminal |
| "Cabeçalho não encontrado" | confira se `uf`, `cidade`, `nome_indicador` e `indicador` estão na mesma linha |
| Uma cidade caiu no lugar errado | use a coluna `codigo_ibge` ou cadastre um apelido |
| O logo não aparece | marque **Mostrar logo** e escolha a imagem |
| A fonte mudou em outro computador | envie a fonte em **Fonte**, para embuti-la no SVG |

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🧹 Desinstalar e liberar espaço

O Python, as bibliotecas e o cache usados pelo mapabr ficam **dentro da pasta dele**. Desinstalar
libera esse espaço (centenas de MB) sem mexer em outro Python que exista no computador.

**Antes de começar, feche o mapabr** (a janela do terminal).

O desinstalador mostra o tamanho ocupado e pergunta o que fazer:

| Opção | Remove | Mantém |
|---|---|---|
| **1** | programa, Python do mapabr, bibliotecas, cache e atalho | seus logos, fontes, dados e presets |
| **2** | tudo acima **e** seus arquivos pessoais (pede para digitar `APAGAR`) | nada do mapabr |
| **0** | nada (cancela) | tudo |

### Desinstalar no Windows

Abra o **Windows PowerShell**, cole a linha e aperte **Enter**:

```powershell
powershell -ExecutionPolicy RemoteSigned -File "$env:LOCALAPPDATA\mapabr\app\uninstall.ps1"
```

Se o arquivo não existir mais (instalação incompleta), rode a [linha de instalação](#-instalação)
de novo para reparar e depois desinstale. Ou use a [remoção manual](#remoção-manual).

### Desinstalar no Mac

Abra o **Terminal**, cole a linha e aperte **Enter**:

```bash
bash ~/mapabr-app/app/uninstall.sh
```

Se o arquivo não existir mais (instalação incompleta), rode a [linha de instalação](#-instalação)
de novo para reparar e depois desinstale. Ou use a [remoção manual](#remoção-manual).

### Remoção manual

Se preferir apagar pelo explorador de arquivos:

| O que | Windows | Mac |
|---|---|---|
| Programa, Python e cache | pasta `%LOCALAPPDATA%\mapabr` | pasta `~/mapabr-app` |
| Atalho | `Mapas Brasil` na área de trabalho | `Mapas Brasil.command` na área de trabalho |
| Seus arquivos (opcional) | pasta `%APPDATA%\mapabr` | pasta `~/Library/Application Support/mapabr` |

No Windows, cole o caminho na barra de endereço do Explorador de Arquivos. No Mac, no Finder, use
**Ir → Ir para a Pasta** (Cmd + Shift + G). Depois, esvazie a Lixeira para liberar o espaço.

### E o Python?

- **Instalado pelo mapabr:** já sai junto com a pasta do programa. Não há mais nada a fazer.
- **`uv` do mapabr:** também fica na pasta do programa e sai junto.
- **Na dúvida sobre o que já existia:** o desinstalador mostra o registro `instalacao.txt`. Ele lista o
  que foi encontrado na primeira instalação, e pode não detectar um Python fora do caminho do sistema.
- **Python ou `uv` que já existiam, ou instalados por você:** o desinstalador **não toca neles**,
  porque outros programas podem depender deles. Se tiver certeza de que não são usados:
  - Python instalado pelo instalador oficial: no Windows, **Configurações → Aplicativos →
    Aplicativos instalados → Python → Desinstalar**; no Mac, apague a pasta `Python 3.x` em
    **Aplicativos**.
  - `uv` e o que ele baixou: siga o
    [guia oficial de desinstalação](https://docs.astral.sh/uv/getting-started/installation/#uninstallation).

> [!CAUTION]
> No Mac, não apague o Python que vem com o sistema ou com as ferramentas da Apple.

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>

## 🙏 Créditos

- Contornos das UFs e lista de municípios: [IBGE](https://servicodados.ibge.gov.br/api/docs).
- Coordenadas: [kelvins/municipios-brasileiros](https://github.com/kelvins/municipios-brasileiros),
  licença MIT ([cópia](assets/geo/LICENSE-municipios-brasileiros)).
- Boa Esperança do Norte (MT):
  [Wikipédia](https://pt.wikipedia.org/wiki/Boa_Esperan%C3%A7a_do_Norte).

<p align="right"><a href="#topo">⬆️ Voltar ao topo</a></p>
