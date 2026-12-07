DROP DATABASE IF EXISTS analisis_siniestros_viales;

CREATE DATABASE IF NOT EXISTS analisis_siniestros_viales;

USE analisis_siniestros_viales;

SET SQL_SAFE_UPDATES = 0;

CREATE TABLE IF NOT EXISTS lugar (
	id_lugar INT NOT NULL PRIMARY KEY,
    departamento VARCHAR(60),
    municipio VARCHAR(60)
);

CREATE TABLE IF NOT EXISTS clase_vehiculo (
    id_clase INT AUTO_INCREMENT PRIMARY KEY,
    nombre_clase VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS parque_automotor (
	id_parque_automotor INT AUTO_INCREMENT NOT NULL PRIMARY KEY,
	nombre_servicio VARCHAR(20) NOT NULL,
    estado_vehiculo VARCHAR(20) NOT NULL,
    anio_registro INT NOT NULL,
    cantidad INT NOT NULL,
    mes_publicacion VARCHAR(20) NOT NULL,
    anio_publicacion VARCHAR(20) NOT NULL,
    id_lugar INT NOT NULL,
    id_clase INT NOT NULL,
	CONSTRAINT fk_id_lugar
		FOREIGN KEY (id_lugar) REFERENCES lugar(id_lugar),
	CONSTRAINT fk_id_clase
		FOREIGN KEY (id_clase) REFERENCES clase_vehiculo(id_clase)
);

CREATE TABLE IF NOT EXISTS vehiculo_accidente (
	id_vehiculo_accidente INT AUTO_INCREMENT NOT NULL PRIMARY KEY,
    marca_vehiculo VARCHAR(100) NOT NULL,
    modelo_vehiculo INT NOT NULL,
    edad_vehiculo INT NOT NULL,
    fecha_accidente DATE NOT NULL,
    gravedad_accidente VARCHAR(50)  NOT NULL,
    nombre_autoridad VARCHAR(100) NOT NULL,
    id_tipo INT NOT NULL,
	id_lugar INT NOT NULL,
    CONSTRAINT fk_id_tipo
		FOREIGN KEY (id_tipo) REFERENCES clase_vehiculo(id_clase),
	CONSTRAINT fk_id_lugar_
		FOREIGN KEY (id_lugar) REFERENCES lugar(id_lugar)
);

-- Cargue de tablas a partir de los archivos ".csv":
-- Tablas temporales de carga:
DROP TEMPORARY TABLE IF EXISTS temp_parque_automotor;
CREATE TEMPORARY TABLE temp_parque_automotor (
    nombre_departamento VARCHAR(100),
    nombre_municipio    VARCHAR(100),
    nombre_servicio     VARCHAR(100),
    estado_vehiculo     VARCHAR(100),
    nombre_clase        VARCHAR(100),
    fecha_registro      VARCHAR(100),
    cantidad            VARCHAR(100),
    mes_publicacion     VARCHAR(100),
    anio_publicacion    VARCHAR(100)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

DROP TEMPORARY TABLE IF EXISTS temp_vehiculos_accidente;
CREATE TEMPORARY TABLE temp_vehiculos_accidente (
    marca_vehiculo        VARCHAR(100),
    modelo_vehiculo       VARCHAR(20),
    tipo_vehiculo         VARCHAR(100),
    edad_vehiculo         VARCHAR(20),
    fecha_accidente       VARCHAR(20),
    gravedad_accidente    VARCHAR(50),
    departamento_accidente VARCHAR(100),
    municipio_accidente   VARCHAR(100),
    autoridad_transito    VARCHAR(150),
	col_vacia_1           VARCHAR(50),
    col_vacia_2           VARCHAR(50),
    col_vacia_3           VARCHAR(50),
    col_vacia_4           VARCHAR(50),
    col_vacia_5           VARCHAR(50)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

DROP TEMPORARY TABLE IF EXISTS temp_departamentos;
CREATE TEMPORARY TABLE temp_departamentos (
    id_municipio         INT,
    nombre_departamento  VARCHAR(60),
    nombre_municipio     VARCHAR(60)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

-- NOTA: Modifiquen las rutas para sus computadores
-- Cargue de datos de los archivos: 
LOAD DATA LOCAL INFILE 'C:/Users/Admin/Documents/UNAL/2026 - II/Programacion en Lenguajes Estadisticos/Proyecto/An-lisis-de-siniestros-viales/datos/CRECIMIENTO_DEL_PARQUE_AUTOMOTOR_RUNT2.0_20261129.csv'
INTO TABLE temp_parque_automotor
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- Limpiar y normalizar nombres de lugares
UPDATE temp_parque_automotor
SET 
    nombre_departamento = CASE UPPER(TRIM(nombre_departamento))
        WHEN 'ARCHIPIELAGO DE SAN ANDRES, PROVIDENCIA' THEN 'ARCHIPIELAGO DE SAN ANDRES, PROVIDENCIA Y SANTA CATALINA'
        WHEN 'BOGOTA D.C.' THEN 'BOGOTA, D.C.'
        ELSE UPPER(TRIM(nombre_departamento))
    END,
    nombre_municipio = CASE UPPER(TRIM(nombre_municipio))
        WHEN 'DON MATIAS'           THEN 'DONMATIAS'
        WHEN 'SANTAFE DE ANTIOQUIA' THEN 'SANTA FE DE ANTIOQUIA'
        WHEN 'BOGOTA'               THEN 'BOGOTA, D.C.'
        WHEN 'CARTAGENA'            THEN 'CARTAGENA DE INDIAS'
        WHEN 'MOMPOS'               THEN 'SANTA CRUZ DE MOMPOX'
        WHEN 'PIENDAMO'             THEN 'PIENDAMO - TUNIA'
        WHEN 'UBATE'                THEN 'VILLA DE SAN DIEGO DE UBATE'
        WHEN 'TUMACO'               THEN 'SAN ANDRES DE TUMACO'
        WHEN 'CUCUTA'               THEN 'SAN JOSE DE CUCUTA'
        WHEN 'SINCE'                THEN 'SAN LUIS DE SINCE'
        WHEN 'MARIQUITA'            THEN 'SAN SEBASTIAN DE MARIQUITA'
        WHEN 'CALI'                 THEN 'SANTIAGO DE CALI'
        ELSE UPPER(TRIM(nombre_municipio))
    END;

-- Vehículos involucrados en accidente
LOAD DATA LOCAL INFILE 'C:/Users/Admin/Documents/UNAL/2026 - II/Programacion en Lenguajes Estadisticos/Proyecto/An-lisis-de-siniestros-viales/datos/VEHICULOS_INVOLUCRADOS_EN_UN_ACCIDENTE_DE_TRANSITO_LEY_2251-2022_20261119.csv'
INTO TABLE temp_vehiculos_accidente
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';'
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- Normalizar los nombres de lugares, en los casos pertinentes:
-- Normalizando departamentos y quitar el sufijo " - corregimiento" en algunos municipios
UPDATE temp_vehiculos_accidente
SET 
    departamento_accidente = CASE UPPER(TRIM(departamento_accidente))
        WHEN 'ARCHIPIELAGO DE SAN ANDRES, PROVIDENCIA' THEN 'ARCHIPIELAGO DE SAN ANDRES, PROVIDENCIA Y SANTA CATALINA'
        WHEN 'BOGOTA D.C.' THEN 'BOGOTA, D.C.'
        ELSE UPPER(TRIM(departamento_accidente))
    END,
    municipio_accidente = UPPER(TRIM(SUBSTRING_INDEX(TRIM(municipio_accidente), ' - ', 1)));

-- Normalizar municipios con distintos nombres (caso de únicamente un corregimiento):
UPDATE temp_vehiculos_accidente
SET municipio_accidente = CASE 
    WHEN departamento_accidente = 'CUNDINAMARCA' AND municipio_accidente IN ('BRICEÑO', 'BRICENO') THEN 'SOPO'
    WHEN municipio_accidente = 'DON MATIAS'           THEN 'DONMATIAS'
    WHEN municipio_accidente = 'SANTAFE DE ANTIOQUIA' THEN 'SANTA FE DE ANTIOQUIA'
    WHEN municipio_accidente = 'BOGOTA'               THEN 'BOGOTA, D.C.'
    WHEN municipio_accidente = 'CARTAGENA'            THEN 'CARTAGENA DE INDIAS'
    WHEN municipio_accidente = 'MOMPOS'               THEN 'SANTA CRUZ DE MOMPOX'
    WHEN municipio_accidente = 'PIENDAMO'             THEN 'PIENDAMO - TUNIA'
    WHEN municipio_accidente = 'SOTARA'               THEN 'SOTARA - PAISPAMBA'
    WHEN municipio_accidente = 'UBATE'                THEN 'VILLA DE SAN DIEGO DE UBATE'
    WHEN municipio_accidente = 'TUMACO'               THEN 'SAN ANDRES DE TUMACO'
    WHEN municipio_accidente = 'CUCUTA'               THEN 'SAN JOSE DE CUCUTA'
    WHEN municipio_accidente = 'SINCE'                THEN 'SAN LUIS DE SINCE'
    WHEN municipio_accidente = 'TOLUVIEJO'            THEN 'SAN JOSE DE TOLUVIEJO'
    WHEN municipio_accidente = 'MARIQUITA'            THEN 'SAN SEBASTIAN DE MARIQUITA'
    WHEN municipio_accidente = 'CALI'                 THEN 'SANTIAGO DE CALI'
    ELSE municipio_accidente
END;
    
LOAD DATA LOCAL INFILE 'C:/Users/Admin/Documents/UNAL/2026 - II/Programacion en Lenguajes Estadisticos/Proyecto/An-lisis-de-siniestros-viales/datos/Departamentos_y_municipios_codigos_20261202.csv'
INTO TABLE temp_departamentos
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES;

-- Inserción de datos:
INSERT IGNORE INTO lugar (id_lugar, departamento, municipio)
SELECT DISTINCT id_municipio , REGEXP_REPLACE(
        REGEXP_REPLACE(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    REGEXP_REPLACE(UPPER(TRIM(nombre_departamento)), '[ÁÀÄÂ]', 'A'),
                '[ÉÈËÊ]', 'E'),
            '[ÍÌÏÎ]', 'I'),
        '[ÓÒÖÔ]', 'O'),
    '[ÚÙÜÛ]', 'U'), REGEXP_REPLACE(
        REGEXP_REPLACE(
            REGEXP_REPLACE(
                REGEXP_REPLACE(
                    REGEXP_REPLACE(UPPER(TRIM(nombre_municipio)), '[ÁÀÄÂ]', 'A'),
                '[ÉÈËÊ]', 'E'),
            '[ÍÌÏÎ]', 'I'),
        '[ÓÒÖÔ]', 'O'),
    '[ÚÙÜÛ]', 'U')
FROM temp_departamentos;

-- En clase_vehiculo:
INSERT IGNORE INTO clase_vehiculo (nombre_clase)
SELECT DISTINCT UPPER(TRIM(tipo_vehiculo))
FROM temp_vehiculos_accidente
UNION
SELECT DISTINCT UPPER(TRIM(nombre_clase))
FROM temp_parque_automotor;

-- Cada fila del parque automotor:
INSERT IGNORE INTO parque_automotor (nombre_servicio, estado_vehiculo, anio_registro, cantidad, mes_publicacion, anio_publicacion, id_lugar, id_clase)
SELECT DISTINCT 
	UPPER(TRIM(t.nombre_servicio)), 
    UPPER(TRIM(t.estado_vehiculo)), 
    UPPER(TRIM(t.fecha_registro)), 
    UPPER(TRIM(t.cantidad)), 
    UPPER(TRIM(t.mes_publicacion)), 
    UPPER(TRIM(t.anio_publicacion)),
    l.id_lugar,
    c.id_clase
FROM temp_parque_automotor t
JOIN clase_vehiculo c ON UPPER(TRIM(t.nombre_clase)) = c.nombre_clase
JOIN lugar l
  ON t.nombre_departamento = l.departamento
  AND t.nombre_municipio = l.municipio;

-- Información de la base de datos de los vehículos en accidentes: 
-- NOTA: Hay registros repetidos (¿tiene sentido?)
TRUNCATE TABLE vehiculo_accidente;
INSERT IGNORE INTO vehiculo_accidente (marca_vehiculo, modelo_vehiculo, edad_vehiculo, fecha_accidente, gravedad_accidente, nombre_autoridad, id_tipo, id_lugar)
SELECT DISTINCT
    UPPER(TRIM(t.marca_vehiculo)), 
    UPPER(TRIM(t.modelo_vehiculo)), 
    TRIM(t.edad_vehiculo),
    STR_TO_DATE(CONCAT(
        '01-',
        REPLACE(REPLACE(REPLACE(REPLACE(
            TRIM(REPLACE(t.fecha_accidente, '\r', '')),
            'ene', 'jan'),
            'abr', 'apr'),
            'ago', 'aug'),
            'dic', 'dec')),'%d-%b-%y'),
    UPPER(TRIM(t.gravedad_accidente)), 
    UPPER(TRIM(t.autoridad_transito)),
    c.id_clase,
    l.id_lugar
FROM clase_vehiculo c
JOIN temp_vehiculos_accidente t ON
    c.nombre_clase = UPPER(TRIM(t.tipo_vehiculo))
JOIN lugar l ON 
	t.departamento_accidente = l.departamento
	AND t.municipio_accidente = l.municipio;

SELECT marca_vehiculo, modelo_vehiculo, edad_vehiculo, fecha_accidente, gravedad_accidente, nombre_autoridad, id_tipo, id_lugar, COUNT(*)  FROM vehiculo_accidente
GROUP BY marca_vehiculo, modelo_vehiculo, edad_vehiculo, fecha_accidente, gravedad_accidente, nombre_autoridad, id_tipo, id_lugar;
