# 00_descargar.R
# Descarga los datos crudos del Servel para cada eleccion de data-raw/elecciones.csv.
#
# Dos fuentes:
#   1. 1989-2009, sitio historico del Servel (historial.servel.cl). Por cada
#      eleccion se bajan dos paginas por circunscripcion senatorial (201 a 219):
#      mcomuna = mesas e inscritos por comuna; vcomuna = votos emitidos por comuna.
#   2. 2012-2025, archivos "Datos de eleccion" que el Servel enlaza desde sus
#      tableros Power BI (bucket recursos-powerbi en S3). Cada archivo queda en
#      su propia carpeta y se descomprime ahi con bsdtar (tar.exe de Windows).
#
# Uso: Rscript R/00_descargar.R            (todas las elecciones)
#      Rscript R/00_descargar.R 2012_muni  (solo las indicadas)
# No vuelve a bajar lo que ya existe.

elec <- read.csv("data-raw/elecciones.csv", stringsAsFactors = FALSE)
args <- commandArgs(trailingOnly = TRUE)
if (length(args) > 0) elec <- elec[elec$id %in% args, ]

url_hist <- "https://historial.servel.cl/SitioHistorico/paginas"
url_s3 <- "https://recursos-powerbi.s3.us-east-1.amazonaws.com/download"
bsdtar <- file.path(Sys.getenv("WINDIR"), "System32", "tar.exe")

bajar <- function(url, destino) {
  if (file.exists(destino) && file.size(destino) > 0) return(invisible("existe"))
  dir.create(dirname(destino), recursive = TRUE, showWarnings = FALSE)
  ok <- tryCatch({
    curl::curl_download(url, destino, quiet = TRUE)
    TRUE
  }, error = function(e) {
    message("  ERROR ", url, ": ", conditionMessage(e))
    FALSE
  })
  Sys.sleep(0.3)  # pausa corta para no cargar el servidor
  invisible(ok)
}

bajar_y_extraer <- function(origen, dir_e) {
  archivo <- file.path(dir_e, basename(origen))
  bajar(paste(url_s3, origen, sep = "/"), archivo)
  dir_x <- file.path(dir_e, "extraido")
  if (file.exists(archivo) && !dir.exists(dir_x)) {
    dir.create(dir_x)
    res <- system2(bsdtar, c("-xf", shQuote(normalizePath(archivo)), "-C", shQuote(normalizePath(dir_x))),
                   stdout = TRUE, stderr = TRUE)
    if (length(res)) message("  bsdtar: ", paste(res, collapse = " "))
  }
  message("  ", basename(origen), ": ", round(file.size(archivo) / 2^20, 1), " MB; ",
          length(list.files(dir_x, recursive = TRUE)), " archivos extraidos")
}

for (i in seq_len(nrow(elec))) {
  e <- elec[i, ]
  message(e$id, " (", e$fuente, ")")

  if (e$fuente == "historico") {
    dir_e <- file.path("data-raw", "historico_1989_2009", e$id)
    for (z in 201:219) {
      bajar(sprintf("%s/%s/circunscripciones/mcomuna%d.htm", url_hist, e$origen, z),
            file.path(dir_e, sprintf("mcomuna%d.htm", z)))
      bajar(sprintf("%s/%s/circunscripciones/total/vcomuna%d.htm", url_hist, e$origen, z),
            file.path(dir_e, sprintf("vcomuna%d.htm", z)))
    }
  }

  if (e$fuente == "servel_s3") {
    dir_e <- file.path("data-raw", "servel_2012_2025", e$id)
    bajar_y_extraer(e$origen, dir_e)
    # Archivo complementario (2023_cc: papeleta de pueblos indigenas)
    if (!is.na(e$complemento) && e$complemento != "")
      bajar_y_extraer(e$complemento, file.path(dir_e, "complemento"))
  }
}
