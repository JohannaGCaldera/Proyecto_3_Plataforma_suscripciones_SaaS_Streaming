						-- Analisis schema plataforma_subscripciones --
                       
-- 1. Análisis Individual --

/* Volumen y demografía: Cuántos usuarios totales hay registrados y cuál es 
su distribución por país y dispositivo principal */

-- Usuarios registrados --
SELECT 
COUNT(usuario_id)
FROM usuarios;

-- Dispositivo por cada pais y numero usuarios por cada --

SELECT
pais,
SUM(CASE WHEN dispositivo_principal = 'mobile' THEN 1 ELSE 0 END) AS total_mobile,
SUM(CASE WHEN dispositivo_principal = 'tablet' THEN 1 ELSE 0 END) AS total_tablet,
SUM(CASE WHEN dispositivo_principal = 'desktop' THEN 1 elSE 0 END) AS total_desktop
FROM usuarios
GROUP BY pais
ORDER BY pais;

-- Identificar dispositivo principal --

CREATE OR REPLACE VIEW dispositivos_pais AS

WITH PRIMERO AS
(
SELECT
pais,
SUM(CASE WHEN dispositivo_principal = 'mobile' THEN 1 ELSE 0 END) AS total_mobile,
SUM(CASE WHEN dispositivo_principal = 'tablet' THEN 1 ELSE 0 END) AS total_tablet,
SUM(CASE WHEN dispositivo_principal = 'desktop' THEN 1 elSE 0 END) AS total_desktop
FROM usuarios
GROUP BY pais
ORDER BY pais
)
SELECT
pais,
total_mobile,
total_tablet,
total_desktop,
CASE
	WHEN total_mobile>= total_tablet AND total_mobile>= total_desktop THEN 'mobile'
	WHEN total_tablet>=total_mobile AND total_tablet>=total_desktop THEN 'tablet'
    ELSE 'desktop'
    END AS dispositivo_principal
FROM primero
ORDER BY 
total_mobile DESC,
total_tablet DESC,
total_desktop DESC;

/* Rangos de edad: Cuál es la edad mínima, máxima y promedio de los usuarios, y 
cómo se distribuyen por grupos etarios (18-25, 26-40, 41-60, >60)? */

CREATE OR REPLACE VIEW rango_edad_global AS

SELECT
MAX(edad) AS edad_maxima,
MIN(edad) AS edad_minima,
ROUND(AVG(edad), 2) AS media_edad,
SUM(CASE WHEN edad BETWEEN 18 AND 25 THEN 1 ELSE 0 END) AS rango_18_25, 
SUM(CASE WHEN edad BETWEEN 26 AND 40 THEN 1 ELSE 0 END) AS rango_26_40,
SUM(CASE when edad BETWEEN 41 AND 60 THEN 1 ELSE 0 END) AS rango_41_60,
SUM(CASE WHEN edad > 60 THEN 1 ELSE 0 END) AS rango_mas_60
FROM usuarios;

CREATE OR REPLACE VIEW rango_edad_pais AS

SELECT
pais,
MAX(edad) AS edad_maxima,
MIN(edad) AS edad_minima,
ROUND(AVG(edad), 2) AS prometido_edad,
SUM(CASE WHEN edad BETWEEN 18 AND 25 THEN 1 ELSE 0 END) AS rango_18_25, 
SUM(CASE WHEN edad BETWEEN 26 AND 40 THEN 1 ELSE 0 END) AS rango_26_40,
SUM(CASE when edad BETWEEN 41 AND 60 THEN 1 ELSE 0 END) AS rango_41_60,
SUM(CASE WHEN edad > 60 THEN 1 ELSE 0 END) AS rango_mas_60
FROM usuarios
GROUP BY pais;

/* Evolución de registros: Cuántos usuarios se registraron por año y mes? 
Cuál fue el mes pico de adquisición?*/

CREATE OR REPLACE VIEW  usuarios_anual_pico AS

WITH primero AS
(
SELECT
MONTH(fecha_registro) AS mes,
COUNT(usuario_id) AS TOTAL_USUARIO,
COUNT(CASE WHEN fecha_registro BETWEEN '2025-01-01' AND '2025-12-31' THEN 1 END) AS usuarios_2025,
COUNT(CASE WHEN fecha_registro BETWEEN '2024-01-01' AND '2024-12-31' THEN 1 END) AS usuarios_2024
FROM usuarios
WHERE YEAR(fecha_registro) in (2024,2025)
GROUP BY mes
ORDER BY mes
)
SELECT 
usuarios_2025,
usuarios_2024,
total_usuario,
mes,
CASE WHEN usuarios_2025= max(usuarios_2025) OVER() THEN 'PICO_2025' ELSE'-' END AS pico_2025,
CASE WHEN USUARIOS_2024= max(usuarios_2024) OVER() THEN 'PICO_2024' ELSE '-' END AS pico_2024
FROM primero
ORDER BY mes
;

/* Qué planes existen, cuáles son sus precios mensuales y cuál es la diferencia porcentual 
de precio entre el plan Básico, Pro y Empresa?*/

CREATE OR REPLACE VIEW planes_diferencias_porcentuales AS

WITH PRIMERO AS
(
SELECT

MAX(CASE WHEN nombre_plan = 'basico' THEN precio_mensual END) AS precio_base,
MAX(CASE WHEN nombre_plan = 'pro' THEN precio_mensual END) AS base_1,
MAX(CASE WHEN nombre_plan = 'empresa' THEN precio_mensual END) AS base_2
FROM planes
)
SELECT
ROUND((base_1- precio_base)/NULLIF(precio_base, 0) *100.0, 2) AS porcentaje_pro_basico,
ROUND((base_2- base_1)/NULLIF(base_1, 0)*100, 2) AS porcentaje_empresa_pro,
ROUND((base_2- precio_base)/NULLIF(precio_base, 0)*100, 2) AS porcentaje_empresa_basico
FROM primero
;

/* Cuántas suscripciones históricas existen, cuántas siguen activas 
(fecha_cancelacion vacía) y cuántas han sido canceladas?*/

CREATE OR REPLACE VIEW suscripciones AS

SELECT 
COUNT(id_suscripcion) AS total_numero_suscipciones,
COUNT(CASE WHEN fecha_cancelacion IS NULL THEN 1 END) AS activos,
Count(CASE WHEN fecha_cancelacion IS NOT NULL THEN 1 END) AS cancelaciones
FROM 
suscripciones;

-- Cuántas suscripciones se han contratado por cada id_plan --

CREATE OR REPLACE VIEW  suscripciones_por_id AS

SELECT 
id_plan,
COUNT(id_suscripcion) AS numero_suscrpciones
FROM 
suscripciones
GROUP BY id_plan
ORDER BY id_plan ASC;

/*Para las suscripciones canceladas, 
¿cuál es el tiempo promedio de permanencia en días antes de darse de baja?*/


CREATE OR REPLACE VIEW PERMANENCIA_SUSCRIPTOR_ANTE_BAJA AS 

SELECT 
id_suscripcion,
usuario_id,
fecha_inicio,
DATEDIFF(fecha_cancelacion, fecha_inicio) AS diferencia
FROM
suscripciones
WHERE fecha_cancelacion IS NOT NULL;

CREATE OR REPLACE VIEW prometido_antes_baja AS

SELECT 
id_plan,
ROUND(AVG(DATEDIFF(fecha_cancelacion, fecha_inicio)), 2) AS prometido_diferencia_dias
FROM
suscripciones
WHERE fecha_cancelacion IS NOT NULL
GROUP BY  id_plan;

/*Cuál es el total de transacciones registradas y qué porcentaje corresponde a cobros
 "pagado" frente a "fallido"?*/
 
 CREATE OR REPLACE VIEW pagado_vs_fallido AS
 
 WITH primero AS
 (
 SELECT 
 COUNT(id_pago) as pagos_totales,
 COUNT(CASE WHEN estado = 'pagado' THEN 1 END) AS pagados,
 COUNT(CASE WHEN estado= 'fallido' THEN 1 END) AS fallidos
 FROM pagos
)
SELECT 
pagos_totales,
ROUND((pagados*100.0)/NULLIF(pagos_totales, 0), 2) AS porcentaje_pagados,
ROUND((fallidos*100.0)/NULLIF(pagos_totales, 0), 2) AS porcentaje_fallidos
FROM primero;

/*Cuál es el importe total recaudado (solo "pagado") y cuánto dinero 
se ha dejado de percibir por pagos "fallido"?*/

CREATE OR REPLACE VIEW importe_pagado_vs_fallido AS

SELECT
ROUND(COALESCE(SUM(CASE WHEN estado = 'pagado' THEN importe END), 0), 2) AS importe_ganado,
ROUND(COALESCE(SUM(CASE WHEN estado = 'fallido' THEN importe END), 0),2)  AS importe_perdido
FROM pagos;

-- Cuántos cobros se han realizado por cada tarifa (25.99, 43.99, 62.99)?

CREATE OR REPLACE VIEW cobros_por_tarifa AS

SELECT
COUNT(CASE WHEN importe= 25.99 THEN 1 END) AS numeros_basico,
COUNT(CASE WHEN importe= 43.99 THEN 1 END) AS numeros_pro,
COUNT(CASE WHEN importe= 62.99 THEN 1 END) AS numeros_empresa
FROM pagos;

-- 2. Análisis Relacional en Conjunto --

-- Cuánto ingreso real (estado = 'pagado') ha generado cada nombre_plan desglosado por país? --

CREATE OR REPLACE VIEW ingreso_real AS

SELECT
usuarios.pais,
planes.nombre_plan,
ROUND(SUM(pagos.importe), 2)  AS ingreso_real
FROM pagos
INNER JOIN suscripciones
	ON pagos.id_suscripcion= suscripciones.id_suscripcion
INNER JOIN usuarios
	ON suscripciones.usuario_id= usuarios.usuario_id
INNER JOIN planes
	ON planes.plan_id = suscripciones.id_plan
WHERE pagos.estado= 'pagado'
GROUP BY usuarios.pais,
planes.nombre_plan;

/* Usuarios sin suscripción (Oportunidad de conversión): 
Qué usuarios registrados en usuarios nunca han contratado una suscripción */

CREATE OR REPLACE VIEW registrados_sin_suscripcion AS

SELECT
usuarios.usuario_id,
suscripciones.id_suscripcion 
FROM usuarios
LEFT JOIN suscripciones
	ON usuarios.usuario_id= suscripciones.usuario_id
WHERE suscripciones.id_suscripcion IS NULL;

/*Tasa de cancelación (Churn) por segmento: 
Qué porcentaje de cancelación tiene cada plan y qué dispositivo principal presentan
 los usuarios que más cancelan?*/
 
 CREATE OR REPLACE VIEW churn_segmento AS 
 
 SELECT
 COUNT(id_suscripcion) AS total_sub,
 COUNT(CASE WHEN fecha_cancelacion IS NOT NULL THEN 1 END) AS cancelaciones,
 ROUND((COUNT(CASE WHEN id_plan =1 AND suscripciones_limpias.fecha_cancelacion IS NOT NULL THEN 1 END))/NULLIF(COUNT(CASE WHEN id_plan= 1 THEN 1 END), 0) * 100.0 ,2) AS porciento_basico_cancelacion,
 ROUND((COUNT(CASE WHEN ID_PLAN = 2 AND suscripciones_limpias.fecha_cancelacion IS NOT NULL THEN 1 END))/NULLIF(COUNT(CASE WHEN id_plan= 2 THEN 1 END), 0) * 100.0, 2) AS porciento_pro_cancelacion,
 ROUND((COUNT(CASE WHEN id_plan =3 AND suscripciones_limpias.fecha_cancelacion IS NOT NULL THEN 1 end))/NULLIF(COUNT(CASE WHEN id_plan= 3 THEN 1 END), 0) *100.0, 2) AS porciento_empresa_cancelacion,
 dispositivo_principal AS dispositivo
 FROM suscripciones_limpias
	LEFT JOIN usuarios
    ON suscripciones_limpias.usuario_id=usuarios.usuario_id
GROUP BY dispositivo_principal
ORDER BY  cancelaciones DESC
;

/*Recurrencia y multi-suscripción: Cuántos usuarios han tenido más de una suscripción 
a lo largo del tiempo (renovaciones, cambios de plan o reactivaciones )?*/

CREATE OR REPLACE VIEW suscrupciones_usuario AS

SELECT 
usuario_id,
count(id_suscripcion) AS numero_suscripciones
FROM suscripciones
WHERE id_suscripcion IS NOT NULL
GROUP BY usuario_id
HAVING count(id_suscripcion) >1 ;

SELECT COUNT(*) AS usuarioscon_mas_una_suscripcion
FROM 
(
SELECT usuario_id
FROM suscripciones
WHERE id_suscripcion IS NOT NULL
GROUP BY usuario_id
HAVING COUNT(id_suscripcion) > 1
) AS subconsulta;

/* Fricción en pagos: Qué planes, países o dispositivos concentran la mayor
 tasa de pagos "fallido"?*/
 
 CREATE OR REPLACE VIEW tasa_pagos_fallidos AS
 
 SELECT
suscripciones.id_plan,
usuarios.pais,
usuarios.dispositivo_principal,
COUNT(CASE WHEN estado = 'fallido' THEN 1 END) AS numero_pagos_fallidos,
COUNT( estado) AS pagos_fallidos_y_pagados,
ROUND(((COUNT(CASE WHEN estado = 'fallido' THEN 1 END))/NULLIF(COUNT(estado), 0)*100), 2) AS porcentaje_fallidos
FROM PAGOS
JOIN suscripciones
	ON pagos.id_suscripcion = suscripciones.id_suscripcion
JOIN  usuarios
	on suscripciones.usuario_id= usuarios.usuario_id
GROUP BY
suscripciones.id_plan,
usuarios.pais,
usuarios.dispositivo_principal
ORDER BY porcentaje_fallidos DESC
;

/*Top clientes (LTV básico): Quiénes son los 20 usuarios que mayor ingreso acumulado han 
aportado a la plataforma?*/

CREATE OR REPLACE VIEW LTV_basico AS

SELECT
usuario_id,
ROUND(SUM(importe), 2) AS ingreso_acumulado
FROM pagos
JOIN suscripciones
	ON pagos.id_suscripcion= suscripciones.id_suscripcion
WHERE estado= 'pagado' AND importe IS NOT NULL
GROUP BY usuario_id
ORDER BY ingreso_acumulado DESC
LIMIT 20;

-- 3. Auditoría de Calidad y Anomalías --

/* Inconsistencia de precios: ¿Existen registros en pagos donde el importe cobrado no coincida con el 
Precio_mensual del plan asociado a esa id_suscripcion? (resultado 0 filas - integridad de precios verificada)*/

SELECT 
pagos.id_suscripcion,
pagos.importe,
suscripciones.id_plan
FROM pagos
JOIN suscripciones
	ON pagos.id_suscripcion= suscripciones.id_suscripcion
JOIN planes
	ON suscripciones.id_plan= planes.plan_id
WHERE pagos.importe <> planes.Precio_mensual 
;

/* Cronología imposible (Registro vs. Suscripción): Hay suscripciones cuya fecha_inicio sea anterior 
a la fecha_registro del usuario?*/

/* Con la sigunte consulta se constata un erro en los base de tatos. Resultado 
en negativo que indica incongruencia entre frecha_inicio que es anterio a la de registro*/
SELECT
suscripciones.id_suscripcion,
usuarios.fecha_registro,
suscripciones.fecha_inicio,
DATEDIFF(suscripciones.fecha_inicio, usuarios.fecha_registro) AS diferencia
FROM suscripciones
JOIN usuarios
	ON suscripciones.usuario_id= usuarios.usuario_id
WHERE suscripciones.fecha_inicio< usuarios.fecha_registro
ORDER BY diferencia ASC
;

/* Consulta que verifica la congruencia y correlacion de todas las fechas. Se develven 533 registros en inicio_antes_registro y 0 en resto. Se confirman 
las incongrunecias de los registros anteriores . Se consulata un interval de 15 dias porque asi se establece desde el principio en limpieza de base de dados a la 
creacion de la fecha de pago. */

SELECT
COUNT(*) AS total_pagos_revisados,
COUNT(CASE WHEN suscripciones.fecha_inicio < usuarios.fecha_registro THEN 1 END) AS inicio_antes_registro,
COUNT(CASE WHEN pagos.fecha_cobro < DATE_SUB(suscripciones.fecha_inicio, INTERVAL 15 DAY) THEN 1 END) AS cobro_anticipado_mas_1_dia,
COUNT(CASE WHEN suscripciones.fecha_cancelacion IS NOT NULL AND suscripciones.fecha_cancelacion < suscripciones.fecha_inicio THEN 1 END) AS baja_antes_inicio,
COUNT(CASE WHEN suscripciones.fecha_cancelacion IS NOT NULL AND pagos.fecha_cobro > suscripciones.fecha_cancelacion THEN 1 END) AS cobro_despues_baja
FROM pagos
INNER JOIN suscripciones
    ON pagos.id_suscripcion = suscripciones.id_suscripcion
INNER JOIN usuarios 
    ON suscripciones.usuario_id = usuarios.usuario_id;
    
-- Ceracion de una version limpia (en Views) sin los registros erroneos pero guardando esta version de tabla. --

CREATE OR REPLACE VIEW suscripciones_limpias AS

SELECT
suscripciones.*
FROM suscripciones
INNER JOIN usuarios
    ON suscripciones.usuario_id = usuarios.usuario_id
WHERE suscripciones.fecha_inicio >= usuarios.fecha_registro;

/* Recuperación de cobros fallidos: Cuando un pago falla para una suscripción, 
¿cuántos días tarda en registrarse un cobro exitoso posterior para esa misma suscripción?*/

CREATE OR REPLACE VIEW cobros_recuperados AS

WITH primero AS
(
SELECT 
id_suscripcion,
id_pago,
fecha_cobro,
estado,
LEAD(fecha_cobro) OVER(	PARTITION BY id_suscripcion
				ORDER BY fecha_cobro ASC, id_pago ASC) AS segundo_intento,
LEAD(estado) OVER(
	PARTITION BY id_suscripcion
    ORDER BY fecha_cobro ASC, id_pago) AS estado_segundo_intento
FROM pagos
)
SELECT 
COUNT(*) cobros_recuperados,
ROUND(AVG(DATEDIFF(segundo_intento, fecha_cobro)), 2) AS numero_dias,
ROUND(MAX(DATEDIFF(segundo_intento, fecha_cobro)), 2) AS maximo_dias,
ROUND(MIN(DATEDIFF(segundo_intento, fecha_cobro)), 2) AS minimo_dia
FROM primero
WHERE estado= 'fallido'
AND estado_segundo_intento= 'pagado';

-- 4. Analítica Avanzada --


/*Análisis de Cohortes (Retención): Agrupando a los usuarios por su mes de fecha_registro o fecha_inicio,
 qué porcentaje sigue activo al mes 1, mes 3, mes 6 y mes 12?*/

CREATE OR REPLACE VIEW cohortes AS

WITH primero AS 
(
SELECT
DATE_FORMAT(fecha_inicio, '%Y-%m') AS cohorte,
ROUND(COUNT(*), 2) AS total,
ROUND(COUNT(CASE WHEN fecha_cancelacion>= DATE_ADD(fecha_inicio, INTERVAL 1 MONTH) OR fecha_cancelacion IS NULL THEN 1 END), 2) AS MES_1,
ROUND(COUNT(CASE WHEN fecha_cancelacion>= DATE_ADD(fecha_inicio, INTERVAL 3 MONTH) OR fecha_cancelacion IS NULL THEN 1 END), 2) AS MES_3,
ROUND(COUNT(CASE WHEN fecha_cancelacion>= DATE_ADD(fecha_inicio, INTERVAL 6 MONTH) OR fecha_cancelacion IS NULL THEN 1 END), 2) AS MES_6,
ROUND(COUNT(CASE WHEN fecha_cancelacion>= DATE_ADD(fecha_inicio, INTERVAL 12 MONTH) OR fecha_cancelacion IS NULL THEN 1 END), 2) AS MES_12
FROM suscripciones_limpias
GROUP BY DATE_FORMAT(fecha_inicio, '%Y-%m')

)
SELECT
cohorte,
total AS dimension_cohorte,
ROUND((mes_1/total)*100.0, 2) AS porcentaje_activo_mes1,
ROUND((mes_3/total)*100.0, 2) AS porcentaje_activo_mes3,
ROUND((mes_6/total)*100.0, 2) AS porcentaje_activo_mes6,
ROUND((mes_12/total)*100.0, 2) AS porcentaje_activo_mes12
FROM primero
ORDER BY cohorte;

-- Cuántos usuarios pasaron de un plan inferior a uno superior (expansion revenue) y cuántos bajaron de categoría? --

CREATE OR REPLACE VIEW planos_modificados AS

WITH primero AS
(
SELECT id_plan,
usuario_id,
LAG(id_plan) OVER(PARTITION BY usuario_id
					ORDER BY fecha_inicio, id_suscripcion) AS liniar_planes
FROM suscripciones_limpias
)
SELECT
COUNT(DISTINCT CASE WHEN id_plan< liniar_planes THEN usuario_id END) AS bajas_categoria,
COUNT(DISTINCT CASE WHEN id_plan >liniar_planes THEN usuario_id END) AS subidas_categoria
FROM primero;

/* Tiempo hasta la primera conversión (Time-to-Value): Cuántos días transcurren en promedio 
desde que un usuario se registra hasta que inicia su primera suscripción, segmentado por país y edad?*/

CREATE OR REPLACE VIEW time_to_value AS

WITH primero AS 
(
SELECT 
usuario_id,
fecha_inicio,
ROW_NUMBER() OVER( PARTITION BY usuario_id 
			ORDER BY fecha_inicio) AS primera_distinct
FROM suscripciones_limpias
)
SELECT
pais,
edad,
ROUND(AVG(DATEDIFF(primero.fecha_inicio, usuarios.fecha_registro )), 2) AS diferencia
FROM usuarios
INNER JOIN primero 
	ON primero.usuario_id = usuarios.usuario_id
WHERE  primero.primera_distinct =1 
GROUP BY usuarios.pais, usuarios.edad
ORDER BY usuarios.pais, usuarios.edad;


/* MRR (Monthly Recurring Revenue) histórico: Construir una serie temporal mensual calculando los ingresos 
recurrentes activos mes a mes, diferenciando MRR nuevo, MRR retenido y MRR perdido por cancelación.*/

CREATE OR REPLACE VIEW MMR AS

WITH RECURSIVE calendario AS
(
SELECT
DATE('2024-01-01') AS mes
UNION ALL
SELECT
DATE_ADD(mes, INTERVAL 1 MONTH)
FROM calendario
WHERE mes< '2026-12-01'
),
primero_new AS
(
-- MR New --
SELECT
DATE_FORMAT(fecha_inicio,'%Y-%m') AS fecha_consulta,
COUNT(suscripciones_limpias.id_suscripcion) AS nuevas_suscripciones,
SUM(CASE WHEN suscripciones_limpias.id_plan =3 THEN precio_mensual END) AS empresa,
SUM(CASE WHEN suscripciones_limpias.id_plan =2 THEN precio_mensual END) AS pro,
SUM(CASE WHEN suscripciones_limpias.id_plan =1 THEN precio_mensual END) AS basico,
ROUND(SUM(planes.precio_mensual), 2) AS total_new_mmr
FROM suscripciones_limpias
JOIN planes 
	ON suscripciones_limpias.id_plan= planes.plan_id
    GROUP BY DATE_FORMAT(fecha_inicio, '%Y-%m')
),
segundo_churn AS
(
-- MR cancelacione Churn --
SELECT
DATE_FORMAT(fecha_cancelacion,'%Y-%m') AS fecha_consulta,
COUNT(suscripciones_limpias.id_suscripcion) AS numero_susucripciones,
SUM(CASE WHEN suscripciones_limpias.id_plan =3 THEN precio_mensual END) AS empresa,
SUM(CASE WHEN suscripciones_limpias.id_plan =2 THEN precio_mensual END) AS pro,
SUM(CASE WHEN suscripciones_limpias.id_plan =1 THEN precio_mensual END) AS basico,
ROUND(SUM(planes.precio_mensual), 2) AS total_canceled_mmr
FROM suscripciones_limpias
JOIN planes 
	ON suscripciones_limpias.id_plan= planes.plan_id
WHERE suscripciones_limpias.fecha_cancelacion IS NOT NULL
GROUP BY DATE_FORMAT(fecha_cancelacion,'%Y-%m')

),
tercero_retenido AS
(
SELECT
calendario.mes,
ROUND(SUM(planes.Precio_mensual),2) AS total_retenido
FROM calendario
LEFT JOIN suscripciones_limpias
	ON suscripciones_limpias.fecha_inicio<calendario.mes
			AND (suscripciones_limpias.fecha_cancelacion IS NULL
            OR DATE_FORMAT(suscripciones_limpias.fecha_cancelacion, '%Y-%m')> DATE_FORMAT(calendario.mes, '%Y-%m'))
LEFT JOIN planes
	ON suscripciones_limpias.id_plan= planes.plan_id
GROUP BY calendario.mes
)

SELECT
DATE_FORMAT(calendario.mes,'%Y-%m') AS Mes,
COALESCE(total_new_mmr, 0) AS MRR_nuevo,
COALESCE(total_canceled_mmr, 0) AS MRR_churn,
COALESCE(total_retenido, 0) AS MRR_retenido
FROM calendario
LEFT JOIN primero_new 
    ON DATE_FORMAT(calendario.mes,'%Y-%m')= primero_new.fecha_consulta
LEFT JOIN segundo_churn 
    ON DATE_FORMAT(calendario.mes,'%Y-%m')= TRIM(segundo_churn.fecha_consulta)
LEFT JOIN tercero_retenido 
    ON calendario.mes= tercero_retenido.mes
ORDER BY calendario.mes;


/*Pareto de paises (80/20): ¿qué porcentaje de países 
 genera el 80% de la facturación total?*/
 
 CREATE OR REPLACE VIEW pareto AS
 
WITH primero AS
(
SELECT
usuarios.pais,
SUM(SUM(pagos.importe)) OVER(ORDER BY SUM(pagos.importe) DESC, usuarios.pais ASC) AS total_acumulado_pais,
SUM(SUM(pagos.importe)) OVER() AS total_facturado
FROM usuarios
JOIN suscripciones_limpias
	on usuarios.usuario_id= suscripciones_limpias.usuario_id
JOIN pagos
	ON suscripciones_limpias.id_suscripcion= pagos.id_suscripcion
WHERE pagos.estado= 'pagado'
GROUP BY usuarios.pais
),
segundo AS
(
SELECT
pais,
ROUND((total_acumulado_pais/ total_facturado )*100.0, 2) AS porcentaje_por_pais,
ROUND((COALESCE(LAG(total_acumulado_pais) OVER(ORDER BY total_acumulado_pais ASC), 0) / total_facturado) * 100.0, 2) AS porcentaje_anterior
FROM primero
)
SELECT
ROUND((COUNT(case when porcentaje_anterior < 80.00 then 1 end) / COUNT(pais))*100.0, 2) AS porcentaje_pareto_80_20
FROM segundo;

/* Churn Involuntario vs. Voluntario: Cruzar pagos (estado = 'fallido') con suscripciones (fecha_cancelacion). 
Qué porcentaje de cancelaciones ocurren pocos días después de un pago fallido 
(clientes que se van por problemas de tarjeta/banco, no por insatisfacción)?*/

CREATE OR REPLACE VIEW churn_voluntario_involuntario AS

SELECT 
COUNT(DISTINCT suscripciones_limpias.id_suscripcion) AS total_cancelaciones,
COUNT(DISTINCT CASE WHEN pagos.estado = 'fallido' AND DATEDIFF(suscripciones_limpias.fecha_cancelacion, pagos.fecha_cobro) BETWEEN 0 AND 15 
	THEN suscripciones_limpias.id_suscripcion END) AS total_churn_involuntario,
ROUND(COUNT(DISTINCT CASE WHEN pagos.estado = 'fallido' AND DATEDIFF(suscripciones_limpias.fecha_cancelacion, pagos.fecha_cobro) BETWEEN 0 AND 15 
	THEN suscripciones_limpias.id_suscripcion END) * 100.0 / NULLIF(COUNT(DISTINCT suscripciones_limpias.id_suscripcion), 0), 2) AS porcentaje_churn_involuntario
FROM suscripciones_limpias
LEFT JOIN pagos
    ON suscripciones_limpias.id_suscripcion = pagos.id_suscripcion
WHERE suscripciones_limpias.fecha_cancelacion IS NOT NULL;

/* Modelo RFM (Recencia, Frecuencia, Valor Monetario): Clasificar a
 los 1,000 usuarios según:
Recencia: Días desde su último pago exitoso.
Frecuencia: Cantidad total de pagos realizados.
Monetario: Suma total pagada.*/
 
 -- Recencia: Días desde su último pago exitoso. --
 
  CREATE OR REPLACE VIEW usuarios_por_recencia AS
 
 SELECT
 suscripciones_limpias.usuario_id,
 MAX(fecha_cobro) AS ultimo_dia, 
 DATEDIFF(CURDATE(), MAX(fecha_cobro)) AS diferencia_dias
 FROM pagos
 JOIN suscripciones_limpias
	on pagos.id_suscripcion = suscripciones_limpias.id_suscripcion
 WHERE pagos.estado = 'pagado'
 GROUP BY suscripciones_limpias.usuario_id
 ORDER BY diferencia_dias ASC
 ;
 
 /* Frecuencia: Cantidad total de pagos realizados 
 Monetario: Suma total pagada*/
 
 CREATE OR REPLACE VIEW usuarios_por_frecuencia AS
 
 SELECT 
 suscripciones_limpias.usuario_id,
 ROUND(SUM(pagos.importe), 2) AS suma_pagos,
 COUNT(pagos.importe) AS numero_pagos
 FROM pagos
 INNER JOIN suscripciones_limpias
	ON pagos.id_suscripcion = suscripciones_limpias.id_suscripcion
 WHERE estado= 'pagado'
 GROUP BY suscripciones_limpias.usuario_id;
 
 /* Análisis de Estacionalidad: En qué días del mes (quincena, fin de mes)
  hay mayor tasa de éxito en los cobros y mayor volumen de altas?*/
 
 CREATE OR REPLACE VIEW tasa_exito_cobros AS
 
 SELECT
 DAYOFMONTH(pagos.fecha_cobro) AS fecha_cobro,
 (SUM(CASE WHEN estado= 'pagado' THEN 1 ELSE 0 END) /COUNT(*))*100 AS tasa_de_exito
 FROM pagos
 GROUP BY DAYOFMONTH(pagos.fecha_cobro) 
 ORDER BY tasa_de_exito DESC;
 
CREATE OR REPLACE VIEW tasa_exito_anio as

SELECT
CASE
	WHEN DAYOFMONTH(fecha_cobro) BETWEEN 1 AND 5 THEN 'inicio_mes'
    WHEN DAYOFMONTH(fecha_cobro) BETWEEN 14 AND 16 THEN 'quincena'
    WHEN DAYOFMONTH(fecha_cobro) >=25 THEN 'fin_mes'
    ELSE 'resto_mes'
END AS tramos_mes,
 ROUND((SUM(CASE WHEN estado= 'pagado' THEN 1 ELSE 0 END) /COUNT(*))*100, 2) AS tasa_de_exito,
 COUNT(*) AS total_intentos
 FROM pagos
 GROUP BY tramos_mes
 ORDER BY tasa_de_exito DESC;

CREATE OR REPLACE VIEW tasa_exito_altas AS

SELECT
CASE
	WHEN DAYOFMONTH(fecha_inicio) BETWEEN 1 AND 5 THEN 'inicio_mes'
    WHEN DAYOFMONTH(fecha_inicio) BETWEEN 14 AND 16 THEN 'quincena'
    WHEN DAYOFMONTH(fecha_inicio) >= 25 THEN 'fin_mes'
    ELSE 'resto_mes'
END AS tramos_mes,
COUNT(*) AS volumen_altas,
ROUND((SUM( CASE WHEN fecha_cancelacion IS NULL THEN 1 ELSE 0 END)/COUNT(*))*100, 2)  AS tasa_inicios
FROM suscripciones_limpias
GROUP BY tramos_mes
ORDER BY tasa_inicios DESC;

/*Aislamiento de Variables (Multivariable): La edad influye realmente en el plan elegido, 
o es una correlación falsa explicada por el país (ej. países con usuarios más jóvenes que usan 
más mobile)?*/

CREATE OR REPLACE VIEW demografica AS

SELECT 
usuarios.pais,
CASE 
	WHEN usuarios.edad BETWEEN 18 AND 30 THEN 'Joven_18_30'
	WHEN usuarios.edad BETWEEN 31 AND 45 THEN 'Adulto_31_45'
	ELSE 'Senior_46+' 
END AS rango_edad,
suscripciones_limpias.id_plan,
COUNT(*) AS total_usuarios,
ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER ( PARTITION BY usuarios.pais, 
		CASE 
			WHEN usuarios.edad BETWEEN 18 AND 30 THEN 'Joven_18_30'
            WHEN usuarios.edad BETWEEN 31 AND 45 THEN 'Adulto_31_45'
            ELSE 'Senior_46+' 
END), 2) AS pct_dentro_pais_y_edad
FROM usuarios 
JOIN suscripciones_limpias  
	ON usuarios.usuario_id = suscripciones_limpias.usuario_id
GROUP BY usuarios.pais, rango_edad, suscripciones_limpias.id_plan
ORDER BY usuarios.pais, rango_edad, pct_dentro_pais_y_edad DESC;



