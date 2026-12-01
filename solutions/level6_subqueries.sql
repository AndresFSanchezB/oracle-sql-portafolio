-- =====================================================================
-- Level 6 - Subqueries
-- Single-value subqueries, IN, EXISTS / NOT EXISTS, a subquery in FROM,
-- and the NOT IN + NULL trap.
-- Results come from Oracle AI Database 26ai Free.
-- =====================================================================


-- 6.1 Closed tickets slower than the overall average ---------------------
-- "WHERE horas > AVG(horas)" fails with ORA-00934: WHERE runs row by row,
-- before any aggregate exists. A subquery computes the average first.
-- A subquery in WHERE filters but never shows its value. Computing the
-- average once in FROM (CROSS JOIN with a one-row result) makes it usable
-- in both SELECT and WHERE, so the number shown is the number used.
-- Compare with the full value; round only the displayed columns.
SELECT t.ticket_id,
       t.asunto,
       ROUND((t.cerrado - t.creado) * 24, 1) AS horas,
       ROUND(p.promedio, 1)                  AS promedio_general
FROM   tickets t
CROSS JOIN (SELECT AVG((cerrado - creado) * 24) AS promedio
            FROM   tickets
            WHERE  cerrado IS NOT NULL) p
WHERE  (t.cerrado - t.creado) * 24 > p.promedio
ORDER  BY horas DESC;
/*
TICKET_ID  ASUNTO                        HORAS  PROMEDIO_GENERAL
---------  ----------------------------  -----  ----------------
1009       Importacion de Excel falla    70.5   18.3
1011       Datos duplicados en clientes  33.5   18.3
1002       Factura no se imprime         30.5   18.3
*/


-- 6.2 The oldest ticket still open --------------------------------------------
-- The outer query must apply the same condition the subquery used: without
-- "AND cerrado IS NULL" outside, a closed ticket created at the same minute
-- would also come back.
-- MIN in a subquery returns every tie; ORDER BY ... FETCH FIRST 1 ROW
-- would silently pick one of them.
SELECT ticket_id,
       asunto,
       estado,
       TO_CHAR(creado, 'DD/MM/YYYY HH24:MI') AS fecha_creacion
FROM   tickets
WHERE  creado = (SELECT MIN(creado) FROM tickets WHERE cerrado IS NULL)
AND    cerrado IS NULL;
/*
TICKET_ID  ASUNTO                            ESTADO      FECHA_CREACION
---------  --------------------------------  ----------  ----------------
1004       Lentitud en modulo de inventario  EN_PROCESO  10/11/2026 07:45
*/


-- 6.3 Tickets of the level-1 technicians (IN) -----------------------------------
-- "tecnico_id = (SELECT tecnico_id FROM tecnicos WHERE nivel = 1)" raises
-- ORA-01427 (single-row subquery returns more than one row): two
-- technicians are level 1, Luis and Diego. IN accepts a list.
--
-- Mistake made on the way: inside the subquery the outer alias was used
-- ("SELECT te.tecnico_id FROM tecnicos ..."). That turned it into a
-- correlated subquery that returned the outer row's own id, so the IN was
-- always true and filtered nothing. Valid SQL, wrong meaning, no error.
--
-- Filter only: a subquery is enough.
SELECT ticket_id, asunto
FROM   tickets
WHERE  tecnico_id IN (SELECT tecnico_id FROM tecnicos WHERE nivel = 1)
ORDER  BY ticket_id;
/*
TICKET_ID  ASUNTO
---------  ------------------------------------
1002       Factura no se imprime
1006       Cambio de contrasena
1010       Instalacion en equipo nuevo
1013       Error al generar factura electronica
*/

-- Showing the technician's name: a JOIN, filtering on the joined table.
SELECT t.ticket_id, t.asunto, te.nombre AS tecnico
FROM   tickets t
JOIN   tecnicos te ON t.tecnico_id = te.tecnico_id
WHERE  te.nivel = 1
ORDER  BY t.ticket_id;

-- Same result with a scalar subquery in SELECT. It behaves like a LEFT JOIN
-- for one column, raises ORA-01427 if it ever finds two rows, and runs per
-- row. Worth recognizing in existing code; a JOIN is the default.
SELECT t.ticket_id,
       t.asunto,
       (SELECT te.nombre FROM tecnicos te WHERE te.tecnico_id = t.tecnico_id) AS tecnico
FROM   tickets t
WHERE  t.tecnico_id IN (SELECT tecnico_id FROM tecnicos WHERE nivel = 1)
ORDER  BY t.ticket_id;
/*
TICKET_ID  ASUNTO                                TECNICO
---------  ------------------------------------  ------------
1002       Factura no se imprime                 Luis Quesada
1006       Cambio de contrasena                  Luis Quesada
1010       Instalacion en equipo nuevo           Luis Quesada
1013       Error al generar factura electronica  Luis Quesada
*/


-- 6.4 Clients that never opened a ticket (NOT EXISTS) ---------------------------
-- A correlated subquery: the outer alias inside is intentional here.
-- NOT EXISTS is a complete condition on its own. A first attempt wrote
-- "cliente_id = NOT EXISTS (...)"; Oracle 26ai, which has a SQL BOOLEAN
-- type, accepted it and happened to return the right row, but 19c
-- rejects it as a syntax error.
SELECT c.nombre, c.provincia
FROM   clientes c
WHERE  NOT EXISTS (SELECT 1
                   FROM   tickets t
                   WHERE  t.cliente_id = c.cliente_id);
/*
NOMBRE              PROVINCIA
------------------  ----------
Taller Mecanico JR  Puntarenas
*/


-- 6.5 The NOT IN trap ---------------------------------------------------------------
-- Technicians with no tickets, written with NOT IN, returns 0 rows:
--   SELECT nombre FROM tecnicos
--   WHERE  tecnico_id NOT IN (SELECT tecnico_id FROM tickets);
-- tickets.tecnico_id contains NULLs. For Diego, 4 NOT IN (1, 2, 3, NULL)
-- means 4<>1 AND 4<>2 AND 4<>3 AND 4<>NULL; the last comparison is
-- UNKNOWN, so the whole condition is UNKNOWN and WHERE drops him.
-- A comparison with NULL is UNKNOWN, not 0 and not FALSE.

-- Fix 1: keep NOT IN, but remove the NULLs from the list.
SELECT nombre
FROM   tecnicos
WHERE  tecnico_id NOT IN (SELECT tecnico_id FROM tickets WHERE tecnico_id IS NOT NULL);

-- Fix 2: NOT EXISTS. A ticket with a NULL technician simply never matches,
-- so it cannot poison the result. If the subquery column can be NULL,
-- use NOT EXISTS.
SELECT te.nombre
FROM   tecnicos te
WHERE  NOT EXISTS (SELECT 1
                   FROM   tickets t
                   WHERE  t.tecnico_id = te.tecnico_id);
/*
NOMBRE
-----------
Diego Rojas
*/
