"""Raio das bolhas e formatação de números."""
import math

ESCALAS = {"area": "Área proporcional", "linear": "Raio linear", "log": "Logarítmica",
           "fixo": "Tamanho fixo"}


def raio(valor, maximo, escala, rmin, rmax, multiplicador) -> float:
    rmax = max(rmin, rmax)  # evita que valores maiores gerem bolhas menores
    if escala == "fixo" or maximo <= 0:
        return rmin * multiplicador
    p = min(max(valor, 0) / maximo, 1.0)
    if escala == "area":
        p = math.sqrt(p)
    elif escala == "log":
        p = math.log1p(max(valor, 0)) / math.log1p(maximo)
    return (rmin + (rmax - rmin) * p) * multiplicador


def formatar(valor: float) -> str:
    casas = 0 if float(valor).is_integer() else 2
    return f"{valor:,.{casas}f}".replace(",", "X").replace(".", ",").replace("X", ".")
