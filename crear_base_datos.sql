-- Asegúrate de haber ejecutado previamente:
-- USE nombre_de_tu_bd;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- =========================================================
-- 1. CATÁLOGOS GEOGRÁFICOS Y VEHICULARES COMPARTIDOS (3FN)
-- =========================================================

CREATE TABLE IF NOT EXISTS departamentos (
    id_departamento INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_departamento VARCHAR(60) NOT NULL,
    CONSTRAINT uq_departamentos_nombre UNIQUE (nombre_departamento)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS municipios (
    id_municipio INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_departamento INT UNSIGNED NOT NULL,
    nombre_municipio VARCHAR(80) NOT NULL,
    CONSTRAINT uq_municipios_depto_nombre UNIQUE (id_departamento, nombre_municipio),
    CONSTRAINT fk_municipios_departamento
        FOREIGN KEY (id_departamento) REFERENCES departamentos (id_departamento)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS clases_vehiculo (
    id_clase_vehiculo INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_clase VARCHAR(60) NOT NULL,
    CONSTRAINT uq_clases_vehiculo_nombre UNIQUE (nombre_clase)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =========================================================
-- 2. CATÁLOGOS DEL PARQUE AUTOMOTOR (RUNT)
-- =========================================================

CREATE TABLE IF NOT EXISTS servicios_vehiculo (
    id_servicio INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_servicio VARCHAR(30) NOT NULL,
    CONSTRAINT uq_servicios_vehiculo_nombre UNIQUE (nombre_servicio)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS estados_vehiculo (
    id_estado_vehiculo INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_estado VARCHAR(30) NOT NULL,
    CONSTRAINT uq_estados_vehiculo_nombre UNIQUE (nombre_estado)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS periodos_publicacion (
    id_periodo_publicacion SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    mes_publicacion VARCHAR(20) NOT NULL,
    anio_publicacion SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT uq_periodos_pub_mes_anio UNIQUE (mes_publicacion, anio_publicacion)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

ALTER TABLE crecimiento_parque_automotor
    ADD COLUMN id_periodo_publicacion SMALLINT UNSIGNED NULL AFTER id_clase_vehiculo,
    ADD CONSTRAINT fk_parque_periodo_pub
        FOREIGN KEY (id_periodo_publicacion) REFERENCES periodos_publicacion (id_periodo_publicacion)
        ON UPDATE CASCADE ON DELETE RESTRICT;
-- =========================================================
-- 3. CATÁLOGOS DE ACCIDENTES DE TRÁNSITO
-- =========================================================

CREATE TABLE IF NOT EXISTS marcas_vehiculo (
    id_marca INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_marca VARCHAR(40) NOT NULL,
    CONSTRAINT uq_marcas_vehiculo_nombre UNIQUE (nombre_marca)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS autoridades_transito (
    id_autoridad INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_autoridad VARCHAR(100) NOT NULL,
    CONSTRAINT uq_autoridades_transito_nombre UNIQUE (nombre_autoridad)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS gravedades_accidente (
    id_gravedad TINYINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    nombre_gravedad VARCHAR(25) NOT NULL,
    CONSTRAINT uq_gravedades_accidente_nombre UNIQUE (nombre_gravedad)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS periodos_accidente (
    id_periodo SMALLINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    etiqueta_periodo VARCHAR(15) NOT NULL,
    mes_accidente VARCHAR(15) NOT NULL,
    anio_accidente SMALLINT UNSIGNED NOT NULL,
    CONSTRAINT uq_periodos_accidente_etiqueta UNIQUE (etiqueta_periodo),
    INDEX idx_periodos_anio_mes (anio_accidente, mes_accidente)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- =========================================================
-- 4. TABLAS PRINCIPALES / DE HECHOS
-- =========================================================

CREATE TABLE IF NOT EXISTS crecimiento_parque_automotor (
    id_registro_parque BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_municipio INT UNSIGNED NOT NULL,
    id_servicio INT UNSIGNED NOT NULL,
    id_estado_vehiculo INT UNSIGNED NOT NULL,
    id_clase_vehiculo INT UNSIGNED NOT NULL,
    id_periodo_publicacion SMALLINT UNSIGNED NOT NULL,
    anio_registro SMALLINT UNSIGNED NOT NULL,
    cantidad INT UNSIGNED NOT NULL,
    INDEX idx_parque_municipio (id_municipio),
    INDEX idx_parque_clase (id_clase_vehiculo),
    INDEX idx_parque_anio_reg (anio_registro),
    INDEX idx_parque_periodo_pub (id_periodo_publicacion),
    CONSTRAINT fk_parque_municipio
        FOREIGN KEY (id_municipio) REFERENCES municipios (id_municipio)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_parque_servicio
        FOREIGN KEY (id_servicio) REFERENCES servicios_vehiculo (id_servicio)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_parque_estado
        FOREIGN KEY (id_estado_vehiculo) REFERENCES estados_vehiculo (id_estado_vehiculo)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_parque_clase
        FOREIGN KEY (id_clase_vehiculo) REFERENCES clases_vehiculo (id_clase_vehiculo)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_parque_periodo_pub
        FOREIGN KEY (id_periodo_publicacion) REFERENCES periodos_publicacion (id_periodo_publicacion)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS vehiculos_accidente (
    id_vehiculo_accidente BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    id_marca INT UNSIGNED NOT NULL,
    id_clase_vehiculo INT UNSIGNED NOT NULL,
    id_municipio INT UNSIGNED NOT NULL,
    id_autoridad INT UNSIGNED NOT NULL,
    id_gravedad TINYINT UNSIGNED NOT NULL,
    id_periodo SMALLINT UNSIGNED NOT NULL,
    modelo_vehiculo SMALLINT UNSIGNED NULL,
    edad_vehiculo DECIMAL(6,3) NULL,
    INDEX idx_acc_municipio (id_municipio),
    INDEX idx_acc_marca (id_marca),
    INDEX idx_acc_clase (id_clase_vehiculo),
    INDEX idx_acc_gravedad (id_gravedad),
    INDEX idx_acc_periodo (id_periodo),
    CONSTRAINT fk_acc_marca
        FOREIGN KEY (id_marca) REFERENCES marcas_vehiculo (id_marca)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acc_clase
        FOREIGN KEY (id_clase_vehiculo) REFERENCES clases_vehiculo (id_clase_vehiculo)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acc_municipio
        FOREIGN KEY (id_municipio) REFERENCES municipios (id_municipio)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acc_autoridad
        FOREIGN KEY (id_autoridad) REFERENCES autoridades_transito (id_autoridad)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acc_gravedad
        FOREIGN KEY (id_gravedad) REFERENCES gravedades_accidente (id_gravedad)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_acc_periodo
        FOREIGN KEY (id_periodo) REFERENCES periodos_accidente (id_periodo)
        ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

SET FOREIGN_KEY_CHECKS = 1;