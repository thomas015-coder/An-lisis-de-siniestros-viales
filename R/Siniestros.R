library(DBI)
library(RMariaDB)
library(broom)
library(tidyverse)
library(dplyr)
library(forcats)

#Comentar la linea si el .Renviron lo lee por defecto el editor
readRenviron("R/.Renviron")

con <- dbConnect(
  RMariaDB::MariaDB(),
  host     = "localhost",
  port     = 3306,
  user     = "estudiante",
  password = Sys.getenv("MYSQL_CLAVE"),
  dbname   = "analisis_siniestros_viales"
)

datos1 <- dbGetQuery(con, "
  SELECT
    va.marca_vehiculo AS MARCA_VEHICULO,
    va.modelo_vehiculo AS MODELO_VEHICULO,
    cv.nombre_clase AS TIPO_VEHICULO,
    va.edad_vehiculo AS EDAD_VEHICULO,
    va.fecha_accidente AS FECHA_ACCIDENTE,
    va.gravedad_accidente AS GRAVEDAD_ACCIDENTE,
    l.departamento AS DEPARTAMENTO_ACCIDENTE,
    l.municipio AS MUNICIPIO_ACCIDENTE
  FROM vehiculo_accidente va
  JOIN clase_vehiculo cv ON va.id_tipo = cv.id_clase
  JOIN lugar l ON va.id_lugar = l.id_lugar
")

datos <- dbGetQuery(con, "
  SELECT
    pa.*,
    l.departamento,
    l.municipio,
    cv.nombre_clase
  FROM parque_automotor pa
  JOIN lugar l ON pa.id_lugar = l.id_lugar
  JOIN clase_vehiculo cv ON pa.id_clase = cv.id_clase
")

# Verificar que datos cualitativos tienen categorias repetidas o datos Faltantes
summary(datos1$MARCA_VEHICULO)
unique(datos1$TIPO_VEHICULO)

#Se verifica que marcas y Tipo vehiculo, tienen muchas categorias con pocos registros
#se agrupara en otra cotegoria especifica.

table(datos1$MARCA_VEHICULO)
table(datos1$TIPO_VEHICULO)

datos1 <- datos1 |> filter(MARCA_VEHICULO != "SIN MARCA")

datos1 <- datos1 |>  add_count(TIPO_VEHICULO) |>
    mutate(
      TIPO_VEHICULO = if_else( n < 5000, "OTROS TIPOS", TIPO_VEHICULO)
    ) |> select(-n)


#Fusionar maracas repetidas, AUTECO
datos1 <- datos1 |> add_count(MARCA_VEHICULO) |>
    mutate(
      MARCA_VEHICULO = if_else( grepl("AUTECO", MARCA_VEHICULO, ignore.case = TRUE) , "AUTECO", MARCA_VEHICULO)
    ) |> add_count(MARCA_VEHICULO) |>
    mutate(
      MARCA_VEHICULO = if_else( n < 1000, "OTRAS MARCAS", MARCA_VEHICULO)
    ) |> select(-n)

#Normalización de fechas, modelo y edad del vehículo
datos1 <- datos1 |>
  mutate(
    FECHA_ACCIDENTE = as.Date(FECHA_ACCIDENTE),
    ANIO = as.integer(format(FECHA_ACCIDENTE, "%Y")),
    MODELO_VEHICULO = as.integer(MODELO_VEHICULO),
    MODELO_VEHICULO = case_when(
      MODELO_VEHICULO >= 0 & MODELO_VEHICULO <= 26 ~ 2000L + MODELO_VEHICULO,
      MODELO_VEHICULO >= 27 & MODELO_VEHICULO <= 99 ~ 1900L + MODELO_VEHICULO,
      TRUE ~ MODELO_VEHICULO
    ),
    EDAD_VEHICULO = as.integer(EDAD_VEHICULO)
  )

# Hay vehiculos que no concuerda la edad estipulada
todas_cumplen <- all((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) == datos1$ANIO, na.rm = TRUE)
print(todas_cumplen)

filas_error <- which((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) != datos1$ANIO)
print(length(filas_error))

datos1 <- datos1 |> mutate( EDAD_VEHICULO = ANIO + 1 - MODELO_VEHICULO)

#Edad en valor absoluto
datos1 <- datos1 |> mutate(EDAD_VEHICULO = abs(EDAD_VEHICULO))

fil_error <- which((datos1$EDAD_VEHICULO < 0))
print(fil_error)
dim(datos1)


# Test de hipótesis para las diferentes variables 
# TIPO_VEHICULO
tabla_tipo <- table(datos1$TIPO_VEHICULO, datos1$GRAVEDAD_ACCIDENTE)
chisq.test(tabla_tipo)$expected

chi_tipo <- chisq.test(tabla_tipo)
print(chi_tipo)

# MARCA_VEHICULO vs GRAVEDAD_ACCIDENTE
tabla_marca <- table(datos1$MARCA_VEHICULO, datos1$GRAVEDAD_ACCIDENTE)

# Verificar supuesto: todas las frecuencias esperadas deben ser >= 5
min_esperada_marca <- min(chisq.test(tabla_marca)$expected)
print(paste("Frecuencia esperada mínima:", round(min_esperada_marca, 2)))

chi_marca <- chisq.test(tabla_marca)
print(chi_marca)

# Antiguedad del vehiculo 
# se hace una gráfica para ver la no normalidad de los datos en antiguedad

wilcox_antig <- wilcox.test(EDAD_VEHICULO ~ GRAVEDAD_ACCIDENTE, data = datos1)
print(wilcox_antig)

datos1 |>
  group_by(GRAVEDAD_ACCIDENTE) |>
  summarise(
    n = n(),
    mediana_antig = median(EDAD_VEHICULO, na.rm = TRUE),
    iqr_antig = IQR(EDAD_VEHICULO, na.rm = TRUE)
  )

# Cantidad de vehiculos inscritos y Siniestros

acc_dept <- datos1 |>
  count(DEPARTAMENTO_ACCIDENTE, name = "n_accidentes")

parque_dept <- datos |>
  group_by(departamento) |>
  summarise(vehiculos_inscritos = sum(cantidad, na.rm = TRUE), .groups = "drop")

df_dept <- inner_join(
  acc_dept,
  parque_dept,
  by = c("DEPARTAMENTO_ACCIDENTE" = "departamento")
)

cor_spearman <- cor.test(
  df_dept$n_accidentes,
  df_dept$vehiculos_inscritos,
  method = "spearman",
  exact = FALSE
)

print(cor_spearman)

lm_dept <- lm(n_accidentes ~ vehiculos_matriculados, data = df_dept)
print(summary(lm_dept))

#Consolidación y guardado de TODOS los test de hipótesis en MySQL
resultados_tests <- bind_rows(
  tidy(chi_tipo) |>
    transmute(
      prueba      = "Chi-cuadrado: Tipo de vehículo vs Gravedad",
      nivel       = "Vehículo",
      termino     = "TIPO_VEHICULO x GRAVEDAD_ACCIDENTE",
      estimacion  = NA_real_,
      estadistico = statistic,
      p_valor     = p.value,
      metodo      = method
    ),
  tidy(chi_marca) |>
    transmute(
      prueba      = "Chi-cuadrado: Marca de vehículo vs Gravedad",
      nivel       = "Vehículo",
      termino     = "MARCA_VEHICULO x GRAVEDAD_ACCIDENTE",
      estimacion  = NA_real_,
      estadistico = statistic,
      p_valor     = p.value,
      metodo      = method
    ),
  tidy(wilcox_antig) |>
    transmute(
      prueba      = "Wilcoxon: Edad del vehículo vs Gravedad",
      nivel       = "Vehículo",
      termino     = "EDAD_VEHICULO ~ GRAVEDAD_ACCIDENTE",
      estimacion  = NA_real_,
      estadistico = statistic,
      p_valor     = p.value,
      metodo      = method
    ),
  tidy(cor_spearman_dept) |>
    transmute(
      prueba      = "Spearman: Accidentes vs Vehículos matriculados",
      nivel       = "Departamento",
      termino     = "n_accidentes ~ vehiculos_matriculados",
      estimacion  = estimate,
      estadistico = statistic,
      p_valor     = p.value,
      metodo      = method
    ),
  tidy(lm_dept) |>
    transmute(
      prueba      = "Regresión lineal: Accidentes ~ Vehículos matriculados",
      nivel       = "Departamento",
      termino     = term,
      estimacion  = estimate,
      estadistico = statistic,
      p_valor     = p.value,
      metodo      = "OLS (lm)"
    )
) |>
  mutate(
    significativo_05 = if_else(p_valor < 0.05, "SI", "NO"),
    fecha_ejecucion  = as.character(Sys.time())
  )

# Guardar resultados en MySQL
dbWriteTable(
  con,
  name      = "resultados_pruebas_hipotesis",
  value     = resultados_tests,
  overwrite = TRUE
)

dbWriteTable(
  con,
  name      = "siniestros_vs_parque_departamento",
  value     = df_dept,
  overwrite = TRUE
)

# Verificación de lectura desde MySQL
print(dbGetQuery(con, "SELECT * FROM resultados_pruebas_hipotesis"))

#GRAFICAS 
  fuente_datos <- "Fuente: Ministerio de Transporte - Datos Abiertos Colombia (datos.gov.co), Ley 2251-2022."


# Pregunta: ¿Qué tipos de vehículos concentran la mayor cantidad de siniestros?

g1_tipo <- datos1 |>
  count(TIPO_VEHICULO, sort = TRUE) |>
  slice_head(n = 8) |> # Top 8 para evitar saturación visual de maquinaria rara
  ggplot(aes(x = reorder(TIPO_VEHICULO, n), y = n)) +
  geom_col(fill = "#1f78b4", width = 0.7) +
  geom_text(aes(label = scales::comma(n)), hjust = -0.1, size = 3.5) +
  coord_flip() +
  scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.15))) +
  labs(
    title = "Las motocicletas concentran más de la mitad de los vehículos siniestrados",
    subtitle = "Top 8 clases de vehículos involucrados en accidentes de tránsito en Colombia",
    x = "Clase de vehículo",
    y = "Cantidad de vehículos involucrados (unidades)",
    caption = fuente_datos
  ) +
  theme_minimal(base_size = 11)

print(g1_tipo)

# GRÁFICO 2: 
# Pregunta: ¿Qué proporción de siniestros con muertos vs. heridos presentan las marcas más frecuentes?

top_marcas <- datos1 |>
  count(MARCA_VEHICULO, sort = TRUE) |>
  slice_head(n = 8) |>
  pull(MARCA_VEHICULO)

g2_marca <- datos1 |>
  filter(MARCA_VEHICULO %in% top_marcas) |>
  ggplot(aes(x = fct_infreq(MARCA_VEHICULO), fill = GRAVEDAD_ACCIDENTE)) +
  geom_bar(position = "fill", width = 0.7) +
  scale_y_continuous(labels = scales::percent) +
  scale_fill_manual(values = c("CON HERIDOS" = "#4daf4a", "CON MUERTOS" = "#e41a1c")) +
  labs(
    title = "Los siniestros con heridos predominanan sobre los fatales en las principales marcas",
    subtitle = "Distribución porcentual de la gravedad del accidente en las 8 marcas con más registros",
    x = "Marca del vehículo",
    y = "Proporción de siniestros (%)",
    fill = "Gravedad del siniestro",
    caption = fuente_datos
  ) +
  theme_minimal(base_size = 11) +
  theme(axis.text.x = element_text(angle = 30, hjust = 1))

print(g2_marca)

# GRÁFICO 3: 
# Pregunta: ¿Cómo se distribuye la antigüedad de los vehículos según la gravedad del siniestro?

g3_edad <- datos1 |>
  filter(EDAD_VEHICULO <= 40) |> # Enfoque en el 99% del parque automotor activo
  ggplot(aes(x = EDAD_VEHICULO, fill = GRAVEDAD_ACCIDENTE)) +
  geom_histogram(binwidth = 2, color = "white", show.legend = FALSE) +
  facet_wrap(~ GRAVEDAD_ACCIDENTE, scales = "free_y") +
  scale_y_continuous(labels = scales::comma) +
  scale_fill_manual(values = c("CON HERIDOS" = "#377eb8", "CON MUERTOS" = "#ff7f00")) +
  labs(
    title = "Los vehículos recientes (entre 3 y 8 años) lideran la siniestralidad vial",
    subtitle = "Distribución de la edad del vehículo en intervalos de 2 años según gravedad",
    x = "Edad del vehículo al momento del accidente (años)",
    y = "Frecuencia de vehículos (unidades)",
    caption = fuente_datos
  ) +
  theme_minimal(base_size = 11)

print(g3_edad)

# GRÁFICO 4:
# Nota metodológica: La base de siniestros registra el MUNICIPIO_ACCIDENTE 
# (ciudad donde ocurrió el hecho y se reportó el vehículo).

g4_ciudad <- datos1 |>
  count(MUNICIPIO_ACCIDENTE, sort = TRUE) |>
  slice_head(n = 10) |>
  ggplot(aes(x = reorder(MUNICIPIO_ACCIDENTE, n), y = n)) +
  geom_segment(aes(xend = MUNICIPIO_ACCIDENTE, y = 0, yend = n), color = "gray60", linewidth = 1) +
  geom_point(color = "#984ea3", size = 4) +
  geom_text(aes(label = scales::comma(n)), hjust = -0.25, size = 3.5) +
  coord_flip() +
  scale_y_continuous(labels = scales::comma, expand = expansion(mult = c(0, 0.18))) +
  labs(
    title = "Medellín, Bogotá y Cali concentran el mayor volumen de vehículos siniestrados",
    subtitle = "Top 10 municipios con mayor registro de vehículos involucrados en accidentes",
    x = "Municipio del accidente",
    y = "Cantidad de vehículos registrados (unidades)",
    caption = fuente_datos
  ) +
  theme_minimal(base_size = 11)

print(g4_ciudad)

dbDisconnect(con)
