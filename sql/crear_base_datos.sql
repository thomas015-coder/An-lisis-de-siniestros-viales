DROP DATABASE analisis_siniestros;

CREATE DATABASE IF NOT EXISTS analisis_siniestros;

USE analisis_siniestros;


CREATE TABLE IF NOT EXISTS vehiculo (
	id_vehiculo INT NOT NULL PRIMARY KEY,
    marca_vehiculo VARCHAR(20),
    modelo_vehiculo VARCHAR(20),
    tipo_vehiculo VARCHAR(20),
    edad_vehiculo int
);

CREATE TABLE IF NOT EXISTS accidente (
	id_accidente INT NOT NULL PRIMARY KEY,
	fecha_accidente DATE,
    gravedad_accidente VARCHAR(20)
);

CREATE TABLE IF NOT EXISTS lugar (
	id_lugar INT NOT NULL PRIMARY KEY,
    departamento VARCHAR(30),
    municipio VARCHAR(30)
);

CREATE TABLE IF NOT EXISTS autoridad(
	id_autoridad INT NOT NULL PRIMARY KEY,
    nombre_autoridad VARCHAR(20)
);


CREATE TABLE IF NOT EXISTS vehiculo_parque_automotor (
	id_vehiculo_parque_automotor INT NOT NULL PRIMARY KEY,
    id_lugar int not null,
	nombre_servicio VARCHAR(20),
    estado_vehiculo VARCHAR(20),
    clase_vehiculo VARCHAR(20),
    fecha_registro DATE,
    cantidad INT,
    mes_publicacion VARCHAR(20),
    anio_publicacion VARCHAR(20),
	CONSTRAINT fk_id_lugar
		FOREIGN KEY (id_lugar) REFERENCES lugar(id_lugar)
);

CREATE TABLE IF NOT EXISTS vehiculo_accidente (
	id_vehiculo INT NOT NULL,
    id_accidente INT NOT NULL,
    PRIMARY KEY(id_vehiculo, id_accidente),
    CONSTRAINT fk_id_vehiculo
		FOREIGN KEY (id_vehiculo) REFERENCES vehiculo(id_vehiculo),
	CONSTRAINT fk_id_accidente
		FOREIGN KEY (id_accidente) REFERENCES accidente(id_accidente)
);

CREATE TABLE IF NOT EXISTS lugar_accidente(
	id_accidente INT NOT NULL,
    id_lugar INT NOT NULL,
    id_autoridad INT NOT NULL,
        PRIMARY KEY(id_accidente, id_lugar),
    CONSTRAINT fk_id_lugar_
		FOREIGN KEY (id_lugar) REFERENCES lugar(id_lugar),
	CONSTRAINT fk_id_accidente_
		FOREIGN KEY (id_accidente) REFERENCES accidente(id_accidente),
	CONSTRAINT fk_id_autoridad_
		FOREIGN KEY (id_autoridad) REFERENCES autoridad(id_autoridad)    
);



