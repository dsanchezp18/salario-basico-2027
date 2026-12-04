# ============================================================
# Exportar los datos de los gráficos interactivos
# Author: Daniel Sánchez Pazmiño
# Purpose: Escribir un JSON por gráfico del artículo para la versión
#   interactiva (Observable Plot) en elquantificador.org. Los valores
#   salen de las mismas tablas que dibujan los gráficos de R. El promedio
#   de formales que ganan hasta el básico (la línea horizontal del
#   Gráfico 5) repite el cálculo de 08_plot_basico_por_rama.R sobre los
#   microdatos de la ENEMDU, porque ese script no lo guarda en una tabla.
# Inputs:  outputs/tables/indice_vab_sbu_2017_2025.csv
#          outputs/tables/vab_por_trabajador_sector.csv
#          outputs/tables/gana_menos_del_basico_por_sector_2026.csv
#          outputs/tables/precio_capital_vs_sbu.csv
#          outputs/tables/basico_por_sector_grupos_bce_2026.csv
#          data/raw/sbu/sbu_ecuador_2007_2027.csv
#          data/raw/enemdu/enemdu_persona_2026_l_trimestre.sav,
#          enemdu_persona_2026_04.sav y enemdu_persona_2026_05.sav
#          (no se versionan)
# Outputs: outputs/observable/grafico1.json ... grafico5.json
# ============================================================

# 0. Setup ----

library(dplyr)
library(haven)
library(jsonlite)
library(purrr)
library(readr)
library(stringr)
library(tidyr)

output_dir <- "outputs/observable"
script_path <- "code/analysis/09_export_observable_json.R"

dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

# Mismos colores que code/functions/common.R: azul, gris (grey45) y el gris
# oscuro (grey20) del salario básico en el Gráfico 1.
azul <- "#2D7DB3"
gris <- "#737373"
gris_oscuro <- "#333333"

limite_alto <- 506

columnas <- c("secemp", "ingrl", "fexp", "rama1")

# Las etiquetas siguen el formato del artículo: porcentajes enteros con
# signo en el Gráfico 2 y sin signo en el Gráfico 3.
pct_signed <- function(x) sprintf("%+d%%", round(x))
pct_round <- function(x) paste0(round(x), "%")

# 1. Read inputs ----

indices <- read_csv(
  "outputs/tables/indice_vab_sbu_2017_2025.csv",
  show_col_types = FALSE
)

vab_por_trabajador <- read_csv(
  "outputs/tables/vab_por_trabajador_sector.csv",
  show_col_types = FALSE
)

gana_menos <- read_csv(
  "outputs/tables/gana_menos_del_basico_por_sector_2026.csv",
  show_col_types = FALSE
)

precio_capital <- read_csv(
  "outputs/tables/precio_capital_vs_sbu.csv",
  show_col_types = FALSE
)

grafico_5 <- read_csv(
  "outputs/tables/basico_por_sector_grupos_bce_2026.csv",
  show_col_types = FALSE
)

sbu <- read_csv("data/raw/sbu/sbu_ecuador_2007_2027.csv", show_col_types = FALSE)

primer_trimestre <- read_sav(
  "data/raw/enemdu/enemdu_persona_2026_l_trimestre.sav",
  encoding = "latin1",
  col_select = c(all_of(columnas), mes)
) |>
  zap_labels() |>
  mutate(mes = as.character(mes))

abril <- read_sav(
  "data/raw/enemdu/enemdu_persona_2026_04.sav",
  col_select = all_of(columnas)
) |>
  zap_labels() |>
  mutate(mes = "04")

mayo <- read_sav(
  "data/raw/enemdu/enemdu_persona_2026_05.sav",
  col_select = all_of(columnas)
) |>
  zap_labels() |>
  mutate(mes = "05")

# 2. Prepare data ----

# Mismo cálculo que 08_plot_basico_por_rama.R: cada mes pesa lo mismo, y los
# formales son secemp 1 entre quienes trabajan con ingreso conocido.
formales <- bind_rows(primer_trimestre, abril, mayo) |>
  mutate(across(c(secemp, ingrl, fexp, rama1), as.numeric)) |>
  mutate(peso = fexp / sum(fexp, na.rm = TRUE), .by = mes) |>
  filter(
    secemp == 1,
    !is.na(ingrl),
    ingrl < 999999,
    fexp > 0,
    rama1 %in% 1:21
  )

formales_hasta_el_basico_total <- 100 *
  sum(formales$peso[formales$ingrl <= limite_alto], na.rm = TRUE) /
  sum(formales$peso, na.rm = TRUE)

cambio_sbu <- 100 * (sbu$sbu[sbu$anio == 2025] / sbu$sbu[sbu$anio == 2017] - 1)

# 3. Gráfico 1: índices de valor agregado y salario básico ----

nombres_serie <- c(
  indice_sbu = "Salario básico",
  indice_vab = "Valor agregado",
  indice_vab_trabajador = "Valor agregado por trabajador"
)

grafico1_data <- indices |>
  pivot_longer(-anio, names_to = "serie", values_to = "indice") |>
  mutate(serie = unname(nombres_serie[serie]))

grafico1_json <- list(
  id = "salario-basico-2027-grafico1",
  kind = "line",
  config = list(
    x = "anio",
    y = "indice",
    series = "serie",
    x_format = "year",
    y_label = "Índice (2017 = 100)",
    y_domain = c(90, 130),
    y_ticks = c(90, 100, 110, 120, 130),
    reference_y = 100,
    show_points = TRUE,
    palette = list(
      "Salario básico" = gris_oscuro,
      "Valor agregado" = gris,
      "Valor agregado por trabajador" = azul
    ),
    line_widths = list("Valor agregado por trabajador" = 4)
  ),
  source_script = script_path,
  data = grafico1_data
)

# 4. Gráfico 2: valor agregado por trabajador por sector ----

grafico2_data <- vab_por_trabajador |>
  transmute(
    sector,
    cambio = round(cambio, 2),
    etiqueta = pct_signed(cambio),
    grupo = if_else(
      sobre_sbu,
      "Creció más que el básico",
      "Creció menos que el básico"
    )
  )

grafico2_json <- list(
  id = "salario-basico-2027-grafico2",
  kind = "horizontal-bar",
  config = list(
    category = "sector",
    series = "grupo",
    category_order = grafico2_data$sector,
    value = "cambio",
    value_format = "percent_points",
    label = "etiqueta",
    label_x = 70,
    label_fill_series = TRUE,
    label_bold = TRUE,
    x_label = "Variación entre 2017 y 2025",
    x_domain = c(-25, 70),
    x_ticks = c(-20, 0, 20, 40, 60),
    x_ticks_compact = c(-20, 20, 60),
    margin_left = 200,
    height = 560,
    hide_legend = TRUE,
    palette = list(
      "Creció más que el básico" = gris,
      "Creció menos que el básico" = azul
    ),
    reference_x = round(cambio_sbu, 2),
    reference_label = paste0("Salario básico: +", round(cambio_sbu), "%"),
    tip_pointer = "y",
    tip_fields = list(
      list(field = "sector", label = "Sector"),
      list(field = "etiqueta", label = "Variación del valor agregado por trabajador")
    )
  ),
  source_script = script_path,
  data = grafico2_data
)

# 5. Gráfico 3: quienes ganan menos de $482 por sector ----

# Una fila por sector y tipo de empleo. Las filas sin empleo formal van
# primero para que esa parte quede a la izquierda de la barra, como en R; la
# etiqueta del total va solo en la fila con empleo formal.
grafico3_data <- gana_menos |>
  mutate(
    sin_formal = round(sin_empleo_formal, 2),
    con_formal = round(con_empleo_formal, 2)
  ) |>
  pivot_longer(
    c(sin_empleo_formal, con_empleo_formal),
    names_to = "empleo",
    values_to = "porcentaje"
  ) |>
  mutate(
    empleo = if_else(
      empleo == "sin_empleo_formal",
      "Sin empleo formal",
      "Con empleo formal"
    ),
    porcentaje = round(porcentaje, 2),
    total = round(gana_menos_de_482, 2),
    etiqueta = if_else(empleo == "Con empleo formal", pct_round(total), "")
  ) |>
  arrange(desc(empleo)) |>
  select(sector, empleo, porcentaje, total, etiqueta, sin_formal, con_formal)

grafico3_json <- list(
  id = "salario-basico-2027-grafico3",
  kind = "horizontal-bar",
  config = list(
    category = "sector",
    series = "empleo",
    category_order = gana_menos$sector,
    value = "porcentaje",
    value_format = "percent_points",
    label = "etiqueta",
    label_value = "total",
    label_offset = 1.5,
    label_bold = TRUE,
    x_label = "Personas que trabajan y ganan menos de $482",
    x_domain = c(0, 95),
    x_ticks = c(0, 25, 50, 75),
    x_ticks_compact = c(0, 50),
    margin_left = 200,
    height = 560,
    palette = list(
      "Con empleo formal" = gris,
      "Sin empleo formal" = azul
    ),
    tip_pointer = "y",
    tip_fields = list(
      list(field = "sector", label = "Sector"),
      list(field = "total", label = "Ganan menos de $482", format = "percent_points"),
      list(field = "sin_formal", label = "Sin empleo formal", format = "percent_points"),
      list(field = "con_formal", label = "Con empleo formal", format = "percent_points")
    )
  ),
  source_script = script_path,
  data = grafico3_data
)

# 6. Gráfico 4: salario básico y precios de maquinaria y software ----

grafico4_json <- list(
  id = "salario-basico-2027-grafico4",
  kind = "line",
  config = list(
    x = "anio",
    y = "indice",
    series = "serie",
    x_format = "year",
    x_ticks = c(2007, 2012, 2017, 2022, 2026),
    x_ticks_compact = c(2007, 2017, 2026),
    y_label = "Índice (2007 = 100)",
    y_domain = c(0, 300),
    y_ticks = c(0, 100, 200, 300),
    reference_y = 100,
    reference_dashed = TRUE,
    palette = list(
      "Salario básico" = azul,
      "Maquinaria industrial" = gris,
      "Software" = gris,
      "Computadoras" = gris
    ),
    line_widths = list("Salario básico" = 4),
    end_label_max = 21,
    end_label_compact = list(
      "Maquinaria industrial" = "Maquinaria ind."
    )
  ),
  source_script = script_path,
  data = select(precio_capital, serie, anio, indice)
)

# 7. Gráfico 5: presión y exposición por sector ----

# Posición de cada nombre, en las unidades de los ejes, copiada de
# 08_plot_basico_por_rama.R. La alineación pasa de 0, 0,5 y 1 a los
# nombres que usa Observable Plot.
posicion_nombre <- tribble(
  ~sector,                           ~x_nombre, ~y_nombre, ~alineacion, ~ancho,
  "Comercio",                        41.4,      58.3,      0.5,         18,
  "Manufactura",                     31.0,      33.3,      0,           18,
  "Construcción",                    -23.5,     30.0,      0,           18,
  "Agricultura y pesca",             27.5,      43.5,      0,           18,
  "Alojamiento y comidas",           16.9,      53.8,      0,           12,
  "Profesionales y administrativos", -6.1,      47.2,      0.5,         18,
  "Transporte",                      -1.1,      33.5,      0.5,         18,
  "Arte y otros servicios",          5.9,       60.3,      0.5,         18,
  "Información y comunicación",      12.5,      28.5,      0.5,         18,
  "Salud",                           34.0,      21.2,      0,           18,
  "Enseñanza",                       19.5,      12.5,      1,           18,
  "Actividades financieras",         59.5,      14.5,      1,           18
)

grafico5_data <- grafico_5 |>
  left_join(
    posicion_nombre,
    by = join_by(sector),
    relationship = "one-to-one"
  ) |>
  transmute(
    sector,
    nombre = map2_chr(sector, ancho, str_wrap),
    cambio_vab_trabajador = round(cambio_vab_trabajador, 2),
    formales_hasta_el_basico = round(formales_hasta_el_basico, 2),
    parte_alrededor = round(parte_de_quienes_ganan_alrededor, 2),
    grupo = if_else(mas_presion, "Más presión", "Menos presión"),
    x_nombre,
    y_nombre,
    alineacion = case_when(
      alineacion == 0 ~ "start",
      alineacion == 1 ~ "end",
      .default = "middle"
    )
  )

grafico5_json <- list(
  id = "salario-basico-2027-grafico5",
  kind = "bubble",
  config = list(
    x = "cambio_vab_trabajador",
    y = "formales_hasta_el_basico",
    r = "parte_alrededor",
    series = "grupo",
    label = "nombre",
    label_x = "x_nombre",
    label_y = "y_nombre",
    label_anchor = "alineacion",
    x_label = "Variación del valor agregado por trabajador, 2017-2025 →",
    y_label = "↑ Formales que ganan hasta el básico, 2026",
    x_format = "percent_points",
    y_format = "percent_points",
    x_domain = c(-25, 60),
    x_ticks = c(-20, 0, 20, 40, 60),
    y_domain = c(0, 65),
    y_ticks = c(0, 20, 40, 60),
    palette = list("Más presión" = azul, "Menos presión" = gris),
    shade = list(
      x1 = -25,
      x2 = round(cambio_sbu, 2),
      y1 = round(formales_hasta_el_basico_total, 2),
      y2 = 65,
      color = azul,
      opacity = 0.08
    ),
    reference_x = list(
      value = round(cambio_sbu, 2),
      label = paste0("El básico creció ", round(cambio_sbu), "%"),
      label_x = round(cambio_sbu, 2) - 1,
      label_y = 1.5,
      anchor = "end"
    ),
    reference_y = list(
      value = round(formales_hasta_el_basico_total, 2),
      label = paste0("Promedio: ", round(formales_hasta_el_basico_total), "%"),
      label_x = 60,
      label_y = round(formales_hasta_el_basico_total, 2) + 2,
      anchor = "end"
    ),
    tip_fields = list(
      list(field = "sector", label = "Sector"),
      list(
        field = "cambio_vab_trabajador",
        label = "Variación del valor agregado por trabajador",
        format = "percent_points"
      ),
      list(
        field = "formales_hasta_el_basico",
        label = "Formales que ganan hasta el básico",
        format = "percent_points"
      ),
      list(
        field = "parte_alrededor",
        label = "Parte de quienes ganan alrededor del básico",
        format = "percent_points"
      )
    )
  ),
  source_script = script_path,
  data = grafico5_data
)

# 8. Write outputs ----

charts <- list(
  grafico1 = grafico1_json,
  grafico2 = grafico2_json,
  grafico3 = grafico3_json,
  grafico4 = grafico4_json,
  grafico5 = grafico5_json
)

iwalk(
  charts,
  \(chart, name) write_json(
    chart,
    file.path(output_dir, paste0(name, ".json")),
    auto_unbox = TRUE,
    digits = NA,
    pretty = TRUE,
    dataframe = "rows"
  )
)

message("JSON de los gráficos interactivos escritos en ", output_dir)
