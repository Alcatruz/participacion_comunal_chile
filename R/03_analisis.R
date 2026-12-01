# 03_analisis.R
# Figuras y tablas del post a partir de data/participacion_comunal.rds
#
# Indicador socioeconomico: tasa de pobreza por ingresos comunal 2017,
# estimacion para areas pequenas (SAE) del Ministerio de Desarrollo Social y
# Familia, sobre Casen 2017. Archivo en data-raw/pobreza_sae_2017/.
# Las comunas se agrupan en quintiles de pobreza (Q1 = menos pobres,
# Q5 = mas pobres). La participacion de cada quintil es la suma de votantes
# sobre la suma de inscritos de sus comunas.

suppressPackageStartupMessages({
  library(dplyr)
  library(ggplot2)
})

base <- readRDS("data/participacion_comunal.rds")
base <- base[!is.na(base$participacion), ]   # fuera 1989, sin inscritos por comuna
base$fecha <- as.Date(base$fecha)
dir.create("output/figuras", recursive = TRUE, showWarnings = FALSE)

clave <- function(x) gsub("[^A-Z]", "", gsub("\\(.*\\)", "", iconv(toupper(trimws(x)), "UTF-8", "ASCII//TRANSLIT")))

# ---------------------------------------------------------------------------
# Pobreza comunal SAE 2017
# ---------------------------------------------------------------------------
f_pob <- list.files("data-raw/pobreza_sae_2017", pattern = "xlsx$", full.names = TRUE)
pob <- as.data.frame(readxl::read_excel(f_pob, sheet = "Ingresos 2017", skip = 2))
pob <- data.frame(comuna_sae = pob[["Nombre comuna"]],
                  pobreza = as.numeric(pob[["Porcentaje de personas en situación de pobreza por ingresos 2017"]]))
pob <- pob[!is.na(pob$comuna_sae) & !is.na(pob$pobreza), ]

cut <- chilemapas::codigos_territoriales
equiv <- read.csv("data-raw/equivalencias_comunas.csv", colClasses = "character")
k <- clave(pob$comuna_sae)
k <- ifelse(k %in% equiv$clave_servel, equiv$clave_cut[match(k, equiv$clave_servel)], k)
pob$cut <- cut$codigo_comuna[match(k, clave(cut$nombre_comuna))]
if (any(is.na(pob$cut))) stop("Comunas SAE sin codigo: ", paste(pob$comuna_sae[is.na(pob$cut)], collapse = ", "))
pob <- pob[pob$cut != "12202", ]   # Antartica va con Cabo de Hornos, como en la base
pob$quintil <- cut(rank(pob$pobreza, ties.method = "first"), 5, labels = paste0("Q", 1:5))
write.csv(pob[, c("cut", "pobreza", "quintil")], "data/pobreza_comunal_sae2017.csv", row.names = FALSE)

base <- merge(base, pob[, c("cut", "pobreza", "quintil")], by = "cut", all.x = TRUE)

# ---------------------------------------------------------------------------
# Tabla por eleccion
# ---------------------------------------------------------------------------
grupo <- function(tipo) ifelse(tipo == "municipal", "Municipal",
                        ifelse(tipo == "primaria_presidencial", "Primaria presidencial",
                               "Nacional (presidencial, parlamentaria, plebiscito)"))

tab <- base %>%
  group_by(id_eleccion, fecha, tipo, regimen) %>%
  summarise(
    # primero las medidas sobre la participacion comunal, antes de reemplazarla por la nacional
    r_pobreza = cor(pobreza, participacion, use = "complete.obs"),
    p90_p10 = 100 * (quantile(participacion, 0.9) - quantile(participacion, 0.1)),
    q1 = 100 * sum(votantes[quintil == "Q1"], na.rm = TRUE) / sum(inscritos[quintil == "Q1"], na.rm = TRUE),
    q5 = 100 * sum(votantes[quintil == "Q5"], na.rm = TRUE) / sum(inscritos[quintil == "Q5"], na.rm = TRUE),
    participacion = 100 * sum(votantes) / sum(inscritos),
    .groups = "drop") %>%
  mutate(brecha_q1_q5 = q1 - q5, grupo = grupo(tipo)) %>%
  arrange(fecha) %>%
  as.data.frame()
print.data.frame(transform(tab[, c("id_eleccion", "participacion", "q1", "q5", "brecha_q1_q5", "r_pobreza", "p90_p10")],
                           participacion = round(participacion, 1), q1 = round(q1, 1), q5 = round(q5, 1),
                           brecha_q1_q5 = round(brecha_q1_q5, 1), r_pobreza = round(r_pobreza, 2), p90_p10 = round(p90_p10, 1)),
                 row.names = FALSE)
write.csv(tab, "output/tabla_por_eleccion.csv", row.names = FALSE)

# ---------------------------------------------------------------------------
# Elementos comunes de los graficos
# ---------------------------------------------------------------------------
regimenes <- data.frame(
  ini = as.Date(c("1989-06-01", "2012-01-31", "2022-03-01")),
  fin = as.Date(c("2012-01-31", "2022-03-01", "2026-06-01")),
  etiqueta = c("Inscripción voluntaria,\nvoto obligatorio\n(tasa sobre inscritos)",
               "Inscripción automática,\nvoto voluntario", "Voto\nobligatorio"),
  relleno = c("a", "b", "a"))
colores <- c("Nacional (presidencial, parlamentaria, plebiscito)" = "#1f4e79",
             "Municipal" = "#c0504d", "Primaria presidencial" = "#8c8c8c")
fondo <- list(
  geom_rect(data = regimenes, aes(xmin = ini, xmax = fin, ymin = -Inf, ymax = Inf, fill = relleno),
            inherit.aes = FALSE, alpha = 0.25, show.legend = FALSE),
  scale_fill_manual(values = c(a = "grey85", b = "white")),
  scale_color_manual(values = colores, name = NULL),
  scale_x_date(breaks = as.Date(paste0(seq(1990, 2026, 4), "-01-01")), date_labels = "%Y"),
  theme_minimal(base_size = 13),
  theme(legend.position = "bottom", panel.grid.minor = element_blank()))

guardar <- function(p, nombre, alto = 6) ggsave(file.path("output/figuras", nombre), p, width = 10, height = alto, dpi = 160, bg = "white")

# ---------------------------------------------------------------------------
# Figura 1. Participacion nacional 1992-2025
# ---------------------------------------------------------------------------
p1 <- ggplot(tab, aes(fecha, participacion, color = grupo)) +
  fondo +
  geom_line(data = tab[tab$grupo != "Primaria presidencial", ], aes(group = 1), color = "grey50", linewidth = 0.4) +
  geom_point(size = 2.6) +
  geom_text(data = regimenes, aes(x = ini + (fin - ini) / 2, y = 2, label = etiqueta),
            inherit.aes = FALSE, size = 3.2, vjust = 0, color = "grey30") +
  scale_y_continuous(limits = c(0, 102), breaks = seq(0, 100, 20)) +
  labs(x = NULL, y = "Participación (%)",
       title = "Participación electoral en Chile, 1992–2025",
       caption = "Fuente: Servel. Votantes sobre inscritos en Chile. 1989 no tiene inscritos por comuna.")
guardar(p1, "fig1_serie_nacional.png")

# ---------------------------------------------------------------------------
# Figura 2. Brecha entre comunas menos pobres (Q1) y mas pobres (Q5)
# ---------------------------------------------------------------------------
p2 <- ggplot(tab, aes(fecha, brecha_q1_q5, color = grupo)) +
  fondo +
  geom_hline(yintercept = 0, color = "grey40") +
  geom_point(size = 2.6) +
  geom_text(data = regimenes, aes(x = ini + (fin - ini) / 2, y = max(tab$brecha_q1_q5) + 4, label = etiqueta),
            inherit.aes = FALSE, size = 3.2, vjust = 1, color = "grey30") +
  labs(x = NULL, y = "Puntos porcentuales",
       title = "Brecha de participación entre las comunas menos pobres y las más pobres",
       subtitle = "Participación del quintil de comunas con menor pobreza menos la del quintil con mayor pobreza",
       caption = "Fuente: Servel y estimación comunal de pobreza por ingresos 2017 (SAE, Ministerio de Desarrollo Social y Familia).")
guardar(p2, "fig2_brecha_quintiles.png")

# ---------------------------------------------------------------------------
# Figura 3. Participacion por quintil de pobreza en elecciones seleccionadas
# ---------------------------------------------------------------------------
sel <- c("2009_pres" = "Presidencial 2009", "2017_pres" = "Presidencial 2017", "2021_p2v" = "2ª vuelta 2021",
         "2016_muni" = "Municipal 2016", "2024_muni" = "Municipal 2024", "2025_pres" = "Presidencial 2025",
         "2025_prim" = "Primaria 2025")
q <- base[base$id_eleccion %in% names(sel) & !is.na(base$quintil), ] %>%
  group_by(id_eleccion, quintil) %>%
  summarise(participacion = 100 * sum(votantes) / sum(inscritos), .groups = "drop") %>%
  mutate(eleccion = factor(sel[id_eleccion], levels = sel))
p3 <- ggplot(q, aes(quintil, participacion, group = eleccion, color = eleccion)) +
  geom_line(linewidth = 0.8) + geom_point(size = 2.4) +
  scale_y_continuous(limits = c(0, 100)) +
  scale_color_brewer(palette = "Dark2", name = NULL) +
  labs(x = "Quintil de pobreza comunal (Q1 = menos pobres, Q5 = más pobres)", y = "Participación (%)",
       title = "Participación por quintil de pobreza comunal",
       caption = "Fuente: Servel y SAE 2017. En 2009 la tasa es sobre inscritos.") +
  theme_minimal(base_size = 13) + theme(legend.position = "right", panel.grid.minor = element_blank())
guardar(p3, "fig3_quintiles_seleccion.png")

# ---------------------------------------------------------------------------
# Figura 4. Dos geografias: municipal contra presidencial, comuna por comuna
# ---------------------------------------------------------------------------
par_elec <- function(muni, pres, etiqueta) {
  a <- base[base$id_eleccion == muni, c("cut", "comuna", "participacion", "inscritos", "quintil")]
  b <- base[base$id_eleccion == pres, c("cut", "participacion")]
  m <- merge(a, b, by = "cut", suffixes = c("_muni", "_pres"))
  m$panel <- etiqueta
  m
}
paneles <- c("Voto voluntario: municipal 2021 y presidencial 2021",
             "Voto obligatorio: municipal 2024 y presidencial 2025")
dg <- rbind(par_elec("2021_muni", "2021_pres", paneles[1]),
            par_elec("2024_muni", "2025_pres", paneles[2]))
dg$panel <- factor(dg$panel, levels = paneles)
p4 <- ggplot(dg, aes(100 * participacion_pres, 100 * participacion_muni, color = quintil)) +
  geom_abline(intercept = 0, slope = 1, color = "grey50", linetype = 2) +
  geom_point(aes(size = inscritos), alpha = 0.7) +
  facet_wrap(~panel) +
  scale_size_area(max_size = 6, guide = "none") +
  scale_color_manual(values = c(Q1 = "#2166ac", Q2 = "#67a9cf", Q3 = "#8c8c8c", Q4 = "#ef8a62", Q5 = "#b2182b"),
                     name = "Quintil de\npobreza", na.translate = FALSE) +
  coord_equal(xlim = c(10, 100), ylim = c(10, 100)) +
  labs(x = "Participación presidencial primera vuelta (%)", y = "Participación municipal (%)",
       title = "La elección local y la nacional, comuna por comuna",
       caption = "Fuente: Servel y SAE 2017. Tamaño del punto proporcional a los inscritos.") +
  theme_minimal(base_size = 13) + theme(panel.grid.minor = element_blank())
guardar(p4, "fig4_dos_geografias.png", alto = 5.8)

# ---------------------------------------------------------------------------
# Figura 5. Dispersion entre comunas (percentil 90 menos percentil 10)
# ---------------------------------------------------------------------------
p5 <- ggplot(tab, aes(fecha, p90_p10, color = grupo)) +
  fondo +
  geom_point(size = 2.6) +
  scale_y_continuous(limits = c(0, NA)) +
  labs(x = NULL, y = "Puntos porcentuales",
       title = "Distancia entre comunas de alta y baja participación",
       subtitle = "Percentil 90 menos percentil 10 de la participación comunal",
       caption = "Fuente: Servel.")
guardar(p5, "fig5_dispersion.png")

# Comunas de mayor y menor participacion por eleccion seleccionada
extremos <- base[base$id_eleccion %in% c("2016_muni", "2017_pres", "2021_muni", "2021_pres", "2024_muni", "2025_pres", "2025_prim"), ] %>%
  group_by(id_eleccion) %>%
  arrange(desc(participacion)) %>%
  summarise(mas_alta = paste(head(sprintf("%s %.0f", comuna, 100 * participacion), 5), collapse = "; "),
            mas_baja = paste(rev(tail(sprintf("%s %.0f", comuna, 100 * participacion), 5)), collapse = "; "),
            .groups = "drop") %>%
  as.data.frame()
print.data.frame(extremos, row.names = FALSE)
write.csv(extremos, "output/comunas_extremas.csv", row.names = FALSE)
