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

#Sustitutos coneccion base MYSQL
datos <- read.csv2("CRECIMIENTO_DEL_PARQUE_AUTOMOTOR_RUNT2.0_20261129.csv", sep = ",", check.names= FALSE)
datos1 <- read.csv2("VEHICULOS_INVOLUCRADOS_EN_UN_ACCIDENTE_DE_TRANSITO_LEY_2251-2022_20261119.csv", sep =";", check.names = FALSE)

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
