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
  dbname   = "curso_r"
)

#Sustitutos conexion base MYSQL
datos <- read.csv2(Sys.getenv("CRECIMIENTO"), sep = ",", check.names= FALSE)
datos1 <- read.csv2(Sys.getenv("SINIESTROS"), sep =";", check.names = FALSE)

# Cambio de espacio en el nombre por una barra baja 
names(datos1) <- gsub(" ", "_", names(datos1))


# Se puede ver como para la base de datos de Siniestros tiene columnas sin datos 
# y con nombres vacios las cuales se deben eliminar 
names(datos1)
which(is.na(names(datos1)) | names(datos1) == "")

datos1 <- datos1[, !(is.na(names(datos1)) | names(datos1) == "")]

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
    ) |> select(-n)

datos1 <- datos1 |> add_count(MARCA_VEHICULO) |>
    mutate(
      MARCA_VEHICULO = if_else( n < 1000, "OTRAS MARCAS", MARCA_VEHICULO)
    ) |> select(-n)


# Se puede ver como en la variable marcas existe la categoria sin marcas

#Se crea una variable año accidente ya que las fechas 
#estan registradas en un formato no compatible
datos1 <- datos1 |> mutate(ANIO = 2000 + as.numeric(sub(".*-", "", FECHA_ACCIDENTE))) 

# Hay vehiculos que no concuerda la edad estipulada
# con el modelo registrado y la fecha del accidente si no que se registra para 2027 
# por lo anterior se crea la columna FECHA_ACCIDENTE
todas_cumplen <- all((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) == datos1$ANIO)
print(todas_cumplen)

filas_error <- which((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) != datos1$ANIO)
print(filas_error)

datos1 <- datos1 |> mutate( EDAD_VEHICULO = ANIO + 1 - MODELO_VEHICULO)

datos1$EDAD_VEHICULO

fil_error <- which((datos1$EDAD_VEHICULO < 0))
print(fil_error)

dim(datos1)


# Test de hipótesis para las diferentes variables 

unique(datos1$TIPO_VEHICULO)

# TIPO_VEHICULO
tabla_tipo <- table(datos1$TIPO_VEHICULO, datos1$GRAVEDAD_ACCIDENTE)
chisq.test(tabla_tipo)$expected

chi_tipo <- chisq.test(tabla_tipo)
print(chi_tipo)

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
# falta hacer la consulta que cruce numero de accidentes por departamento y 
# vehiculos activos inscritos

cor_spearman <- cor.test(
  df_dept$n_accidentes,
  df_dept$vehiculos_inscritos,
  method = "spearman",
  exact = FALSE
)

print(cor_spearman)

# Modelo de regresion logística binaria 
# 1. Supuesto la variable a la que se le aplicara la regresion debe ser binaria 
unique( datos1$GRAVEDAD_ACCIDENTE)
# 2. Se asume independencia de las observaciones ya que no hay variables que
# determinen con certeza que 2 reportes de vehiculos sean el mismo siniestro 
# 3. se escogieron variables que no tienen conealidad
# 4. Se hizo la respectiva agrupación de categorias pequeñas para que 
# no intervengan de manera erronea en el análisis al tener pocas muestras 

log <- datos1 |>
  filter(
        GRAVEDAD_ACCIDENTE %in% c("CON HERIDOS","CON MUERTOS")
  ) |> mutate(es_muerto = ifelse(GRAVEDAD_ACCIDENTE == "CON MUERTOS", 1, 0),
              TIPO_VEHICULO = relevel(factor(TIPO_VEHICULO), ref = "AUTOMOVIL"),
              MARCA_VEHICULO = factor(MARCA_VEHICULO))

table(log$es_muerto)
table(log$TIPO_VEHICULO, log$es_muerto)

mod_log <- glm(
  es_muerto ~ TIPO_VEHICULO + EDAD_VEHICULO,
  data = log,
  family = binomial(link = "logit")
)

summary(mod_log)

exp(cbind(OR = coef(mod_log), confint.default(mod_log)))

tabla_logit <- tidy(mod_log, conf.int = TRUE)

print(tabla_logit)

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
    title = "Las marcas de carga y transporte pesado exhiben mayor proporción de fatalidad",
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

