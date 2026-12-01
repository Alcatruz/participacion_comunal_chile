# correr_todo.R
# Flujo completo, desde los crudos hasta la base, la validacion, las figuras y
# los datos del mapa. Correr desde la carpeta del repositorio:
#   Rscript correr_todo.R
#
# Los crudos se leen de la carpeta definida en R/00_config.R (por defecto,
# participacion_comunal_chile_datos en Google Drive). Si no esta, el primer paso
# baja todo de las fuentes originales (unos 650 MB) y lo verifica contra
# data-raw/manifiesto_crudos.csv.

pasos <- c("R/00_descargar.R", "R/01_construir_base.R", "R/02_validar.R",
           "R/03_analisis.R", "R/04_web.R")
inicio <- Sys.time()
for (p in pasos) {
  message("\n==== ", p)
  t <- system.time(source(p, local = new.env(), encoding = "UTF-8"))
  message("---- ", p, ": ", round(t[["elapsed"]]), " s")
}
dir.create("output", showWarnings = FALSE)
writeLines(capture.output(sessionInfo()), "output/sessionInfo.txt")
message("\nListo en ", round(as.numeric(difftime(Sys.time(), inicio, units = "mins")), 1), " min.")
