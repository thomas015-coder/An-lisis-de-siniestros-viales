# Análisis de siniestros viales

En el presente repositorio se hace la construcción de gráficas y pruebas de hipótesis respectivas para obtener la información necesaria con la que se resolverá la pregunta de investigación planteada "¿Cómo se asocian el tipo, la marca y la antigüedad de los vehículos involucrados en siniestros viales con la probabilidad de fatalidad (siniestro con muertos frente a con heridos) en Colombia entre 2022 y 2026?", sin embargo todos los resultados generados por los scripts pueden ser utilizados en otro tipo de investigaciones futuras en las cuales se vean involucradas las bases de datos usadas y sus respectivas variables.

## Réplica

Para hacer la respectiva réplica de los datos obtenidos en el repositorio sera necesario seguir la siguiente lista de pasos, teniendo en cuenta antes que se deberan tener todas las librerias y paquetes en las versiones mencionadas es en el [Archivo de requerimientos](requeriments.txt):

### 1. Clonar el repositorio:
```git clone https://github.com/thomas015-coder/An-lisis-de-siniestros-viales.git```

### 2. Creación de la base de datos:
Se debe ejecutar todo el [Script.sql](sql/base_datos_definitiva.sql), tener en cuenta que para su ejecución primeramente, en la interfaz de MySQL de su preferencia, debera cambiar los valores de "DBMS connection" a 0, así el script no tendra un tiempo máximo de ejecución, esto es necesario debido al gran tamaño de las bases de datos que fueron utilizadas, terminada la ejecución del script, se encontrara la base de datos "analsis_desiniestros_viales" y sus respectivas tablas con los datos que se almacenan en los archivos [.csv](datos/), .

### 3. Ejecución de R:

Antes de ejecutar el [Script.R](R/Siniestros.R) se deben organizar las variables de entorno de R, se replicara la estructura del [.Renviron](R/.Renviron.examples), crear el suyo propio en la respectiva carpeta de R y reeemplazar las variables de entorno segun se indica en el archivo.
Con lo anterior organizado bastara con ejecutar todo el archivo de R, linea por linea.

### 4. Ejecución de python:

Antes de correr el codigo que se encuentra en [Script.py](python/Siniestros.py), tambien se debe replicar la estructura de las variables de entorno que se que se encuntran en [.env](python/.env.examples), y asignar los valores que son solicitados por cada variable.
Concluido el apartado de variables de entorno podrá ejecutar el siguiente comando en la terminal y se ejecutara correctamente el script anteriormente mencionado.

  ```python pyhon/Siniestros.py ```

  ### Power BI:

Una vez ejecutados los scripts de SQL, R y Python, se deberá abrir el archivo `Analisis_Siniestros_Viales.pbix` en Power BI Desktop, teniendo instalado previamente [MySQL Connector/NET](https://dev.mysql.com/downloads/connector/net/).

Para garantizar una conexión de solo lectura, ejecutar en MySQL como administrador:

```sql
CREATE USER 'powerbi_lectura'@'localhost' IDENTIFIED BY 'SU_CONTRASEÑA';

GRANT SELECT ON analisis_siniestros_viales.*
TO 'powerbi_lectura'@'localhost';
```

En Power BI, dirigirse a `Home > Transform data > Data source settings > Edit Permissions` y configurar las credenciales del usuario creado, teniendo en cuenta el servidor y la base de datos de su configuración local.

Finalmente, seleccionar `Refresh` para actualizar los datos y visualizar los resultados en las cuatro páginas del informe.
