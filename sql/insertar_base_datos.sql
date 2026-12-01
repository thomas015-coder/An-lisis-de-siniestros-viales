USE analisis_siniestros;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- =========================================================
-- 1. TABLAS TEMPORALES DE CARGA (STAGING)
-- =========================================================

DROP TEMPORARY TABLE IF EXISTS stg_parque_automotor;
CREATE TEMPORARY TABLE stg_parque_automotor (
    nombre_departamento VARCHAR(100),
    nombre_municipio    VARCHAR(100),
    nombre_servicio     VARCHAR(50),
    estado_vehiculo     VARCHAR(50),
    nombre_clase        VARCHAR(100),
    fecha_registro      VARCHAR(20),
    cantidad            VARCHAR(20),
    mes_publicacion     VARCHAR(30),
    anio_publicacion    VARCHAR(20)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

DROP TEMPORARY TABLE IF EXISTS stg_vehiculos_accidente;
CREATE TEMPORARY TABLE stg_vehiculos_accidente (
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
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- =========================================================
-- 2. CARGA DESDE LOS ARCHIVOS CSV
-- =========================================================

-- CSV 1: Parque Automotor (separado por coma)
LOAD DATA LOCAL INFILE 'C:/Users/HP/Documents/Juan Jose/Universidad/6 Semestre/Programcion en lenguajes estadisticos/Trabajo_final/An-lisis-de-siniestros-viales/CRECIMIENTO_DEL_PARQUE_AUTOMOTOR_RUNT2.0_20261129.csv'
INTO TABLE stg_parque_automotor
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- CSV 2: Vehículos involucrados en accidente (separado por punto y coma)
LOAD DATA LOCAL INFILE 'C:/Users/HP/Documents/Juan Jose/Universidad/6 Semestre/Programcion en lenguajes estadisticos/Trabajo_final/An-lisis-de-siniestros-viales/VEHICULOS_INVOLUCRADOS_EN_UN_ACCIDENTE_DE_TRANSITO_LEY_2251-2022_20261119.csv'
INTO TABLE stg_vehiculos_accidente
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ';'
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES;

-- =========================================================
-- 3. POBLAR TABLAS CATÁLOGO (3FN)
-- =========================================================

-- Departamentos (unificados de ambos datasets)
INSERT IGNORE INTO departamentos (nombre_departamento)
SELECT DISTINCT UPPER(TRIM(nombre_departamento))
FROM stg_parque_automotor
WHERE TRIM(IFNULL(nombre_departamento, '')) <> ''
UNION
SELECT DISTINCT UPPER(TRIM(departamento_accidente))
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(departamento_accidente, '')) <> '';

-- Municipios (ligados a su departamento)
INSERT IGNORE INTO municipios (id_departamento, nombre_municipio)
SELECT DISTINCT
    d.id_departamento,
    UPPER(TRIM(s.nombre_municipio))
FROM stg_parque_automotor s
JOIN departamentos d
  ON d.nombre_departamento = UPPER(TRIM(s.nombre_departamento))
WHERE TRIM(IFNULL(s.nombre_municipio, '')) <> ''
UNION
SELECT DISTINCT
    d.id_departamento,
    UPPER(TRIM(a.municipio_accidente))
FROM stg_vehiculos_accidente a
JOIN departamentos d
  ON d.nombre_departamento = UPPER(TRIM(a.departamento_accidente))
WHERE TRIM(IFNULL(a.municipio_accidente, '')) <> '';

-- Clases de vehículo (unifica NOMBRE_DE_LA_CLASE y TIPO_VEHICULO)
INSERT IGNORE INTO clases_vehiculo (nombre_clase)
SELECT DISTINCT UPPER(TRIM(nombre_clase))
FROM stg_parque_automotor
WHERE TRIM(IFNULL(nombre_clase, '')) <> ''
UNION
SELECT DISTINCT UPPER(TRIM(tipo_vehiculo))
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(tipo_vehiculo, '')) <> '';

-- Servicios del vehículo (RUNT)
INSERT IGNORE INTO servicios_vehiculo (nombre_servicio)
SELECT DISTINCT UPPER(TRIM(nombre_servicio))
FROM stg_parque_automotor
WHERE TRIM(IFNULL(nombre_servicio, '')) <> '';

-- Estados del vehículo (RUNT)
INSERT IGNORE INTO estados_vehiculo (nombre_estado)
SELECT DISTINCT UPPER(TRIM(estado_vehiculo))
FROM stg_parque_automotor
WHERE TRIM(IFNULL(estado_vehiculo, '')) <> '';

-- Períodos de publicación (RUNT)
INSERT IGNORE INTO periodos_publicacion (mes_publicacion, anio_publicacion)
SELECT DISTINCT
    UPPER(TRIM(mes_publicacion)),
    CAST(TRIM(anio_publicacion) AS UNSIGNED)
FROM stg_parque_automotor
WHERE TRIM(IFNULL(mes_publicacion, '')) <> ''
  AND TRIM(IFNULL(anio_publicacion, '')) REGEXP '^[0-9]+$';
  
-- Marcas de vehículo (Accidentes)
INSERT IGNORE INTO marcas_vehiculo (nombre_marca)
SELECT DISTINCT UPPER(TRIM(marca_vehiculo))
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(marca_vehiculo, '')) <> '';

-- Autoridades de tránsito (Accidentes)
INSERT IGNORE INTO autoridades_transito (nombre_autoridad)
SELECT DISTINCT UPPER(TRIM(autoridad_transito))
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(autoridad_transito, '')) <> '';

-- Gravedades del accidente (Accidentes)
INSERT IGNORE INTO gravedades_accidente (nombre_gravedad)
SELECT DISTINCT UPPER(TRIM(gravedad_accidente))
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(gravedad_accidente, '')) <> '';

-- Períodos del accidente (separa etiqueta 'sep-26' en mes y año 2026)
INSERT IGNORE INTO periodos_accidente (etiqueta_periodo, mes_accidente, anio_accidente)
SELECT DISTINCT
    LOWER(TRIM(fecha_accidente)) AS etiqueta_periodo,
    LOWER(TRIM(SUBSTRING_INDEX(fecha_accidente, '-', 1))) AS mes_accidente,
    CAST(CONCAT('20', TRIM(SUBSTRING_INDEX(fecha_accidente, '-', -1))) AS UNSIGNED) AS anio_accidente
FROM stg_vehiculos_accidente
WHERE TRIM(IFNULL(fecha_accidente, '')) LIKE '%-%';

-- =========================================================
-- 4. POBLAR TABLAS PRINCIPALES / DE HECHOS
-- =========================================================

-- 4.1 Crecimiento del parque automotor
INSERT INTO crecimiento_parque_automotor (
    id_municipio,
    id_servicio,
    id_estado_vehiculo,
    id_clase_vehiculo,
    id_periodo_publicacion,
    anio_registro,
    cantidad
)
SELECT
    m.id_municipio,
    sv.id_servicio,
    ev.id_estado_vehiculo,
    cv.id_clase_vehiculo,
    pp.id_periodo_publicacion,
    CAST(TRIM(s.fecha_registro) AS UNSIGNED) AS anio_registro,
    CAST(TRIM(s.cantidad) AS UNSIGNED) AS cantidad
FROM stg_parque_automotor s
JOIN departamentos d
  ON d.nombre_departamento = UPPER(TRIM(s.nombre_departamento))
JOIN municipios m
  ON m.id_departamento = d.id_departamento
 AND m.nombre_municipio = UPPER(TRIM(s.nombre_municipio))
JOIN servicios_vehiculo sv
  ON sv.nombre_servicio = UPPER(TRIM(s.nombre_servicio))
JOIN estados_vehiculo ev
  ON ev.nombre_estado = UPPER(TRIM(s.estado_vehiculo))
JOIN clases_vehiculo cv
  ON cv.nombre_clase = UPPER(TRIM(s.nombre_clase))
JOIN periodos_publicacion pp
  ON pp.mes_publicacion = UPPER(TRIM(s.mes_publicacion))
 AND pp.anio_publicacion = CAST(TRIM(s.anio_publicacion) AS UNSIGNED)
WHERE TRIM(IFNULL(s.fecha_registro, '')) REGEXP '^[0-9]+$'
  AND TRIM(IFNULL(s.cantidad, '')) REGEXP '^[0-9]+$';

-- 4.2 Vehículos involucrados en accidentes de tránsito
INSERT INTO vehiculos_accidente (
    id_marca,
    id_clase_vehiculo,
    id_municipio,
    id_autoridad,
    id_gravedad,
    id_periodo,
    modelo_vehiculo,
    edad_vehiculo
)
SELECT
    mk.id_marca,
    cv.id_clase_vehiculo,
    m.id_municipio,
    at.id_autoridad,
    ga.id_gravedad,
    pa.id_periodo,
    CASE
        WHEN TRIM(IFNULL(a.modelo_vehiculo, '')) REGEXP '^[0-9]+$'
        THEN CAST(TRIM(a.modelo_vehiculo) AS UNSIGNED)
        ELSE NULL
    END AS modelo_vehiculo,
    CASE
        WHEN REPLACE(TRIM(IFNULL(a.edad_vehiculo, '')), ',', '.') REGEXP '^[0-9]+(\\.[0-9]+)?$'
        THEN CAST(REPLACE(TRIM(a.edad_vehiculo), ',', '.') AS DECIMAL(6,3))
        ELSE NULL
    END AS edad_vehiculo
FROM stg_vehiculos_accidente a
JOIN marcas_vehiculo mk
  ON mk.nombre_marca = UPPER(TRIM(a.marca_vehiculo))
JOIN clases_vehiculo cv
  ON cv.nombre_clase = UPPER(TRIM(a.tipo_vehiculo))
JOIN departamentos d
  ON d.nombre_departamento = UPPER(TRIM(a.departamento_accidente))
JOIN municipios m
  ON m.id_departamento = d.id_departamento
 AND m.nombre_municipio = UPPER(TRIM(a.municipio_accidente))
JOIN autoridades_transito at
  ON at.nombre_autoridad = UPPER(TRIM(a.autoridad_transito))
JOIN gravedades_accidente ga
  ON ga.nombre_gravedad = UPPER(TRIM(a.gravedad_accidente))
JOIN periodos_accidente pa
  ON pa.etiqueta_periodo = LOWER(TRIM(a.fecha_accidente));

-- =========================================================
-- 5. LIMPIEZA Y VERIFICACIÓN DE CONTEOS
-- =========================================================

DROP TEMPORARY TABLE IF EXISTS stg_parque_automotor;
DROP TEMPORARY TABLE IF EXISTS stg_vehiculos_accidente;

SET FOREIGN_KEY_CHECKS = 1;

SELECT 'crecimiento_parque_automotor' AS tabla, COUNT(*) AS total_filas FROM crecimiento_parque_automotor
UNION ALL
SELECT 'vehiculos_accidente', COUNT(*) FROM vehiculos_accidente
UNION ALL
SELECT 'departamentos', COUNT(*) FROM departamentos
UNION ALL
SELECT 'municipios', COUNT(*) FROM municipios
UNION ALL
SELECT 'clases_vehiculo', COUNT(*) FROM clases_vehiculo
UNION ALL
SELECT 'marcas_vehiculo', COUNT(*) FROM marcas_vehiculo;