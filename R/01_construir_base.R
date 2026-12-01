# 01_construir_base.R
# Arma la base comunal de participacion electoral 1989-2025 a partir de los
# archivos crudos de la carpeta DIR_CRUDOS (ver R/00_config.R), que completa y
# verifica R/00_descargar.R.
#
# Salida: data/participacion_comunal.csv y data/participacion_comunal.rds
#   Una fila por comuna y eleccion. Variables:
#   id_eleccion, fecha, anio, tipo, regimen, cut, comuna, region,
#   inscritos, votantes, participacion (= votantes / inscritos), n_mesas
#
# Decisiones de limpieza (todas documentadas aqui):
#   1. Solo votacion en Chile. Desde 2017 los archivos del Servel traen la
#      participacion en el extranjero en una hoja aparte, que no se usa porque
#      esas mesas no pertenecen a ninguna comuna.
#   2. "Votantes" = votos emitidos (validos + nulos + blancos), que es lo que el
#      Servel reporta como votantes por mesa desde 2012 y como "Total emitidos"
#      en el sitio historico 1989-2009.
#   3. Antartica (12202) se suma a Cabo de Hornos (12201) en todas las
#      elecciones. El Servel las informa juntas en varios procesos y los
#      electores de Antartica votan en Puerto Williams.
#   4. Las comunas creadas despues de 1989 aparecen desde su primera eleccion
#      (334 comunas en 1992-1993, 341 en 1996-2001, 345 desde 2004). No se
#      imputan hacia atras.
#   5. 1989 no tiene inscritos por comuna en el sitio historico (aparecen como
#      "-") y el archivo de padron 1988-2009 del Servel solo llega a region.
#      Esa eleccion queda con votantes, pero inscritos y participacion en NA.
#   6. Antes de 2012 el denominador son los inscritos (inscripcion voluntaria).
#      Desde 2012 es el padron completo (inscripcion automatica). Las tasas de
#      ambos periodos no son comparables directamente; la variable `regimen`
#      marca el cambio.
#   7. En la eleccion del Consejo Constitucional 2023 hubo dos papeletas, la
#      general y la de pueblos indigenas. El archivo general cuenta a todos los
#      inscritos pero solo a quienes votaron en la papeleta general. Se suman
#      los votantes de la papeleta indigena (columna `complemento` de
#      data-raw/elecciones.csv). Sin esto, comunas como Saavedra o San Juan de
#      la Costa quedan hasta 30 puntos abajo.
#   8. Si en una comuna los votantes superan a los inscritos, la participacion
#      queda en NA y se conservan los conteos. Ocurre una vez, Alto Biobio en
#      2023_cc (5.881 votantes sobre 5.467 inscritos): la papeleta indigena
#      registra 2.684 votos en la comuna, cuando el plebiscito de diciembre de
#      2023 tuvo 4.558 votantes en total.

suppressPackageStartupMessages({
  library(dplyr)
  library(rvest)
})

source("R/00_config.R")   # DIR_CRUDOS (carpeta en Drive) y DIR_CACHE
elec <- read.csv("data-raw/elecciones.csv", stringsAsFactors = FALSE)

# Descomprime un .rar o .zip de la carpeta de crudos en la cache local (una vez)
bsdtar <- file.path(Sys.getenv("WINDIR"), "System32", "tar.exe")
if (!file.exists(bsdtar)) bsdtar <- Sys.which("bsdtar")
extraer <- function(id, origen, sub = "principal") {
  dir_a <- file.path(DIR_CRUDOS, "servel_2012_2025", id)
  if (sub == "complemento") dir_a <- file.path(dir_a, "complemento")
  archivo <- file.path(dir_a, basename(origen))
  dir_x <- file.path(DIR_CACHE, id, sub)
  if (!dir.exists(dir_x) || !length(list.files(dir_x))) {
    if (!file.exists(archivo)) stop("Falta ", archivo, ". Correr R/00_descargar.R")
    dir.create(dir_x, recursive = TRUE, showWarnings = FALSE)
    res <- system2(bsdtar, c("-xf", shQuote(normalizePath(archivo)), "-C", shQuote(normalizePath(dir_x))),
                   stdout = TRUE, stderr = TRUE)
    if (length(res)) message("  bsdtar: ", paste(res, collapse = " "))
  }
  dir_x
}

# ---------------------------------------------------------------------------
# Utilidades
# ---------------------------------------------------------------------------

# Clave de comuna: mayusculas, sin tildes, sin signos ni espacios
clave <- function(x) {
  x <- toupper(trimws(x))
  x <- iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT")
  x <- gsub("\\(.*\\)", "", x)          # "CABO DE HORNOS(EX-NAVARINO)"
  gsub("[^A-Z]", "", x)
}

# Numeros con punto de miles ("1.502.878")
num <- function(x) as.numeric(gsub("[^0-9]", "", x))

# ---------------------------------------------------------------------------
# 1. Sitio historico 1989-2009
# ---------------------------------------------------------------------------

leer_tabla_comunal <- function(archivo) {
  h <- read_html(archivo, encoding = "ISO-8859-1")
  tb <- html_table(h, header = FALSE)
  # la tabla de datos es la que tiene "Comuna" en la primera fila
  tb <- tb[sapply(tb, function(t) nrow(t) > 1 && identical(trimws(t[[1]][1]), "Comuna"))][[1]]
  tb <- as.data.frame(tb)
  tb <- tb[-1, ]
  tb <- tb[tb[[1]] != "" & !grepl("^Total", tb[[1]]), ]
  tb
}

leer_historico <- function(id) {
  dir_e <- file.path(DIR_CRUDOS, "historico_1989_2009", id)
  out <- list()
  for (z in 201:219) {
    m <- leer_tabla_comunal(file.path(dir_e, sprintf("mcomuna%d.htm", z)))
    v <- leer_tabla_comunal(file.path(dir_e, sprintf("vcomuna%d.htm", z)))
    # mcomuna: Comuna, Mesas V, Mesas M, Mesas Total, Inscritos V, Inscritos M, Inscritos Total
    m <- data.frame(comuna_servel = m[[1]], n_mesas = num(m[[4]]), inscritos = num(m[[7]]))
    # vcomuna: Comuna, Validos, %, Nulos, %, Blancos, %, Total Emitidos, %
    v <- data.frame(comuna_servel = v[[1]], votantes = num(v[[8]]))
    if (!setequal(m$comuna_servel, v$comuna_servel))
      message("  ", id, " circ. ", z, ": comunas sin pareo entre inscritos y votos: ",
              paste(c(setdiff(m$comuna_servel, v$comuna_servel), setdiff(v$comuna_servel, m$comuna_servel)), collapse = ", "))
    mv <- merge(m, v, by = "comuna_servel", all = TRUE)
    out[[length(out) + 1]] <- mv
  }
  out <- do.call(rbind, out)
  out$region_servel <- NA_character_
  out
}

# ---------------------------------------------------------------------------
# 2. Archivos Servel 2012-2025 (hoja "Participacion", nivel mesa)
# ---------------------------------------------------------------------------

leer_s3 <- function(id, dir_x) {
  xl <- list.files(dir_x, pattern = "\\.xlsx$", recursive = TRUE, full.names = TRUE)
  hoja <- NULL
  for (f in xl) {
    sh <- readxl::excel_sheets(f)
    # Limpieza 1: desde 2017 hay una hoja aparte para el extranjero; se usa la de Chile
    k <- grep("^Participaci", sh, value = TRUE)
    k <- k[!grepl("extranjero", k, ignore.case = TRUE)]
    if (length(k)) { hoja <- k[1]; archivo <- f; break }
  }
  if (is.null(hoja)) stop("No encontre hoja de participacion en ", id)

  x <- as.data.frame(readxl::read_excel(archivo, sheet = hoja, col_names = FALSE,
                                        col_types = "text", .name_repair = "minimal"))
  # la fila de encabezado es la que contiene "Inscritos"
  fila <- which(apply(x, 1, function(r) any(grepl("^Inscritos$", trimws(r)))))[1]
  enc <- trimws(as.character(x[fila, ]))
  x <- x[-(1:fila), ]
  names(x) <- enc

  c_reg <- grep("^Regi", enc, value = TRUE)
  c_reg <- c_reg[!grepl("^Nro", c_reg)][1]
  c_com <- grep("^Comuna$", enc, value = TRUE)[1]
  c_ins <- grep("^Inscritos$", enc, value = TRUE)[1]
  c_vot <- grep("^(Votantes|Votos|Votaci.n)$", enc, value = TRUE)[1]
  if (any(is.na(c(c_reg, c_com, c_ins, c_vot)))) stop("Columnas no encontradas en ", id, ": ", paste(enc, collapse = " | "))

  d <- data.frame(region_servel = x[[c_reg]], comuna_servel = x[[c_com]],
                  inscritos = as.numeric(x[[c_ins]]), votantes = as.numeric(x[[c_vot]]))
  d <- d[!is.na(d$comuna_servel) & d$comuna_servel != "", ]

  # Limpieza 1: fuera las mesas del extranjero
  ext <- grepl("EXTRANJERO", toupper(d$region_servel))
  if (any(ext)) message("  ", id, ": se excluyen ", sum(ext), " mesas en el extranjero (",
                        sum(d$votantes[ext], na.rm = TRUE), " votantes)")
  d <- d[!ext, ]

  d %>%
    group_by(region_servel, comuna_servel) %>%
    summarise(n_mesas = n(), inscritos = sum(inscritos, na.rm = TRUE),
              votantes = sum(votantes, na.rm = TRUE), .groups = "drop") %>%
    as.data.frame()
}

# ---------------------------------------------------------------------------
# 3. Leer todas las elecciones
# ---------------------------------------------------------------------------

crudo <- list()
for (i in seq_len(nrow(elec))) {
  e <- elec[i, ]
  message(e$id)
  d <- if (e$fuente == "historico") leer_historico(e$id) else leer_s3(e$id, extraer(e$id, e$origen))
  # Limpieza 7: en 2023_cc se suman los votantes de la papeleta de pueblos indigenas
  if (!is.na(e$complemento) && e$complemento != "") {
    comp <- leer_s3(e$id, extraer(e$id, e$complemento, "complemento"))
    extra <- comp$votantes[match(paste(d$region_servel, d$comuna_servel),
                                 paste(comp$region_servel, comp$comuna_servel))]
    if (sum(comp$votantes) != sum(extra, na.rm = TRUE)) stop("Complemento sin pareo completo en ", e$id)
    d$votantes <- d$votantes + ifelse(is.na(extra), 0, extra)
    message("  ", e$id, ": se suman ", sum(comp$votantes), " votantes del archivo complementario")
  }
  d$id_eleccion <- e$id
  crudo[[i]] <- d
}
crudo <- do.call(rbind, crudo)

# ---------------------------------------------------------------------------
# 4. Codigos CUT (chilemapas) y equivalencias de nombres
# ---------------------------------------------------------------------------

cut <- chilemapas::codigos_territoriales[, c("codigo_comuna", "nombre_comuna", "nombre_region")]
cut$k <- clave(cut$nombre_comuna)

equiv <- read.csv("data-raw/equivalencias_comunas.csv", stringsAsFactors = FALSE,
                  colClasses = "character")
crudo$k <- clave(crudo$comuna_servel)
crudo$k <- ifelse(crudo$k %in% equiv$clave_servel,
                  equiv$clave_cut[match(crudo$k, equiv$clave_servel)], crudo$k)

sin_cut <- sort(unique(crudo$k[!crudo$k %in% cut$k]))
if (length(sin_cut)) {
  print(unique(crudo[crudo$k %in% sin_cut, c("comuna_servel", "k")]))
  stop("Hay ", length(sin_cut), " nombres de comuna sin codigo CUT. Agregarlos a data-raw/equivalencias_comunas.csv")
}
crudo$cut <- cut$codigo_comuna[match(crudo$k, cut$k)]

# Limpieza 3: Antartica se suma a Cabo de Hornos
crudo$cut[crudo$cut == "12202"] <- "12201"

# suma que deja NA solo si todos los valores son NA (inscritos de 1989)
suma <- function(x) if (all(is.na(x))) NA_real_ else sum(x, na.rm = TRUE)

base <- crudo %>%
  group_by(id_eleccion, cut) %>%
  summarise(inscritos = suma(inscritos), votantes = suma(votantes),
            n_mesas = suma(n_mesas), .groups = "drop") %>%
  as.data.frame()

base <- merge(base, elec[, c("id", "fecha", "anio", "tipo", "regimen")],
              by.x = "id_eleccion", by.y = "id")
base$comuna <- cut$nombre_comuna[match(base$cut, cut$codigo_comuna)]
base$comuna[base$cut == "12201"] <- "Cabo de Hornos y Antartica"
base$region <- cut$nombre_region[match(base$cut, cut$codigo_comuna)]
base$participacion <- base$votantes / base$inscritos

base <- base[order(base$fecha, base$cut),
             c("id_eleccion", "fecha", "anio", "tipo", "regimen", "cut", "comuna", "region",
               "inscritos", "votantes", "participacion", "n_mesas")]
rownames(base) <- NULL

# Chequeos basicos
stopifnot(!any(duplicated(base[, c("id_eleccion", "cut")])))
# Limpieza 8: si los votantes superan a los inscritos, la tasa queda en NA
fuera <- which(base$votantes > base$inscritos)
if (length(fuera)) {
  message("Comunas con mas votantes que inscritos (participacion queda en NA):")
  print(base[fuera, c("id_eleccion", "comuna", "inscritos", "votantes")])
  base$participacion[fuera] <- NA
}

message("Filas: ", nrow(base), "; elecciones: ", length(unique(base$id_eleccion)),
        "; comunas por eleccion: ", paste(range(table(base$id_eleccion)), collapse = "-"))

dir.create("data", showWarnings = FALSE)
write.csv(base, "data/participacion_comunal.csv", row.names = FALSE, fileEncoding = "UTF-8")
saveRDS(base, "data/participacion_comunal.rds")
