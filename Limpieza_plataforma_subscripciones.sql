										-- Limpieza de datos --

-- Visualizacion inicial de la tabla --

SELECT * 
FROM pagos;

--  Cambiar al formato type correcto valido para cada columna --

ALTER TABLE pagos MODIFY COLUMN importe decimal(10,2);
ALTER TABLE pagos MODIFY COLUMN fecha_cobro DATE;
ALTER TABLE planes MODIFY COLUMN Precio_mensual decimal(10,2);
ALTER TABLE subscripciones MODIFY COLUMN Fecha_Inicio DATE;
ALTER TABLE usuarios MODIFY COLUMN Fecha_registro DATE;
ALTER TABLE pagos MODIFY COLUMN estado VARCHAR(100);
ALTER TABLE planes MODIFY COLUMN Nombre_Plan VARCHAR(100);
ALTER TABLE usuarios MODIFY COLUMN Pais VARCHAR(100);
ALTER TABLE usuarios MODIFY COLUMN Dispositivo_principal VARCHAR(100);

 -- Se han observado errores de nombre en las tablas y columnas, se procede a corregir --
    
RENAME TABLE subscripciones to suscripciones;
ALTER TABLE suscripciones
		RENAME COLUMN Id_Subscipcion TO Id_Suscripcion;
ALTER TABLE pagos
		RENAME COLUMN Id_Subscripcion TO Id_Suscripcion;

/* El generador de datos no permite poner una formula para que el cobro sea relacionado con la precontartacion de suscripcion.
Mediante estas consulata se areglara el problema*/
-- Se desactiva temporalmente el modo seguro para poder actualizar sin cláusula WHERE

SET SQL_SAFE_UPDATES = 0;

UPDATE pagos 
JOIN suscripciones ON pagos.Id_Suscripcion = suscripciones.Id_Suscripcion
SET pagos.Fecha_cobro = DATE_SUB(suscripciones.Fecha_Inicio, INTERVAL FLOOR(1 + RAND() * 15) DAY);

SET SQL_SAFE_UPDATES = 1;

-- Verificamos que ha funccionado aunge no habido ningun error --

SELECT 
Id_Pago, 
Fecha_cobro, 
Fecha_Inicio,
DATEDIFF(suscripciones.Fecha_Inicio, pagos.Fecha_cobro) AS dias_antelacion
FROM pagos 
JOIN suscripciones 
	ON pagos.Id_Suscripcion = suscripciones.id_suscripcion;
        
-- Cuadrar el importe de cada pago con el precio mensual --
-- Verificacion inicial con resulatdo negativo. precio_mensual distincto a importe --


SELECT 
Id_Pago, 
Nombre_Plan, 
Precio_mensual, 
Importe
FROM pagos 
JOIN suscripciones ON pagos.Id_Suscripcion = suscripciones.Id_Suscripcion
JOIN planes ON suscripciones.Id_Plan = planes.Plan_Id;

-- Pasos de cambio --

-- Se desactiva temporalmente el modo seguro --

SET SQL_SAFE_UPDATES = 0;

-- SE actualiza el Importe de cada pago con el Precio_mensual del plan contratado --
UPDATE pagos 
JOIN suscripciones ON pagos.Id_Suscripcion = suscripciones.Id_Suscripcion
JOIN planes ON suscripciones.Id_Plan = planes.Plan_Id
SET pagos.Importe = planes.Precio_mensual;

-- Se activa el modo seguro --

SET SQL_SAFE_UPDATES = 1;

/* Cuadrar la Fecha_Inicio con la Fecha_registro del usuario: Asegurar de que nadie se suscriba antes de haberse registrado en la plataforma.*/

-- Verificacion preliminar --
SELECT 
    suscripciones.Usuario_Id, 
    Fecha_Inicio,
    fecha_registro
FROM suscripciones 
JOIN usuarios ON suscripciones.Usuario_Id = Usuarios.Usuario_Id
where Fecha_Inicio=Fecha_registro;


-- Estandizar los nombres de las columanas con snake_case--

ALTER TABLE pagos
RENAME COLUMN Id_Pago to id_pago,
RENAME COLUMN Id_Suscripcion to id_suscripcion;

ALTER TABLE planes
RENAME COLUMN Plan_Id to plan_id,
RENAME COLUMN Nombre_Plan TO nombre_plan,
RENAME COLUMN Precio_mensual TO precio_mensual;

ALTER TABLE suscripciones
RENAME COLUMN Id_Suscripcion TO id_suscripcion,
RENAME COLUMN Usuario_Id TO usuario_id,
RENAME COLUMN Id_Plan TO id_plan,
RENAME COLUMN Fecha_Inicio TO fecha_inicio;

ALTER TABLE usuarios
RENAME COLUMN Usuario_Id TO usuario_id,
RENAME COLUMN Pais TO pais,
RENAME COLUMN Fecha_registro TO fecha_registro,
RENAME COLUMN Dispositivo_principal TO dispositivo_principal,
RENAME COLUMN Edad TO edad;

--  Consulta disgnostico para espacios ocultos --

SELECT 
estado
FROM pagos
WHERE length(ESTADO) != length(TRIM(estado));

SELECT 
nombre_plan
FROM planes
WHERE length(nombre_plan) != length( trim(nombre_plan));

SELECT 
pais,
dispositivo_principal
FROM usuarios
WHERE length(pais) != length(trim(pais))
OR length(dispositivo_principal) != length(trim(dispositivo_principal));

-- Verificar si existen errores tipograficos --

SELECT 
estado
FROM pagos;

SELECT 
nombre_plan
FROM planes;

SELECT
pais,
COUNT(*)
FROM usuarios
GROUP BY pais;

SELECT
dispositivo_principal,
COUNT(*)
FROM usuarios
GROUP BY dispositivo_principal;

-- Consulata para detectar si una misma plabra esta escrita mediante varias combinaciones de mayuscula y minuscula --

SELECT 
LOWER(pais) AS palabra_base,
COUNT(DISTINCT BINARY pais) AS variantes_distintas,
GROUP_CONCAT(DISTINCT BINARY pais SEPARATOR ' | ') AS ejemplos
FROM usuarios
GROUP BY LOWER(pais)
HAVING COUNT(DISTINCT BINARY pais) > 1;

SELECT
LOWER(nombre_plan) as palabra_base,
count(DISTINCT BINARY nombre_plan) as variantes_diferentes,
GROUP_CONCAT( DISTINCT BINARY nombre_plan SEPARATOR ' | ') AS ejemplo
FROM planes
GROUP BY LOWER(nombre_plan)
HAVING COUNT( DISTINCT BINARY nombre_plan)>1;
    
SELECT
LOWER(dispositivo_principal) AS EJEMPLO,
COUNT(DISTINCT BINARY dispositivo_principal) as diferente,
GROUP_CONCAT( DISTINCT BINARY dispositivo_principal SEPARATOR ' | ') AS EJEMPLO2
FROM usuarios
GROUP BY LOWER(dispositivo_principal)
HAVING COUNT(DISTINCT BINARY dispositivo_principal)>1;

-- Consulatas pra identificar duplicados --

SELECT
COUNT(DISTINCT id_pago)
FROM PAGOS;

SELECT
COUNT(DISTINCT id_suscripcion)
FROM PAGOS;

SELECT
COUNT(DISTINCT id_suscripcion),
COUNT(DISTINCT usuario_id)
FROM suscripciones;

-- Verificar si hay usuarios con suscripcion al mismo dia --

SELECT 
usuario_id,
fecha_inicio,
COUNT(*) AS mismo
FROM suscripciones
GROUP BY usuario_id, fecha_inicio
HAVING COUNT(*)>1;

-- Se añade una columna fecha_cancelacion para reflajar los pagos fallidos --

SELECT *
FROM SUSCRIPCIONES;

-- La Columna fecha_cancelacion permitie valores NULL para los activos --
ALTER TABLE suscripciones 
ADD COLUMN fecha_cancelacion DATE NULL;

SET SQL_SAFE_UPDATES = 0;
-- Cancelaciones por IMPAGO (80% de los que tienen algún pago fallido se dan de baja entre 5 y 20 días después del inicio) --
UPDATE suscripciones 
JOIN pagos ON suscripciones.id_suscripcion = pagos.id_suscripcion
SET suscripciones.fecha_cancelacion = DATE_ADD(suscripciones.fecha_inicio, INTERVAL FLOOR(5 + RAND() * 15) DAY)
WHERE pagos.estado = 'fallido' AND RAND() < 0.80;

-- Cancelaciones VOLUNTARIAS (20% de los que pagaron bien se dan de baja entre 30 y 365 días después) --
UPDATE suscripciones 
SET suscripciones.fecha_cancelacion = DATE_ADD(suscripciones.fecha_inicio, INTERVAL FLOOR(30 + RAND() * 335) DAY)
WHERE suscripciones.fecha_cancelacion IS NULL AND RAND() < 0.20;
SET SQL_SAFE_UPDATES = 1;

SELECT 
FECHA_CANCELACION
FROM suscripciones;

-- Verificar NULL --

SELECT 
id_pago,
id_suscripcion,
fecha_cobro,
importe,
estado
FROM pagos
WHERE
id_pago IS NULL OR
id_suscripcion IS NULL OR
fecha_cobro IS NULL OR
importe IS NULL OR
estado IS NULL;

SELECT 
plan_id,
nombre_plan,
precio_mensual
FROM planes
WHERE
plan_id IS NULL OR
nombre_plan IS NULL OR
precio_mensual IS NULL;

SELECT
id_suscripcion,
usuario_id,
id_plan,
fecha_inicio,
fecha_cancelacion
FROM suscripciones
WHERE
fecha_cancelacion IS NULL;

-- Verificaciones logicas restantes--

-- Edades negativas--

SELECT*
FROM usuarios
WHERE edad<18;

-- Verificacion importes coinciden con el cobro --

SELECT 
importe,
id_plan,
precio_mensual,
CASE WHEN importe=precio_mensual THEN 1 ELSE 0
END AS verificacion
FROM PAGOS
JOIN suscripciones
	ON pagos.id_suscripcion = suscripciones.id_suscripcion
JOIN planes
	ON suscripciones.id_plan= planes.plan_id;
    
-- Valores extremos en palnes (mas, menos o distinto a lo estipulado)--

SELECT importe
FROM PAGOS
WHERE IMPORTE >62.99;

SELECT importe
FROM PAGOS
WHERE IMPORTE <25.99;

SELECT importe
FROM PAGOS
WHERE IMPORTE !=43.99;