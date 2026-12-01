# 00_config.R
# Rutas de los datos crudos. Lo cargan todos los scripts.
#
# Los crudos (archivos del Servel, paginas del sitio historico y la planilla de
# pobreza comunal) viven fuera del repositorio, en una carpeta de Google Drive.
# La carpeta se busca en este orden:
#   1. la variable de entorno PARTICIPACION_CRUDOS, si esta definida
#      (por ejemplo en ~/.Renviron);
#   2. participacion_comunal_chile_datos en Google Drive para escritorio,
#      en G:/Mi unidad o G:/My Drive;
#   3. data-raw/crudos dentro del repositorio.
# Si la carpeta no existe o le faltan archivos, R/00_descargar.R los baja de las
# fuentes originales y los verifica contra data-raw/manifiesto_crudos.csv.
#
# Los .rar y .zip se descomprimen en una cache local (DIR_CACHE), fuera de
# OneDrive y de Drive. Se puede borrar sin perder nada.

DIR_CRUDOS <- Sys.getenv("PARTICIPACION_CRUDOS", "")
if (DIR_CRUDOS == "") {
  candidatos <- c("G:/Mi unidad/participacion_comunal_chile_datos",
                  "G:/My Drive/participacion_comunal_chile_datos",
                  "data-raw/crudos")
  existe <- dir.exists(candidatos)
  DIR_CRUDOS <- if (any(existe)) candidatos[existe][1] else "data-raw/crudos"
}
DIR_CACHE <- Sys.getenv("PARTICIPACION_CACHE",
                        tools::R_user_dir("participacion_comunal_chile", which = "cache"))
dir.create(DIR_CACHE, recursive = TRUE, showWarnings = FALSE)

URL_HISTORICO <- "https://historial.servel.cl/SitioHistorico/paginas"
URL_S3 <- "https://recursos-powerbi.s3.us-east-1.amazonaws.com/download"
URL_POBREZA <- "https://observatorio.ministeriodesarrollosocial.gob.cl/storage/docs/pobreza-comunal/2017/PLANILLA_Estimaciones_comunales_tasa_pobreza_por_ingresos_multidimensional_2017.xlsx"
ARCHIVO_POBREZA <- file.path("pobreza_sae_2017", basename(URL_POBREZA))
ARCHIVO_BASE_PREVIA <- file.path("base_previa", "participacion_2016_2021_up.rds")
