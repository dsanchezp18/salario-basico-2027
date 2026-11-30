# Analysis

## Propósito

Cálculos, tablas y figuras del artículo. Este artículo no tiene etapa de
limpieza: cada script lee `data/raw/` directamente.

## Contenido

- `01_calculate_costo_laboral.R`: costo para el empleador de un trabajador con SBU (Tabla 1).
- `02_plot_productividad.R`: VAB no petrolero por trabajador frente al SBU (Gráfico 1).
- `03_plot_precio_capital.R`: precios de maquinaria, computadoras y software frente al SBU (Gráfico 4).
- `04_compare_maquinaria_nacional.R`: INPP de maquinaria frente al costo laboral.
- `05_calculate_ingreso_informales.R`: mediana del ingreso laboral formal e informal (ENEMDU).
- `06_plot_vab_por_trabajador_sector.R`: VAB por trabajador de 13 sectores (Gráfico 2).
- `07_calculate_quien_gana_basico.R`: quién gana menos, alrededor o más que el básico (ENEMDU).
- `08_plot_basico_por_rama.R`: ingreso frente al básico por rama y sector (Gráficos 3 y 5); lee la tabla del script 06.

## Convención de nombres

`NN_verbo_descripcion.R`, en el orden de `MASTER.R`.

## Dependencias

Lee `data/raw/` y `code/functions/common.R`; escribe `outputs/tables/` y `outputs/graphs/`.
