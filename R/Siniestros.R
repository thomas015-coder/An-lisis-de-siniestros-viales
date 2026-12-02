library(DBI)
library(broom)
library(tidyverse)
library(dplyr)

con <- dbConnect(
  RMariaDB::MariaDB(),
  host     = "localhost",
  port     = 3306,
  user     = "estudiante",
  password = Sys.getenv("MYSQL_CLAVE"),
  dbname   = "curso_r"
)

#Sustitutos conexion base MYSQL
datos <- read.csv2("datos/CRECIMIENTO_DEL_PARQUE_AUTOMOTOR_RUNT2.0_20261129.csv", sep = ",", check.names= FALSE)
datos1 <- read.csv2("datos/VEHICULOS_INVOLUCRADOS_EN_UN_ACCIDENTE_DE_TRANSITO_LEY_2251-2022_20261119.csv", sep =";", check.names = FALSE)

# Cambio de espacio en el nombre por una barra baja 
names(datos1) <- gsub(" ", "_", names(datos1))


# Se puede ver como para la base de datos de Siniestros tiene columnas sin datos 
# y con nombres vacios las cuales se deben eliminar 
names(datos1)
which(is.na(names(datos1)) | names(datos1) == "")

datos1 <- datos1[, !(is.na(names(datos1)) | names(datos1) == "")]

# Verificar que datos cualitativos tienen categorias repetidas o datos Faltantes
summary(datos1$MARCA_VEHICULO)
unique(datos1$MARCA_VEHICULO)

datos1 <- datos1 |> filter(MARCA_VEHICULO != "SIN MARCA")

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

print(cor_spearman)

# Modelo de regresion logística binaria 
# 1. Supuesto la variable a la que se le aplicara la regresion debe ser binaria 
unique( datos1$GRAVEDAD_ACCIDENTE)
# 2. Se asume independencia de las observaciones ya que no hay variables que
# determinen con certeza que 2 reportes de vehiculos sean el mismo siniestro 
# 3. se escogieron variables que no tienen conealidad
# 4. Se hizo la respectiva agrupación de categorias pequeñas para que 
# no intervengan de manera erronea en el análisis al tener pocas muestras 
datos1$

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
