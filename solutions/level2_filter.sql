-- =====================================================================
-- Level 2 - Filter
-- WHERE, IN, IS NULL, AND/OR precedence, date ranges, LIKE.
-- Results were captured in Oracle AI Database 26ai Free.
-- =====================================================================


-- 2.1 Open or in-progress tickets (IN) ----------------------------------
-- First attempt used 'En_PROCESO' and silently returned 4 rows instead
-- of 7: text comparison is case-sensitive and no error is raised.
-- When unsure how a value is stored, run: SELECT DISTINCT estado FROM tickets
SELECT ticket_id, estado
FROM   tickets
WHERE  estado IN ('ABIERTO', 'EN_PROCESO')
ORDER  BY ticket_id;
/*
TICKET_ID  ESTADO
---------  ----------
1004       EN_PROCESO
1005       ABIERTO
1007       EN_PROCESO
1008       ABIERTO
1012       EN_PROCESO
1014       ABIERTO
1015       ABIERTO
*/


-- 2.2 Tickets with no technician ------------------------------------------
-- "tecnico_id = NULL" returns 0 rows: any comparison with NULL is
-- UNKNOWN, and WHERE keeps only TRUE.
SELECT ticket_id, asunto
FROM   tickets
WHERE  tecnico_id IS NULL
ORDER  BY ticket_id;
/*
TICKET_ID  ASUNTO
---------  --------------------------
1005       Usuario bloqueado
1008       Duda sobre reporte mensual
1014       Solicitud de capacitacion
*/

-- Why != loses rows: 5 + 7 = 12, not 15.
SELECT COUNT(*) FROM tickets WHERE tecnico_id = 1;      -- 5
SELECT COUNT(*) FROM tickets WHERE tecnico_id != 1;     -- 7
SELECT COUNT(*) FROM tickets WHERE tecnico_id = NULL;   -- 0
-- The 3 unassigned tickets are neither "= 1" nor "!= 1" (both UNKNOWN).
-- "Tickets not assigned to Ana" needs:
--   WHERE tecnico_id != 1 OR tecnico_id IS NULL


-- 2.3 ALTA tickets created from 10 to 20 November, both days included ----
-- BETWEEN DATE '2026-11-10' AND DATE '2026-11-20' returns 3 rows:
-- DATE '2026-11-20' means 20/11 at 00:00, so ticket 1005 (20/11 08:05)
-- falls outside. Half-open range: >= first day AND < the day after the last.
-- Also: never compare a DATE with a bare string such as '2026-11-10'.
-- The implicit conversion depends on session settings (ORA-01861).
SELECT ticket_id,
       asunto,
       TO_CHAR(creado, 'DD/MM/YYYY HH24:MI') AS fecha
FROM   tickets
WHERE  prioridad = 'ALTA'
AND    creado >= DATE '2026-11-10'
AND    creado <  DATE '2026-11-21'
ORDER  BY creado;
/*
TICKET_ID  ASUNTO                                FECHA
---------  ------------------------------------  ----------------
1007       Integracion con pasarela de pago      12/11/2026 14:10
1011       Datos duplicados en clientes          17/11/2026 09:15
1013       Error al generar factura electronica  19/11/2026 07:30
1005       Usuario bloqueado                     20/11/2026 08:05
*/


-- 2.4 Clients in Alajuela or Heredia with no phone ------------------------
-- AND binds tighter than OR. Without parentheses,
--   provincia = 'Alajuela' OR provincia = 'Heredia' AND telefono IS NULL
-- returns every Alajuela client (4 rows). IN avoids the problem.
SELECT cliente_id, nombre, provincia, telefono
FROM   clientes
WHERE  provincia IN ('Alajuela', 'Heredia')
AND    telefono IS NULL;
/*
CLIENTE_ID  NOMBRE               PROVINCIA  TELEFONO
----------  -------------------  ---------  --------
5           Transportes Rapidos  Heredia    (null)
*/


-- 2.5 Tickets that mention "factura", in any letter case ----------------
-- LIKE is case-sensitive: '%factura%' misses "Factura no se imprime".
-- Adding an OR per spelling does not scale ("FACTURA", "fActura"...).
-- Put both sides in uppercase instead.
SELECT ticket_id, asunto
FROM   tickets
WHERE  UPPER(asunto) LIKE '%FACTURA%';
/*
TICKET_ID  ASUNTO
---------  ------------------------------------
1002       Factura no se imprime
1013       Error al generar factura electronica
*/
