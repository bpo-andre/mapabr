"""Confere se o ambiente instalado é isolado e funciona. Sem acentos nas mensagens (console)."""
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent


def main() -> None:
    if Path(sys.prefix).resolve() != (RAIZ / ".venv").resolve():
        raise SystemExit(f"Ambiente errado: {sys.prefix}")
    import openpyxl
    import streamlit

    for modulo in (openpyxl, streamlit):
        if not Path(modulo.__file__).resolve().is_relative_to(Path(sys.prefix).resolve()):
            raise SystemExit(f"{modulo.__name__} carregado de fora do ambiente: {modulo.__file__}")
    from mapabr.geo import contornos, municipios

    if len(contornos()) != 27 or len(municipios()) < 5500:
        raise SystemExit("Base geografica incompleta.")
    print("Ambiente verificado.")


if __name__ == "__main__":
    main()
