"""Temas (cores) e presets (opções)."""
import json
import re
from dataclasses import asdict

from .paths import RAIZ, ler_json, pasta_usuario
from .render import Opcoes


def _ler(*pastas) -> dict:
    saida = {}
    for pasta in pastas:
        for arquivo in sorted(pasta.glob("*.json")):
            d = ler_json(arquivo)
            if d is not None:
                saida[d.get("nome", arquivo.stem)] = d
    return saida


def temas() -> dict:
    """Cores ausentes em um tema são completadas com as do tema Amarelo Rebrand."""
    todos = _ler(RAIZ / "themes", pasta_usuario() / "temas")
    base = ler_json(RAIZ / "themes" / "1-amarelo.json")
    for tema in todos.values():
        for modo in ("claro", "escuro"):
            cores = tema.get(modo)
            tema[modo] = {**base[modo], **(cores if isinstance(cores, dict) else {})}
    return todos


def presets() -> dict:
    return _ler(RAIZ / "presets", pasta_usuario() / "presets")


def salvar_preset(nome: str, opcoes: Opcoes, tema: str, modo: str):
    arquivo = re.sub(r"[^\w -]", "", nome).strip() or "preset"
    destino = pasta_usuario() / "presets" / f"{arquivo}.json"
    destino.write_text(json.dumps({"nome": nome, "tema": tema, "modo": modo, "opcoes": asdict(opcoes)},
                                  ensure_ascii=False, indent=2), encoding="utf-8")
    return destino
