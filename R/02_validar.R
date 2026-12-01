# 02_validar.R
# Chequeos de la base armada por R/01_construir_base.R
#   1. Totales nacionales por eleccion y numero de comunas.
#   2. Valores extremos de participacion.
#   3. Comparacion comuna a comuna con la base previa 2016-2021
#      (participacion_2016_2021_up.rds, armada en enero de 2022), si esta disponible.

source("R/00_config.R")
base <- readRDS("data/participacion_comunal.rds")
dir.create("output", showWarnings = FALSE)

# 1. Totales nacionales ------------------------------------------------------
# (1989 queda fuera porque no tiene inscritos por comuna)
tot <- aggregate(cbind(inscritos, votantes) ~ id_eleccion + fecha + tipo + regimen, data = base, FUN = sum)
tot$participacion <- round(100 * tot$votantes / tot$inscritos, 2)
tot$n_comunas <- as.vector(table(base$id_eleccion)[tot$id_eleccion])
tot <- tot[order(tot$fecha), ]
print.data.frame(tot, row.names = FALSE)
write.csv(tot, "output/totales_nacionales.csv", row.names = FALSE)

# 2. Extremos -------------------------------------------------------------------
# fuera de las primarias, donde la participacion baja es esperable
ext <- base[which(base$tipo != "primaria_presidencial" &
                  (base$participacion < 0.15 | base$participacion > 0.98)),
            c("id_eleccion", "comuna", "inscritos", "votantes", "participacion")]
cat("\nComunas con participacion bajo 15% o sobre 98% (sin primarias):", nrow(ext), "\n")
print.data.frame(ext[order(ext$participacion), ], row.names = FALSE)

# 3. Base previa 2016-2021 ------------------------------------------------------
previa_ruta <- file.path(DIR_CRUDOS, ARCHIVO_BASE_PREVIA)
if (file.exists(previa_ruta)) {
  p <- as.data.frame(readRDS(previa_ruta))
  clave <- function(x) gsub("[^A-Z]", "", gsub("\\(.*\\)", "", iconv(toupper(trimws(x)), "UTF-8", "ASCII//TRANSLIT")))
  cut <- chilemapas::codigos_territoriales
  equiv <- read.csv("data-raw/equivalencias_comunas.csv", colClasses = "character")
  k <- clave(p$GLOSA_ZONA)
  k <- ifelse(k %in% equiv$clave_servel, equiv$clave_cut[match(k, equiv$clave_servel)], k)
  k[k == "CABODEHORNOSYANTARTICA"] <- "CABODEHORNOS"
  p$cut <- cut$codigo_comuna[match(k, clave(cut$nombre_comuna))]
  if (any(is.na(p$cut))) print(p$GLOSA_ZONA[is.na(p$cut)])

  pares <- c("2016" = "2016_muni", "2017" = "2017_pres", "2020" = "2020_pleb",
             "2021" = "2021_muni", "2021_PRES_1V" = "2021_pres", "2021_PRES_2V" = "2021_p2v")
  comp <- list()
  for (col in names(pares)) {
    elector <- if (grepl("PRES", col)) paste0("ELECTORADOS_", col) else paste0("ELECTORES_", col)
    a <- data.frame(cut = p$cut, ins_previa = p[[elector]], vot_previa = p[[paste0("VOTOS_", col)]])
    b <- base[base$id_eleccion == pares[[col]], c("cut", "comuna", "inscritos", "votantes")]
    m <- merge(b, a, by = "cut")
    m$id_eleccion <- pares[[col]]
    comp[[col]] <- m
  }
  comp <- do.call(rbind, comp)
  comp$dif_ins <- comp$inscritos - comp$ins_previa
  comp$dif_vot <- comp$votantes - comp$vot_previa
  res <- do.call(rbind, lapply(split(comp, comp$id_eleccion), function(d) data.frame(
    id_eleccion = d$id_eleccion[1], comunas = nrow(d),
    inscritos_iguales = sum(d$dif_ins == 0), votantes_iguales = sum(d$dif_vot == 0),
    max_dif_votantes = max(abs(d$dif_vot)))))
  cat("\nComparacion con la base previa 2016-2021:\n")
  print.data.frame(res, row.names = FALSE)
  grandes <- comp[abs(comp$dif_vot) > 0.02 * comp$votantes,
                  c("id_eleccion", "comuna", "inscritos", "ins_previa", "votantes", "vot_previa")]
  cat("\nDiferencias de votantes sobre 2%:\n")
  print.data.frame(grandes, row.names = FALSE)
  write.csv(comp, "output/comparacion_base_previa.csv", row.names = FALSE)
}
