"""Base geográfica e projeção."""
import csv
import json
import math
from dataclasses import dataclass
from functools import lru_cache

from .paths import RAIZ

GEO = RAIZ / "assets" / "geo"
_COS = math.cos(math.radians(15))


@dataclass(frozen=True)
class Municipio:
    codigo: str
    nome: str
    uf: str
    lat: float
    lon: float
    capital: bool


@lru_cache
def municipios() -> tuple[Municipio, ...]:
    with (GEO / "municipios.csv").open(encoding="utf-8") as f:
        return tuple(
            Municipio(r["codigo_ibge"], r["nome"], r["uf"], float(r["latitude"]),
                      float(r["longitude"]), r["capital"] == "1")
            for r in csv.DictReader(f)
        )


@lru_cache
def contornos() -> dict:
    return json.loads((GEO / "ufs.json").read_text(encoding="utf-8"))


def projetar(lon: float, lat: float) -> tuple[float, float]:
    """Equirretangular com paralelo padrão em 15°S; y cresce para baixo."""
    return lon * _COS, -lat


def enquadrar(ufs, x, y, largura, altura):
    """Função (lon, lat) -> pixel que encaixa as UFs, centralizadas, na área dada."""
    pontos = [projetar(*p) for uf in ufs for anel in contornos()[uf] for p in anel]
    xs, ys = [p[0] for p in pontos], [p[1] for p in pontos]
    vao_x, vao_y = max(xs) - min(xs), max(ys) - min(ys)
    escala = min(largura / vao_x, altura / vao_y)
    dx = x + (largura - vao_x * escala) / 2 - min(xs) * escala
    dy = y + (altura - vao_y * escala) / 2 - min(ys) * escala

    def converter(lon, lat):
        px, py = projetar(lon, lat)
        return px * escala + dx, py * escala + dy

    return converter
