# Votar por elección, votar por obligación. Participación comunal en Chile entre 1992 y 2025

En la elección municipal de 2016 votó el 34,9% del padrón. En la presidencial de 2025 votó el 85,9%. Entre una y otra Chile cambió las reglas por segunda vez en una década. En 2012 había pasado de la inscripción voluntaria con voto obligatorio a la inscripción automática con voto voluntario, y en 2022 volvió al voto obligatorio, ahora con el padrón completo.

¿Quiénes dejaron de votar cuando votar fue opcional? ¿Y qué pasó con esa diferencia cuando dejó de serlo? Para responderlo se armó una base con la participación de cada comuna en 35 elecciones de alcance nacional, desde 1989 hasta la segunda vuelta presidencial de diciembre de 2025.

La base, los scripts y las decisiones de limpieza están en este mismo repositorio. Todo sale del Servicio Electoral (Servel).

## La serie larga

![Participación electoral 1992-2025](../output/figuras/fig1_serie_nacional.png)

Entre 1992 y 2010 la participación se movió entre 86% y 91% de los inscritos. Esa cifra engaña, porque el filtro estaba antes, en la inscripción. Quien no se inscribía no aparecía en el denominador, y el padrón de esos años rondaba los 8 millones de personas, contra más de 13 millones de habilitados en 2012.

Con la inscripción automática y el voto voluntario la participación cayó a 43,2% en la municipal de 2012 y tocó su mínimo en la municipal de 2016, con 34,9%. Las elecciones nacionales se ubicaron algo más arriba, entre 42% y 51%, y la segunda vuelta de 2021 fue la más alta del período, con 55,7%. El plebiscito de salida de 2022, ya con voto obligatorio, llegó a 86,0%, y desde entonces todas las elecciones generales quedaron entre 84,9% y 85,9%.

Las primarias presidenciales siguieron siendo voluntarias. Su participación fue de 22,6% en 2013, 13,4% en 2017, 21,4% en 2021 y 9,2% en 2025.

## Dos geografías bajo voto voluntario

Con voto voluntario, la comuna que más votaba en una elección municipal no era la que más votaba en una presidencial. En la municipal de 2016 las cifras más altas estuvieron en comunas rurales y pequeñas como Treguaco, Vichuquén y Cobquecura, todas sobre 75%, y las más bajas en comunas populares de Santiago como La Granja y La Pintana, con 21%. La presidencial de 2017 tuvo otro orden. Arriba quedaron Vitacura (69%), Lo Barnechea y Las Condes, y abajo comunas del altiplano y del extremo austral como Ollagüe, Huara, Colchane y Timaukel.

![Participación municipal y presidencial por comuna](../output/figuras/fig4_dos_geografias.png)

La figura lo muestra comuna por comuna. Con voto voluntario, la correlación entre la participación municipal de 2021 y la presidencial del mismo año fue de 0,25 (y de 0,12 entre la municipal de 2016 y la presidencial de 2017). Entre la municipal de 2024 y la presidencial de 2025 sube a 0,94, y los puntos se ordenan sobre la diagonal. Probablemente la elección local movilizaba a un electorado y la nacional a otro. El voto obligatorio los juntó.

## La brecha socioeconómica

Para ordenar las comunas por nivel socioeconómico se usó la tasa de pobreza por ingresos comunal de 2017, la estimación para áreas pequeñas que publica el Ministerio de Desarrollo Social y Familia sobre la Casen. Las comunas se dividieron en cinco quintiles. Q1 reúne a las menos pobres y Q5 a las más pobres. La figura siguiente muestra la diferencia de participación entre ambos extremos en cada elección.

![Brecha entre quintiles de pobreza](../output/figuras/fig2_brecha_quintiles.png)

Hay tres patrones.

Primero, antes de 2012 la brecha entre quintiles fue pequeña, siempre menor a 5 puntos. Como la tasa se calcula sobre inscritos, ese número no dice nada sobre quién se inscribía, que es donde probablemente estaba la desigualdad de esos años.

Segundo, durante el voto voluntario la brecha cambió de signo según el tipo de elección. En las municipales de 2012 y 2016 las comunas más pobres votaron entre 17 y 19 puntos más que las menos pobres. Esto se explica porque el quintil más pobre está compuesto sobre todo por comunas rurales, donde la elección local moviliza mucho. En las elecciones nacionales la brecha fue creciendo en favor de las comunas menos pobres. En 2013 estaba cerca de cero, en la presidencial de 2017 llegó a 4,3 puntos, en el plebiscito de 2020 a 18,7 y en la primera vuelta de 2021 a 8,1.

Tercero, con voto obligatorio la brecha desaparece y se invierte levemente. En la municipal de 2024 y en las dos vueltas de 2025 las comunas más pobres votaron entre 3 y 4 puntos más que las menos pobres. El caso de Vitacura y La Pintana lo resume. En la primera vuelta de 2021 Vitacura votó 69,3% y La Pintana 40,4%. Cuatro años después Vitacura votó 80,5% y La Pintana 87,6%.

![Participación por quintil de pobreza](../output/figuras/fig3_quintiles_seleccion.png)

## Lo que queda con voto obligatorio

El voto obligatorio no dejó a todas las comunas en el mismo nivel. La distancia entre el percentil 90 y el percentil 10 de la participación comunal sigue entre 15 y 20 puntos.

![Dispersión de la participación comunal](../output/figuras/fig5_dispersion.png)

Las comunas con menor participación en la presidencial de 2025 fueron Timaukel (33%), Primavera (41%), General Lagos (47%), O'Higgins y Futaleufú (58%). Son comunas pequeñas y aisladas del altiplano, la Patagonia y Tierra del Fuego. Entre las comunas con más de 50.000 inscritos la más baja es Santiago, con 65,6%, seguida por Providencia e Independencia. Una hipótesis razonable es que, con voto obligatorio, la abstención que queda mide sobre todo la calidad del domicilio electoral, es decir, personas inscritas en una comuna donde ya no viven, más que falta de interés. Los datos de este post no alcanzan para probarlo.

## Las primarias de 2025

La primaria presidencial de junio de 2025 fue la única elección voluntaria del período de voto obligatorio. La participación fue de 9,2%, con 11,0% en las comunas menos pobres y 4,8% en las más pobres. Las comunas con más participación fueron Ñuñoa (19%), La Reina, Providencia y Pedro Aguirre Cerda. Vitacura quedó en 7,3%. Esa primaria fue solo de la coalición de gobierno, así que el gradiente refleja sobre todo dónde vive su electorado más activo, y no sirve para medir la brecha de clase. Aun así sugiere que, cuando el voto vuelve a ser opcional, la participación se concentra otra vez en pocas comunas.

## Notas sobre los datos

- **Fuentes.** Para 1989 a 2010 se usó el sitio histórico de resultados del Servel, que publica inscritos y votos emitidos por comuna. Para 2012 a 2025 se usaron los archivos de datos que el Servel enlaza desde sus tableros de resultados, con inscritos y votantes por mesa.
- **Votantes.** Son votos emitidos, incluidos nulos y blancos. Se excluye la votación en el extranjero.
- **1989.** El Servel no publica inscritos por comuna para esa elección, así que la base trae sus votantes pero no su tasa.
- **Consejo Constitucional 2023.** Hubo una papeleta general y otra de pueblos indígenas. El archivo general cuenta solo a quienes votaron en la papeleta general, así que se sumaron los votantes de la indígena. En Alto Biobío la suma supera a los inscritos (5.881 votantes sobre 5.467 inscritos) y la tasa de esa comuna queda en blanco.
- **Antártica.** Se suma a Cabo de Hornos en todas las elecciones.
- **Comunas nuevas.** Las creadas después de 1989 entran desde su primera elección. Son 334 comunas en 1992 y 1993, 341 entre 1996 y 2001 y 345 desde 2004.
- **Base previa 2016-2021.** La comparación con ella mostró dos errores. Puerto Octay tenía 8.567 votantes en el plebiscito de 2020 cuando fueron 3.591, y Llaillay y Llanquihue tenían los votos de 2016 intercambiados. En el resto de las comunas la diferencia mediana es de 0 a 11 votos.

Hay una extensión pendiente. Para comparar la participación anterior a 2012 con la posterior hace falta un denominador común, como la población en edad de votar de cada comuna. Con ese dato se podría medir también la desigualdad que antes quedaba oculta en la inscripción.
