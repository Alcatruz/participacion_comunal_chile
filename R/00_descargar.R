# 00_descargar.R
# Completa la carpeta de crudos (ver R/00_config.R) y verifica que cada archivo
# sea identico al registrado en data-raw/manifiesto_crudos.csv (SHA-256).
#
# Fuentes:
#   1. 1989-2010, sitio historico del Servel (historial.servel.cl). Por eleccion,
#      dos paginas por circunscripcion senatorial (201 a 219): mcomuna (mesas e
#      inscritos por comuna) y vcomuna (votos emitidos por comuna).
#   2. 2012-2025, archivos "Datos de eleccion" que el Servel enlaza desde sus
#      tableros Power BI (bucket recursos-powerbi en S3). En 2023_cc se agrega
#      el archivo de la papeleta de pueblos indigenas (columna `complemento`).
#   3. Pobreza comunal por ingresos 2017 (SAE), Ministerio de Desarrollo Social
#      y Familia, Observatorio Social.
# La base previa 2016-2021 (base_previa/) no se descarga; solo la usa la
# validacion, que la salta si no esta.
#
# Uso: Rscript R/00_descargar.R               baja lo que falte y verifica
#      Rscript R/00_descargar.R --manifiesto  ademas reescribe el manifiesto

source("R/00_config.R")
args <- commandArgs(trailingOnly = TRUE)
generar_manifiesto <- "--manifiesto" %in% args

elec <- read.csv("data-raw/elecciones.csv", stringsAsFactors = FALSE)

# Archivos esperados en la carpeta de crudos ----------------------------------
esperados <- list()
agregar <- function(archivo, url) esperados[[length(esperados) + 1]] <<- data.frame(archivo = archivo, url = url)
for (i in seq_len(nrow(elec))) {
  e <- elec[i, ]
  if (e$fuente == "historico") {
    for (z in 201:219) {
      agregar(sprintf("historico_1989_2009/%s/mcomuna%d.htm", e$id, z),
              sprintf("%s/%s/circunscripciones/mcomuna%d.htm", URL_HISTORICO, e$origen, z))
      agregar(sprintf("historico_1989_2009/%s/vcomuna%d.htm", e$id, z),
              sprintf("%s/%s/circunscripciones/total/vcomuna%d.htm", URL_HISTORICO, e$origen, z))
    }
  }
  if (e$fuente == "servel_s3") {
    agregar(file.path("servel_2012_2025", e$id, basename(e$origen)), paste(URL_S3, e$origen, sep = "/"))
    if (!is.na(e$complemento) && e$complemento != "")
      agregar(file.path("servel_2012_2025", e$id, "complemento", basename(e$complemento)),
              paste(URL_S3, e$complemento, sep = "/"))
  }
}
agregar(ARCHIVO_POBREZA, URL_POBREZA)
esperados <- do.call(rbind, esperados)

# Descarga de lo que falte -----------------------------------------------------
faltan <- esperados[!file.exists(file.path(DIR_CRUDOS, esperados$archivo)), ]
message("Carpeta de crudos: ", DIR_CRUDOS, ". Archivos esperados: ", nrow(esperados),
        "; faltan: ", nrow(faltan))
for (i in seq_len(nrow(faltan))) {
  destino <- file.path(DIR_CRUDOS, faltan$archivo[i])
  dir.create(dirname(destino), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(destino, ".part")
  ok <- tryCatch({ curl::curl_download(faltan$url[i], tmp, quiet = TRUE); TRUE },
                 error = function(err) { message("  ERROR ", faltan$url[i], ": ", conditionMessage(err)); FALSE })
  if (ok) file.rename(tmp, destino)
  Sys.sleep(0.3)  # pausa corta para no cargar los servidores
}

# Manifiesto -------------------------------------------------------------------
ruta_man <- "data-raw/manifiesto_crudos.csv"
huella <- function(f) digest::digest(file = f, algo = "sha256")
actual <- esperados
if (file.exists(file.path(DIR_CRUDOS, ARCHIVO_BASE_PREVIA)))
  actual <- rbind(actual, data.frame(archivo = ARCHIVO_BASE_PREVIA, url = NA))
rutas <- file.path(DIR_CRUDOS, actual$archivo)
actual$bytes <- ifelse(file.exists(rutas), file.size(rutas), NA)
message("Calculando SHA-256 de ", sum(file.exists(rutas)), " archivos...")
actual$sha256 <- vapply(rutas, function(f) if (file.exists(f)) huella(f) else NA_character_, "", USE.NAMES = FALSE)

if (generar_manifiesto || !file.exists(ruta_man)) {
  write.csv(actual[, c("archivo", "bytes", "sha256", "url")], ruta_man, row.names = FALSE, na = "")
  message("Manifiesto escrito: ", ruta_man)
} else {
  man <- read.csv(ruta_man, stringsAsFactors = FALSE)
  m <- merge(man, actual[, c("archivo", "sha256")], by = "archivo", all.x = TRUE, suffixes = c("_man", "_hoy"))
  ausentes <- m$archivo[is.na(m$sha256_hoy) & m$archivo != ARCHIVO_BASE_PREVIA]
  distintos <- m$archivo[!is.na(m$sha256_hoy) & m$sha256_man != m$sha256_hoy]
  if (length(ausentes)) warning("Faltan ", length(ausentes), " archivos: ", paste(head(ausentes, 10), collapse = ", "))
  if (length(distintos)) warning("Cambiaron respecto del manifiesto: ", paste(distintos, collapse = ", "),
                                 ". La fuente pudo publicar otra version; revisar antes de usar.")
  if (!length(ausentes) && !length(distintos))
    message("Los ", sum(!is.na(m$sha256_hoy)), " archivos coinciden con el manifiesto.")
}
