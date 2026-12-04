# ============================================================
# Reproducir el artículo sobre el salario básico de 2027
# Author: Daniel Sanchez
# Purpose: Ejecutar en orden los scripts de análisis desde la raíz del
#   repositorio. Los microdatos de la ENEMDU se descargan a mano (ver
#   documentation/ficha.md). Ver el artículo es un paso aparte, documentado
#   en README.md.
# Inputs:  Los scripts de code/analysis y los datos de data/raw
# Outputs: outputs/tables y outputs/graphs
# ============================================================

# 0. Setup ----

library(purrr)

# El script 08 lee la tabla de VAB por trabajador que escribe el 06.

pipeline_scripts <- c(
  "code/analysis/01_calculate_costo_laboral.R",
  "code/analysis/02_plot_productividad.R",
  "code/analysis/03_plot_precio_capital.R",
  "code/analysis/04_compare_maquinaria_nacional.R",
  "code/analysis/05_calculate_ingreso_informales.R",
  "code/analysis/06_plot_vab_por_trabajador_sector.R",
  "code/analysis/07_calculate_quien_gana_basico.R",
  "code/analysis/08_plot_basico_por_rama.R",
  "code/analysis/09_export_observable_json.R"
)

# 1. Run the pipeline ----

# Cada script corre en su propio entorno para que los objetos no pasen de
# un paso a otro; un stop() en cualquier script detiene la corrida.

walk(
  pipeline_scripts,
  \(pipeline_script) {
    source(pipeline_script, local = new.env(), encoding = "UTF-8")
  }
)

# 2. Write run record ----

dir.create("outputs/tables", recursive = TRUE, showWarnings = FALSE)

writeLines(
  capture.output(sessionInfo()),
  "outputs/tables/session_info.txt"
)

message("Pipeline completo. Revisa outputs/.")
