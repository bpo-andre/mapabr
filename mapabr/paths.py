"""Pastas do projeto e do usuário."""
import json
import os
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent


def pasta_usuario() -> Path:
    """Arquivos locais (logos, fontes, dados, presets). Nunca vão para o repositório."""
    if os.environ.get("MAPABR_HOME"):
        base = Path(os.environ["MAPABR_HOME"])
    elif sys.platform == "win32":
        base = Path(os.environ.get("APPDATA", Path.home())) / "mapabr"
    elif sys.platform == "darwin":
        base = Path.home() / "Library" / "Application Support" / "mapabr"
    else:
        base = Path.home() / ".config" / "mapabr"
    for sub in ("logos", "fontes", "dados", "presets", "temas"):
        (base / sub).mkdir(parents=True, exist_ok=True)
    return base


def ler_json(arquivo: Path) -> dict | None:
    """Objeto JSON do arquivo, ou None se estiver ausente ou inválido."""
    try:
        d = json.loads(arquivo.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return None
    return d if isinstance(d, dict) else None
