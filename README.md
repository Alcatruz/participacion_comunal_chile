# Participación electoral comunal en Chile, 1989–2025

Base de datos de participación electoral por comuna para 35 elecciones de alcance nacional, desde la presidencial de 1989 hasta la segunda vuelta presidencial de 2025. Cada fila es una comuna en una elección, con inscritos, votantes y tasa de participación.

**Mapa interactivo:** https://alcatruz.github.io/participacion_comunal_chile/ · **Post:** [post/participacion_comunal.md](post/participacion_comunal.md)

![Participación electoral en Chile, 1992–2025](output/figuras/fig1_serie_nacional.png)

La participación se mantuvo entre 86% y 91% de los inscritos hasta 2010, cayó a 43% con el voto voluntario en 2012 (34,9% en la municipal de 2016) y volvió a cerca de 85% con el voto obligatorio desde 2022. Antes de 2012 la tasa es sobre inscritos y después sobre el padrón completo, así que los dos tramos no se comparan directamente. La figura la genera `R/03_analisis.R`.

La base cubre tres regímenes electorales:

| Período | Inscripción | Voto | Denominador de la tasa |
|---|---|---|---|
| 1989–2010 | voluntaria | obligatorio | inscritos |
| 2012–2021 | automática | voluntario | padrón completo |
| 2022–2025 | automática | obligatorio | padrón completo |

Las primarias presidenciales (2013, 2017, 2021 y 2025) son siempre voluntarias, también en 2025.

## Archivos

```
correr_todo.R                        corre el flujo completo
data/participacion_comunal.csv       base final (también en .rds)
data/pobreza_comunal_sae2017.csv     pobreza por ingresos comunal 2017 y quintil, usada en el análisis
data-raw/elecciones.csv              listado de elecciones, fechas, régimen y origen de cada archivo
data-raw/equivalencias_comunas.csv   nombres del Servel que no calzan con el nombre oficial
data-raw/manifiesto_crudos.csv       cada archivo crudo con su tamaño, SHA-256 y URL de origen
R/00_config.R                        dónde están los crudos y la caché
R/00_descargar.R                     completa la carpeta de crudos y la verifica
R/01_construir_base.R                arma la base
R/02_validar.R                       chequeos contra totales nacionales y contra la base 2016–2021
R/03_analisis.R                      figuras y tablas del post
R/04_web.R                           datos y polígonos del mapa interactivo
output/                              totales nacionales, tablas y figuras
post/participacion_comunal.md        post con el análisis
docs/                                mapa interactivo (GitHub Pages)
```

## Variables

| Variable | Descripción |
|---|---|
| `id_eleccion` | identificador de la elección (ver `data-raw/elecciones.csv`) |
| `fecha`, `anio` | fecha de la elección |
| `tipo` | municipal, parlamentaria, presidencial_1v, presidencial_2v, primaria_presidencial, plebiscito, consejo_constitucional |
| `regimen` | combinación de inscripción y voto vigente en esa elección |
| `cut` | código único territorial de la comuna (vigente desde 2018) |
| `comuna`, `region` | nombres oficiales |
| `inscritos` | electores habilitados en la comuna |
| `votantes` | votos emitidos (válidos, nulos y blancos) |
| `participacion` | `votantes / inscritos` |
| `n_mesas` | mesas receptoras de sufragio |

## Fuentes

Todo sale del Servicio Electoral (Servel).

- **1989–2010.** Sitio histórico de resultados (`historial.servel.cl/SitioHistorico`). Por elección se leen las páginas de mesas e inscritos por comuna y de votos emitidos por comuna, una por circunscripción senatoria (201 a 219).
- **2012–2025.** Archivos "Datos de elección" que el Servel enlaza desde los tableros de su página de resultados históricos (`servel.cl/biblioteca-de-documentos/resultados-electorales-historicos/`). Cada archivo trae una hoja con inscritos y votantes por mesa, que se suma por comuna.

Para el análisis se usa además la estimación comunal de pobreza por ingresos 2017 (SAE) del Ministerio de Desarrollo Social y Familia, publicada en el Observatorio Social.

## Decisiones de limpieza

Están documentadas en el encabezado de `R/01_construir_base.R`. En corto:

1. Solo votación en Chile; se excluyen las mesas del extranjero (desde 2017).
2. Votantes son votos emitidos, incluidos nulos y blancos.
3. Antártica se suma a Cabo de Hornos en todas las elecciones.
4. Las comunas creadas después de 1989 aparecen desde su primera elección (334 comunas en 1992–1993, 341 en 1996–2001, 345 desde 2004).
5. 1989 no tiene inscritos por comuna en el Servel; trae votantes, pero inscritos y participación quedan en NA.
6. Antes de 2012 el denominador son los inscritos, no el padrón completo, así que esas tasas no se comparan directamente con las posteriores.
7. En el Consejo Constitucional 2023 se suman los votantes de la papeleta de pueblos indígenas, que el archivo general no cuenta.
8. Si los votantes superan a los inscritos, la participación queda en NA. Pasa una vez, Alto Biobío en 2023.

## Validación

`R/02_validar.R` compara los totales nacionales y, comuna a comuna, la base previa 2016–2021. Los totales calzan con las cifras del Servel (por ejemplo, 85,89% en la primera vuelta de 2025). Contra la base previa la diferencia mediana es de 0 a 11 votos por comuna; las diferencias grandes corresponden a dos errores de la base previa (Puerto Octay en el plebiscito de 2020 y el intercambio de Llaillay y Llanquihue en 2016).

## Reproducir

Desde la carpeta del repositorio:

```
Rscript correr_todo.R
```

Corre en orden `R/00_descargar.R`, `01_construir_base.R`, `02_validar.R`, `03_analisis.R` y `04_web.R`, y guarda las versiones de R y de los paquetes en `output/sessionInfo.txt`.

**Datos crudos.** No están en el repositorio. Viven en una carpeta aparte, `participacion_comunal_chile_datos`, que en el equipo del autor está en Google Drive (`G:\Mi unidad\participacion_comunal_chile_datos`). Tiene cuatro partes:

```
servel_2012_2025/      21 archivos .rar y .zip del Servel (2023_cc trae además la papeleta indígena)
historico_1989_2009/   570 páginas del sitio histórico, 38 por elección
pobreza_sae_2017/      planilla de pobreza comunal 2017
base_previa/           base 2016–2021 armada en 2022, solo para la validación (no se descarga)
```

`R/00_config.R` busca esa carpeta en la variable de entorno `PARTICIPACION_CRUDOS`, después en Google Drive (`G:/Mi unidad` o `G:/My Drive`) y por último en `data-raw/crudos/`. Para usar otra ubicación basta con agregar una línea a `~/.Renviron`, por ejemplo `PARTICIPACION_CRUDOS=D:/datos/participacion_comunal_chile_datos`.

Si la carpeta no existe o le faltan archivos, `R/00_descargar.R` los baja de las fuentes originales (unos 650 MB) y compara cada uno con `data-raw/manifiesto_crudos.csv`. Si el Servel cambió algún archivo, el script avisa cuál.

Los `.rar` y `.zip` se descomprimen una sola vez en una caché local, fuera de Drive y de OneDrive (`%LOCALAPPDATA%\R\cache\R\participacion_comunal_chile`, unos 1,3 GB). Se puede borrar; se vuelve a crear sola.

Requiere R 4.x con `dplyr`, `rvest`, `readxl`, `curl`, `digest`, `chilemapas`, `ggplot2`, `sf`, `rmapshaper` y `jsonlite`, y `tar.exe` de Windows (bsdtar) para descomprimir los `.rar`. En otro sistema sirve `bsdtar` de libarchive.
