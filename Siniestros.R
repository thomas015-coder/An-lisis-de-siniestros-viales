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

datos <- read.csv2("CRECIMIENTO_DEL_PARQUE_AUTOMOTOR_RUNT2.0_20261129.csv", sep = ",", check.names= FALSE)

datos1 <- read.csv2("VEHICULOS_INVOLUCRADOS_EN_UN_ACCIDENTE_DE_TRANSITO_LEY_2251-2022_20261119.csv", sep =";", check.names = FALSE)

names(datos1) <- gsub(" ", "_", names(datos1))

summary(datos1$FECHA_ACCIDENTE)

unique(datos1$FECHA_ACCIDENTE)

df_limpio <- datos1[, !(is.na(names(datos1)) | names(datos1) == "")]

todas_cumplen <- all((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) == 2027)
print(todas_cumplen) # Devuelve TRUE

count(filas_error)

filas_error <- which((datos1$EDAD_VEHICULO + datos1$MODELO_VEHICULO) != 2027)
print(filas_error)

names(datos1)
which(is.na(names(datos1)) | names(datos1) == "")

datos1 <- df_limpio |> mutate(anio = 2000 + as.numeric(sub(".*-", "", FECHA_ACCIDENTE)))

names(datos1)

datos1$anio

unique(datos1$FECHA_ACCIDENTE)
summary(datos1$FECHA_ACCIDENTE)

datos1 <- datos1 |> mutate( EDAD_VEHICULO = anio + 1 - MODELO_VEHICULO)

fil_error <- which((datos1$EDAD_VEHICULO < 0))
print(fil_error)

datos1 <- datos1 |> filter(MARCA_VEHICULO != "SIN MARCA")

dim(datos1)
