# Análisis Integral de Plataforma de Suscripciones (SaaS) – SQL & Power BI

Proyecto End-to-End de Análisis de Datos centrado en evaluar el ciclo de vida del cliente (Customer Lifecycle), la evolución de ingresos recurrentes, la retención por cohortes y la efectividad de cobros en un modelo de negocio por suscripción. El objetivo es transformar datos crudos (raw data) en hallazgos accionables para optimizar la captación, reducir el churn y maximizar la rentabilidad.

## Stack Tecnológico
- Base de Datos y Consultas: MySQL 8.0+ (CTEs, CTEs Recursivos, Window Functions, vistas analíticas).
- Visualización y Business Intelligence: Power BI Desktop (modelado relacional, formato condicional y marcadores interactivos).
- Generación de Datos Sintéticos: Mockaroo (diseño de esquema relacional con integridad referencial y simulación de anomalías).

## Arquitectura de Datos

El modelo está estructurado bajo un esquema relacional diseñado desde cero para simular la operativa real de una plataforma SaaS multi-país con tres niveles de suscripción (Básico, Pro y Empresa):

Tablas de Dimensiones:
- usuarios: perfil demográfico (usuario_id, pais, edad, dispositivo_principal, fecha_registro).
- planes: catálogo de tarifas (plan_id, nombre_plan, precio_mensual).
  
Tablas de Hechos:
- suscripciones: historial contractual (id_suscripcion, usuario_id, id_plan, fecha_inicio, fecha_cancelacion).
- pagos: registro transaccional de cobros (id_pago, id_suscripcion, fecha_cobro, importe, estado).
- Relaciones clave (PK / FK): Conexión 1:N entre usuarios → suscripciones, planes → suscripciones y suscripciones → pagos.

## Auditoría de Calidad y Limpieza de Datos (Data Cleaning)

- Antes de construir las métricas de negocio, se ejecutaron dos bloques específicos de limpieza de datos en SQL, el primero en un script separado limpieza_plataforma_subscripciones y el segundo dentro del script analisis_plataforma_suscripciones, para garantizar la integridad de los datos.
- Limpieza estandardizacion y auditoria de calidad transformando raw data inconsistente en una base de datos fiable. Esta primera limpieza utiliza tres reglas: tipado estricto y estandrdizado (snake_case para las tablas y cloumnas, conversion corecta de los tipos de datos), enriquecimiento lógico y simulación realista(como Mockaroo no permite cruzar reglas complejas entre tablas, fue necesario simular un programa de prepago para alinear las fechas de cobro) y auditoria de calidad (Comprobar espacios ocultos, duplicados, nulos y regals de negocio, mas de 18 años o importes fuera de rango).
- Detección de anomalías cronológicas: Se identificaron registros donde fecha_inicio era anterior a fecha_registro del usuario.
- Solución aplicada: Creación de la vista depurada suscripciones_limpias, aislando únicamente los contratos cronológicamente válidos sin alterar las tablas originales de la base de datos.

## Lógica Analítica y Métricas Calculadas (SQL)

El script SQL está organizado en cuatro bloques:

- Bloque 1

Análisis Individual: 

  Distribución demográfica por país y dispositivo, grupos etarios, detección de picos anuales de registro mediante funciones de ventana (OVER()), estructura de tarifas y permanencia media antes de baja.

- Bloque 2

Análisis Relacional: 

  Ingreso real neto por país y plan, usuarios registrados sin conversión, tasa de cancelación por segmento, recurrencia multi-suscripción, fricción en pasarela de pagos y ranking Customer Lifetime Value (LTV).

- Bloque 3

Auditoría e Integridad: 

  Verificación de consistencia temporal y cálculo de recuperación de cobros fallidos utilizando LEAD(). Bloque 1  Bloque 2 utilizan en el análisis la tabla cruda suscripciones.

- Bloque 4 

Analítica Avanzada:
- Cohort Retention Analysis (supervivencia al Mes 1, 3, 6 y 12).
- Expansion Revenue (Upgrades vs. Downgrades).
- Time-to-Value (TTV) desde el registro hasta la primera suscripción).
- Serie histórica de MRR (New, Retained y Churned) generada mediante un CTE Recursivo.
- Principio de Pareto (80/20) por facturación de países.
- Churn Voluntario vs. Involuntario (cancelaciones ocurridas dentro de los 15 días posteriores a un fallo de pago).
- Segmentación RFM (Recencia, Frecuencia y Valor Monetario) y estacionalidad.

**Hallazgos Clave**

1. Alta retención frente a agotamiento de captación: La retención promedio alcanza el 82,34 % al mes 12. Tras un fuerte impulso en 2024 y consolidación en 2025, el MRR nuevo cae al 0 % en 2026, dejando el negocio sostenido exclusivamente por la cartera histórica.
2. Concentración geográfica (Pareto 80/20): Apenas el 30,00 % de los países (liderados por China, Indonesia y Rusia) concentra el 80 % de la facturación total (40,71 mil € recaudados frente a 3,03 mil € perdidos por fallos).
3. Estacionalidad marcada: Julio repite como el mes pico de registros tanto en 2024 (55) como en 2025 (62).
4. Alto retorno de la recurrencia temprana: Aunque la mayoría de clientes realiza 1 solo pago (130 usuarios), los usuarios que alcanzan 2 o 3 pagos generan un volumen monetario acumulado igual o superior (5,8 mil € y 3,6 mil €).
5. Potencial de expansión y recuperación: El negocio registra más subidas de plan (52 upgrades) que bajadas (45 downgrades), y logra recuperar pagos fallidos en una media de 4,52 días.

**Recomendaciones Estratégicas**

 Reactivar el motor de adquisición: Priorizar inversión en marketing de captación y desarrollo de nuevas funcionalidades para revertir el estancamiento de MRR nuevo observado en 2026.

 Optimizar la pasarela de cobros (Smart Retries): Concentrar los ciclos de facturación y reintentos automáticos en los primeros días del mes y reforzar el seguimiento durante los primeros 5 días tras un fallo para reducir el churn involuntario.

 Foco en conversión temprana (Onboarding): Diseñar incentivos de retención entre el primer y segundo ciclo de facturación para acelerar el paso de los clientes de 1 pago hacia tramos de mayor LTV.

## Vista Previa del Dashboard (Power BI)


 ### Retención, Cohortes y Comparativa de Planes

Evalúa la supervivencia de clientes hasta el mes 12 mediante mapa de calor, los movimientos de Expansion Revenue, la brecha porcentual entre tarifas y la regla de Pareto (80/20).

![Retencion, Cohortes y Comparativa de palnes](power_bi/1.png)

### Métricas Demográficas

Analiza la distribución geográfica global, los grupos etarios predominantes (edad media de 48,26 años) y el uso de dispositivos (Mobile, Desktop, Tablet) en los 10 mercados principales.

![Metricas demograficas](power_bi/2.png)

### Análisis de Ingresos y MRR

Desglosa la composición de ingresos por país y plan, el Top 20 de clientes por LTV acumulado y la evolución mensual del MRR (2024–2026).

![Analisis Ingresos](power_bi/3.png)

### Análisis de Registros, Modelo RFM y Time-to-Value

Combina la estacionalidad mensual de registros, la recencia de pagos, los días promedio hasta la primera suscripción por país y el contraste entre frecuencia de pago e ingresos acumulados.


![Analisis registro](power_bi/4.png)

### Rendimiento de Altas y Cobros por Momento del Mes

Identifica en qué tramos del calendario (inicio, quincena, fin o resto de mes) se maximiza la tasa de éxito de cobros y la retención de nuevas altas, junto con los KPIs de recuperación de pagos.

![Rendimientos de Alta y Cobros ](power_bi/5.png)

![Rendimientos de Alta y Cobros ](power_bi/5a.png)

### Churn y Análisis de Pagos

Cruza las tasas de cancelación por plan y dispositivo con el volumen de transacciones exitosas vs. fallidas (92,9 % vs. 7,1 %) por país para detectar puntos de fuga evitables.

![Churn y Analisis de Pagos](power_bi/6.png)
![Churn y Analisis de Pagos](power_bi/6a.png)

## Archivos del Repositorio

- limpiaza_plataforma_subscripciones.sql : script completo en MySQL con la primera fase de estandarizacion, verificación de coherencia y limpieza de datos.
- analisis_plataforma_suscripciones.sql – Script completo en MySQL con limpieza de datos, auditoría de calidad y creación de vistas analíticas.
- dashboard_plataforma_suscripciones.pdf – Exportación completa de las 6 páginas del informe interactivo desarrollado en Power BI.
- plataforma_suscripciones.pdf
