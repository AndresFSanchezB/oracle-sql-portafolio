-- =====================================================================
-- Level 3 - Functions
-- NVL, TO_CHAR, date arithmetic, ROUND, CASE.
-- Results were captured in Oracle AI Database 26ai Free.
-- =====================================================================


-- 3.1 Technician number, or 'SIN ASIGNAR' -----------------------------------
-- NVL(tecnico_id, 'SIN ASIGNAR') fails with ORA-01722 (invalid number):
-- NVL takes its type from the first argument (NUMBER) and tries to turn
-- the text into a number. Convert the number to text first.
SELECT ticket_id,
       asunto,
       NVL(TO_CHAR(tecnico_id), 'SIN ASIGNAR') AS tecnico
FROM   tickets
ORDER  BY ticket_id;
/*
TICKET_ID  ASUNTO                                TECNICO
---------  ------------------------------------  -----------
1001       No puede iniciar sesion               1
1002       Factura no se imprime                 2
1003       Error ORA-00942 al abrir reporte      3
1004       Lentitud en modulo de inventario      1
1005       Usuario bloqueado                     SIN ASIGNAR
1006       Cambio de contrasena                  2
1007       Integracion con pasarela de pago      3
1008       Duda sobre reporte mensual            SIN ASIGNAR
1009       Importacion de Excel falla            1
1010       Instalacion en equipo nuevo           2
1011       Datos duplicados en clientes          3
1012       Correo de notificaciones no llega     1
1013       Error al generar factura electronica  2
1014       Solicitud de capacitacion             SIN ASIGNAR
1015       Backup no se ejecuto                  1
The column is now text (left-aligned): sorting by it would put '10' before '2'.
*/


-- 3.2 Creation date with time (TO_CHAR) ---------------------------------
-- Done in solutions/level1_explore.sql (1.3). The session format showed
-- only 02/11/26, but the stored DATE also holds 08:10:00.


-- 3.3 Hours to resolve each closed ticket --------------------------------
-- DATE - DATE = days, so * 24 = hours.
-- Without ROUND the result showed 33.4999...: 1 day 9.5 h is a repeating
-- decimal in days. Rounding to an integer turned that 33.4999 into 33
-- instead of 34, so round to the precision you need, not less.
SELECT ticket_id,
       asunto,
       ROUND((cerrado - creado) * 24, 1) AS horas
FROM   tickets
WHERE  cerrado IS NOT NULL
ORDER  BY horas DESC;        -- the alias works in ORDER BY (evaluated after SELECT)
/*
TICKET_ID  ASUNTO                                HORAS
---------  ------------------------------------  -----
1009       Importacion de Excel falla            70.5
1011       Datos duplicados en clientes          33.5
1002       Factura no se imprime                 30.5
1010       Instalacion en equipo nuevo           4
1003       Error ORA-00942 al abrir reporte      3.7
1001       No puede iniciar sesion               2.5
1013       Error al generar factura electronica  1.7
1006       Cambio de contrasena                  0.3
*/


-- 3.4 SLA check for ALTA tickets: closed in 4 hours or less ---------------
-- Two rules:
--   * Compare the raw value, round only for display (4.4 h rounds to 4).
--   * Handle NULL first: for an open ticket (cerrado - creado) is NULL,
--     "NULL <= 4" is UNKNOWN and CASE falls into ELSE, which would flag
--     every open ticket as a breach.
-- The alias cannot be used inside CASE: it does not exist yet.
SELECT ticket_id,
       asunto,
       ROUND((cerrado - creado) * 24, 1) AS horas,
       CASE
         WHEN cerrado IS NULL              THEN 'PENDIENTE'
         WHEN (cerrado - creado) * 24 <= 4 THEN 'CUMPLE'
         ELSE 'NO CUMPLE'
       END AS sla
FROM   tickets
WHERE  prioridad = 'ALTA'
ORDER  BY horas NULLS FIRST, ticket_id;    -- open work on top
/*
TICKET_ID  ASUNTO                                HORAS   SLA
---------  ------------------------------------  ------  ---------
1005       Usuario bloqueado                     (null)  PENDIENTE
1007       Integracion con pasarela de pago      (null)  PENDIENTE
1015       Backup no se ejecuto                  (null)  PENDIENTE
1013       Error al generar factura electronica  1.7     CUMPLE
1001       No puede iniciar sesion               2.5     CUMPLE
1003       Error ORA-00942 al abrir reporte      3.7     CUMPLE
1011       Datos duplicados en clientes          33.5    NO CUMPLE
*/


-- 3.5 Days each unclosed ticket has been open -----------------------------
SELECT ticket_id,
       asunto,
       estado,
       ROUND(SYSDATE - creado, 1) AS dias_abierto
FROM   tickets
WHERE  cerrado IS NULL
ORDER  BY dias_abierto DESC;
/*
TICKET_ID  ASUNTO                             ESTADO      DIAS_ABIERTO
---------  ---------------------------------  ----------  ------------
1004       Lentitud en modulo de inventario   EN_PROCESO  20.4
1007       Integracion con pasarela de pago   EN_PROCESO  18.1
1012       Correo de notificaciones no llega  EN_PROCESO  12.2
1005       Usuario bloqueado                  ABIERTO     10.4
1008       Duda sobre reporte mensual         ABIERTO     6
1014       Solicitud de capacitacion          ABIERTO     5.3
1015       Backup no se ejecuto               ABIERTO     4.4
(Captured on 30/11/2026; the values grow with SYSDATE.)
*/

-- Data quality check: estado and cerrado should never disagree.
-- Expected: 0 rows. In a real system, rows here explain why two reports
-- (one filtering by estado, one by cerrado) do not match.
SELECT ticket_id, estado, cerrado
FROM   tickets
WHERE  (estado = 'CERRADO'  AND cerrado IS NULL)
OR     (estado != 'CERRADO' AND cerrado IS NOT NULL);
