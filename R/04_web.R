# 04_web.R
# Prepara los archivos del mapa interactivo (docs/, publicado con GitHub Pages):
#   docs/data/comunas.geojson   poligonos comunales simplificados (chilemapas)
#   docs/data/participacion.json participacion por comuna y eleccion
#
# 1989 queda fuera del mapa porque no tiene inscritos por comuna.

suppressPackageStartupMessages({
  library(sf)
  library(dplyr)
})

base <- readRDS("data/participacion_comunal.rds")
elec <- read.csv("data-raw/elecciones.csv", stringsAsFactors = FALSE)
elec <- elec[elec$id != "1989_pres", ]
dir.create("docs/data", recursive = TRUE, showWarnings = FALSE)

clave <- function(x) gsub("[^A-Z]", "", gsub("\\(.*\\)", "", iconv(toupper(trimws(x)), "UTF-8", "ASCII//TRANSLIT")))

# ---------------------------------------------------------------------------
# Poligonos
# ---------------------------------------------------------------------------
m <- st_as_sf(chilemapas::mapa_comunas)
if (is.na(st_crs(m))) st_crs(m) <- 4326
m$cut <- ifelse(m$codigo_comuna == "12202", "12201", m$codigo_comuna)  # Antartica con Cabo de Hornos
m <- m %>% group_by(cut) %>% summarise(.groups = "drop")
m <- rmapshaper::ms_simplify(m, keep = 0.15, keep_shapes = TRUE)
m <- st_transform(m, 4326)
f_geo <- "docs/data/comunas.geojson"
if (file.exists(f_geo)) file.remove(f_geo)
st_write(m, f_geo, layer_options = c("COORDINATE_PRECISION=4", "RFC7946=YES"), quiet = TRUE)
message("comunas.geojson: ", nrow(m), " poligonos, ", round(file.size(f_geo) / 2^20, 2), " MB")

# ---------------------------------------------------------------------------
# Nombres con tildes y pobreza (planilla SAE 2017)
# ---------------------------------------------------------------------------
f_pob <- list.files("data-raw/pobreza_sae_2017", pattern = "xlsx$", full.names = TRUE)
pob <- as.data.frame(readxl::read_excel(f_pob, sheet = "Ingresos 2017", skip = 2))
pob <- data.frame(nombre = pob[["Nombre comuna"]], region = pob[["Región"]],
                  pobreza = as.numeric(pob[["Porcentaje de personas en situación de pobreza por ingresos 2017"]]))
pob <- pob[!is.na(pob$nombre) & !is.na(pob$pobreza), ]
cut <- chilemapas::codigos_territoriales
equiv <- read.csv("data-raw/equivalencias_comunas.csv", colClasses = "character")
k <- clave(pob$nombre)
k <- ifelse(k %in% equiv$clave_servel, equiv$clave_cut[match(k, equiv$clave_servel)], k)
pob$cut <- cut$codigo_comuna[match(k, clave(cut$nombre_comuna))]
q <- read.csv("data/pobreza_comunal_sae2017.csv", colClasses = c(cut = "character"))
pob$quintil <- q$quintil[match(pob$cut, q$cut)]

comunas <- unique(base[, c("cut", "comuna", "region")])
comunas$nombre <- pob$nombre[match(comunas$cut, pob$cut)]
comunas$nombre[is.na(comunas$nombre)] <- comunas$comuna[is.na(comunas$nombre)]
comunas$nombre[comunas$cut == "12201"] <- "Cabo de Hornos y Antártica"
comunas$region_t <- pob$region[match(comunas$cut, pob$cut)]
comunas$pobreza <- round(100 * pob$pobreza[match(comunas$cut, pob$cut)], 1)
comunas$quintil <- pob$quintil[match(comunas$cut, pob$cut)]

# ---------------------------------------------------------------------------
# Elecciones y datos
# ---------------------------------------------------------------------------
etiqueta <- function(tipo, fecha) {
  a <- substr(fecha, 1, 4)
  switch(tipo,
         municipal = paste("Municipal", a),
         parlamentaria = paste("Parlamentaria", a),
         presidencial_1v = paste0("Presidencial ", a, ", 1ª vuelta"),
         presidencial_2v = paste0("Presidencial ", a, ", 2ª vuelta"),
         primaria_presidencial = paste("Primaria presidencial", a),
         plebiscito = paste("Plebiscito", a),
         consejo_constitucional = paste("Consejo Constitucional", a))
}
regimen_t <- c(inscripcion_voluntaria_voto_obligatorio = "Inscripción voluntaria y voto obligatorio (tasa sobre inscritos)",
               inscripcion_automatica_voto_voluntario = "Inscripción automática y voto voluntario",
               inscripcion_automatica_voto_obligatorio = "Inscripción automática y voto obligatorio")

b <- base[base$id_eleccion %in% elec$id, ]
nac <- b[!is.na(b$participacion), ] %>% group_by(id_eleccion) %>%
  summarise(nac = round(100 * sum(votantes) / sum(inscritos), 2), .groups = "drop")

lista_elec <- lapply(seq_len(nrow(elec)), function(i) {
  e <- elec[i, ]
  et <- etiqueta(e$tipo, e$fecha)
  if (e$id == "1993_pres") et <- "Presidencial 1993"
  list(id = e$id, fecha = e$fecha, tipo = e$tipo, etiqueta = et,
       regimen = unname(regimen_t[e$regimen]), nac = nac$nac[nac$id_eleccion == e$id])
})

datos <- lapply(split(b, b$id_eleccion), function(d) {
  setNames(lapply(seq_len(nrow(d)), function(j)
    c(if (is.na(d$participacion[j])) NA else round(100 * d$participacion[j], 2), d$inscritos[j], d$votantes[j])),
    d$cut)
})

lista_com <- setNames(lapply(seq_len(nrow(comunas)), function(i)
  list(n = comunas$nombre[i], r = comunas$region_t[i], p = comunas$pobreza[i], q = comunas$quintil[i])),
  comunas$cut)

salida <- list(elecciones = lista_elec, comunas = lista_com, datos = datos)
jsonlite::write_json(salida, "docs/data/participacion.json", auto_unbox = TRUE, na = "null", digits = NA)
message("participacion.json: ", round(file.size("docs/data/participacion.json") / 2^10), " KB")
