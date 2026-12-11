USE analisis_siniestros_viales;

-- 1. Accidentalidad por departamento:
CREATE VIEW vista_accidentalidad_departamento AS
SELECT l.departamento, COUNT(*) AS total_accidentes
FROM vehiculo_accidente va
JOIN lugar l ON va.id_lugar = l.id_lugar
GROUP BY l.departamento
ORDER BY total_accidentes DESC;

-- 2. Vista de accidentes fatales por departamento:
CREATE VIEW vista_accidentes_fatales_departamento AS
SELECT l.departamento, COUNT(*) AS accidentes_fatales
FROM vehiculo_accidente va
JOIN lugar l ON va.id_lugar = l.id_lugar
WHERE va.gravedad_accidente LIKE '%MUERTO%'
GROUP BY l.departamento
ORDER BY accidentes_fatales DESC;

-- 3. Accidentes por tipo de vehículo:
CREATE OR REPLACE VIEW vista_fatalidad_por_tipo_vehiculo AS
SELECT 
    cv.nombre_clase AS tipo_vehiculo,
    COUNT(*) AS total_siniestros,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%MUERTO%' THEN 1 ELSE 0 END) AS siniestros_con_muertos,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%HERIDO%' THEN 1 ELSE 0 END) AS siniestros_con_heridos
FROM vehiculo_accidente va
JOIN clase_vehiculo cv ON va.id_tipo = cv.id_clase
WHERE va.gravedad_accidente LIKE '%MUERTO%'
   OR va.gravedad_accidente LIKE '%HERIDO%'
GROUP BY cv.nombre_clase
ORDER BY siniestros_con_muertos DESC;

-- 4. Fatalidad por marca de vehículo:
CREATE VIEW vista_fatalidad_por_marca_vehiculo AS
SELECT 
    va.marca_vehiculo,
    COUNT(*) AS total_siniestros,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%MUERTO%' THEN 1 ELSE 0 END) AS siniestros_con_muertos,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%HERIDO%' THEN 1 ELSE 0 END) AS siniestros_con_heridos,
    ROUND(AVG(va.edad_vehiculo), 1) AS antiguedad_promedio_anios
FROM vehiculo_accidente va
WHERE va.gravedad_accidente LIKE '%MUERTO%'
   OR va.gravedad_accidente LIKE '%HERIDO%'
GROUP BY va.marca_vehiculo
HAVING COUNT(*) >= 30;

-- 5. Fatalidad por antigüedad del vehículo
CREATE VIEW vista_fatalidad_por_antiguedad AS
SELECT 
    CASE 
        WHEN va.edad_vehiculo BETWEEN 0 AND 5 THEN '01. 0 a 5 años'
        WHEN va.edad_vehiculo BETWEEN 6 AND 10 THEN '02. 6 a 10 años'
        WHEN va.edad_vehiculo BETWEEN 11 AND 15 THEN '03. 11 a 15 años'
        WHEN va.edad_vehiculo BETWEEN 16 AND 20 THEN '04. 16 a 20 años'
        ELSE '05. Más de 20 años'
    END AS rango_antiguedad,
    COUNT(*) AS total_siniestros,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%MUERTO%' THEN 1 ELSE 0 END) AS siniestros_con_muertos,
    SUM(CASE WHEN va.gravedad_accidente LIKE '%HERIDO%' THEN 1 ELSE 0 END) AS siniestros_con_heridos,
    ROUND(
        SUM(CASE WHEN va.gravedad_accidente LIKE '%MUERTO%' THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS probabilidad_fatalidad_pct,
    ROUND(AVG(va.modelo_vehiculo), 0) AS modelo_promedio
FROM vehiculo_accidente va
WHERE (va.gravedad_accidente LIKE '%MUERTO%' OR va.gravedad_accidente LIKE '%HERIDO%')
  AND va.edad_vehiculo >= 0
GROUP BY rango_antiguedad
ORDER BY rango_antiguedad ASC;