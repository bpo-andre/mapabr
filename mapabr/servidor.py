"""Encerramento do servidor local a partir da interface."""
import os
import threading


def encerrar(atraso: float = 1.5, sair=os._exit) -> threading.Timer:
    """Finaliza este processo depois de `atraso` segundos, tempo para a tela mostrar o aviso.

    A saída com código 0 faz o script de inicialização terminar sem acusar erro. Não há o que
    salvar na saída: presets e arquivos enviados são gravados no momento da ação.
    """
    relogio = threading.Timer(atraso, sair, args=(0,))
    relogio.start()
    return relogio
