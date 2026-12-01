-- =====================================================================
-- Level 5 - Aggregate
-- COUNT, AVG, GROUP BY, HAVING, NULL in groups.
-- Logical processing order:
--   FROM -> WHERE -> GROUP BY -> HAVING -> SELECT -> ORDER BY
-- Results come from Oracle AI Database 26ai Free.
-- =====================================================================


-- 5.1 Tickets per status --------------------------------------------------
-- Without ORDER BY the groups came back as CERRADO, EN_PROCESO, ABIERTO:
-- grouping does not sort, so the order is whatever Oracle produced.
SELECT estado, COUNT(*) AS cantidad
FROM   tickets
GROUP  BY estado
ORDER  BY cantidad DESC;
/*
ESTADO      CANTIDAD
----------  --------
CERRADO     8
ABIERTO     4
EN_PROCESO  3
*/


-- 5.2 Tickets per technician, unassigned ones included ---------------------
-- The three tickets with tecnico_id NULL form ONE group. Comparisons treat
-- NULL as unknown (NULL = NULL is not true), but GROUP BY and DISTINCT
-- treat every NULL as the same value.
-- NVL over a grouped column is allowed in SELECT: it gives one value per group.
SELECT NVL(te.nombre, 'SIN ASIGNAR') AS tecnico,
       COUNT(*)                      AS cantidad
FROM   tickets t
LEFT JOIN tecnicos te ON t.tecnico_id = te.tecnico_id
GROUP  BY te.nombre
ORDER  BY cantidad DESC, tecnico;     -- second key breaks the 3-3 tie
/*
TECNICO       CANTIDAD
------------  --------
Ana Mora      5
Luis Quesada  4
Carla Vargas  3
SIN ASIGNAR   3
Diego Rojas is missing: the list starts from TICKETS and no ticket points to him.
*/


-- 5.2b Workload of every technician, including the idle one --------------
-- Start from TECNICOS so the LEFT JOIN keeps all four.
-- Trap: COUNT(*) gave Diego 1. The LEFT JOIN builds one row for him with
-- every ticket column NULL, and COUNT(*) counts rows without looking at
-- any column. COUNT(t.ticket_id) counts only non-NULL values, so he gets 0.
-- After a LEFT JOIN, count a column of the right table (its key).
SELECT te.nombre           AS tecnico,
       COUNT(t.ticket_id)  AS cantidad
FROM   tecnicos te
LEFT JOIN tickets t ON t.tecnico_id = te.tecnico_id
GROUP  BY te.nombre
ORDER  BY cantidad DESC, tecnico;
/*
TECNICO       CANTIDAD
------------  --------
Ana Mora      5
Luis Quesada  4
Carla Vargas  3
Diego Rojas   0
*/


-- 5.3 Clients with 3 or more tickets (HAVING) --------------------------------
-- WHERE filters rows before grouping, HAVING filters groups after it:
-- "WHERE COUNT(*) >= 3" fails with ORA-00934 because no group exists yet.
-- First attempt used "> 3": it returned the right row only because no
-- client has exactly 3 tickets. "3 or more" is >= 3.
-- Group by the key, not just the name, so two clients with the same name
-- never merge.
-- Oracle 23ai/26ai also accepts the alias in HAVING ("HAVING cantidad >= 3");
-- 19c and other databases reject it with ORA-00904, so the portable form
-- repeats the expression.
SELECT c.nombre,
       COUNT(t.ticket_id) AS cantidad
FROM   clientes c
JOIN   tickets t ON c.cliente_id = t.cliente_id
GROUP  BY c.cliente_id, c.nombre
HAVING COUNT(t.ticket_id) >= 3
ORDER  BY cantidad DESC;
/*
NOMBRE               CANTIDAD
-------------------  --------
Ferreteria El Clavo  4
*/


-- 5.4 Average resolution hours per priority ---------------------------------
-- "Closed" is a condition on each ticket, so it goes in WHERE.
-- Round once, at the end: ROUND(AVG(x), 2).
--   AVG(ROUND(days)*24) rounded each ticket to whole days first: 48 / 6 / 0.
--   AVG(ROUND(x, 2)) averaged rounded values: 10.335 instead of 10.33.
-- The count shows how much each average rests on (2 to 4 tickets).
-- Ticket 1011 (33.5 h) pulls ALTA up: without it ALTA averages 2.61 h.
-- AVG ignores NULL, so dropping the WHERE leaves the averages unchanged,
-- but COUNT(*) would then include open tickets (ALTA 7) and contradict them.
SELECT prioridad,
       ROUND(AVG((cerrado - creado) * 24), 2) AS promedio_horas,
       COUNT(*)                               AS cantidad
FROM   tickets
WHERE  cerrado IS NOT NULL
GROUP  BY prioridad
ORDER  BY promedio_horas DESC;
/*
PRIORIDAD  PROMEDIO_HORAS  CANTIDAD
---------  --------------  --------
MEDIA      50.5            2
ALTA       10.33           4
BAJA       2.17            2
*/
