-- =====================================================================
-- Level 1 - Explore
-- Data dictionary, constraints, transactions, sequences, ORDER BY,
-- FETCH FIRST.
-- Run as user PRACTICA on FREEPDB1 after setup/01_schema_and_data.sql.
-- Results were captured in Oracle AI Database 26ai Free.
-- =====================================================================


-- 1.0 Check the load --------------------------------------------------
SELECT COUNT(*) FROM tickets;    -- 15
SELECT COUNT(*) FROM clientes;   -- 8
SELECT COUNT(*) FROM tecnicos;   -- 4


-- 1.1 Which TICKETS columns are mandatory? ---------------------------
-- A column is mandatory only if it is NOT NULL or part of the PRIMARY KEY.
--   ticket_id: PRIMARY KEY = NOT NULL + UNIQUE, even without "NOT NULL".
--   estado:    DEFAULT only fills an omitted column, so NULL is still allowed.
--   prioridad: CHECK rejects FALSE, but NULL gives UNKNOWN and passes.
SELECT column_name, data_type, data_length, nullable
FROM   user_tab_columns
WHERE  table_name = 'TICKETS'        -- the dictionary stores names in uppercase
ORDER  BY column_id;
/*
COLUMN_NAME  DATA_TYPE  DATA_LENGTH  NULLABLE
-----------  ---------  -----------  --------
TICKET_ID    NUMBER     22           N
CLIENTE_ID   NUMBER     22           N
TECNICO_ID   NUMBER     22           Y
ASUNTO       VARCHAR2   100          N
PRIORIDAD    VARCHAR2   10           Y
ESTADO       VARCHAR2   12           Y
CREADO       DATE       7            N
CERRADO      DATE       7            Y

DATA_LENGTH is storage in bytes: 22 is the maximum for any NUMBER (not
its digits); 7 bytes hold a DATE (century, year, month, day, h, m, s).
*/


-- 1.1b Experiments: constraints, DEFAULT and transactions -------------

-- (a) Insert without the primary key
INSERT INTO tickets (cliente_id, asunto, creado)
VALUES (1, 'Prueba sin numero', SYSDATE);
-- ORA-01400: cannot insert NULL into ("PRACTICA"."TICKETS"."TICKET_ID")

-- (b) Explicit NULL versus an omitted column that has a DEFAULT
INSERT INTO tickets (ticket_id, cliente_id, asunto, creado, estado)
VALUES (seq_ticket.NEXTVAL, 1, 'Prueba estado nulo', SYSDATE, NULL);

INSERT INTO tickets (ticket_id, cliente_id, asunto, creado)
VALUES (seq_ticket.NEXTVAL, 1, 'Prueba estado omitido', SYSDATE);

SELECT ticket_id, asunto, estado FROM tickets WHERE ticket_id >= 1016;
/*
TICKET_ID  ASUNTO                 ESTADO
---------  ---------------------  -------
1036       Prueba estado nulo     (null)
1037       Prueba estado omitido  ABIERTO
(IDs depend on how many times the experiment was run.)
DEFAULT applies only when the column is left out of the INSERT.
*/

-- (c) Undo, then look at the sequence
ROLLBACK;
SELECT ticket_id FROM tickets WHERE ticket_id >= 1016;   -- 0 rows
SELECT seq_ticket.NEXTVAL FROM dual;                     -- 1038, not 1036
-- The rows are gone but the numbers are not given back: sequences are
-- outside the transaction (so concurrent sessions never wait on each
-- other), and CACHE 20 loses unused numbers on restart. Gaps in
-- sequence-generated IDs are normal, not lost data.


-- 1.2 List my tables ---------------------------------------------------
SELECT table_name
FROM   user_tables
ORDER  BY table_name;      -- without ORDER BY the order is not guaranteed
/*
TABLE_NAME
----------
CLIENTES
TECNICOS
TICKETS
*/


-- 1.3 The 5 oldest tickets ---------------------------------------------
-- TO_CHAR is for display only. The sort uses the DATE column itself.
-- Sorting by the TO_CHAR alias would sort text, and '05/12/2026' would
-- land before '20/11/2026'.
SELECT ticket_id,
       asunto,
       TO_CHAR(creado, 'DD/MM/YYYY HH24:MI') AS fecha
FROM   tickets
ORDER  BY creado
FETCH FIRST 5 ROWS ONLY;
/*
TICKET_ID  ASUNTO                            FECHA
---------  --------------------------------  ----------------
1001       No puede iniciar sesion           02/11/2026 08:10
1002       Factura no se imprime             03/11/2026 09:00
1003       Error ORA-00942 al abrir reporte  05/11/2026 13:20
1004       Lentitud en modulo de inventario  10/11/2026 07:45
1006       Cambio de contrasena              11/11/2026 11:00

1005 is missing: it was created on 20/11. Ticket number order is not
creation order.
*/


-- 1.3B The 3 most recently closed tickets --------------------------------
-- Trap: ORDER BY cerrado DESC puts NULLs first, so the first 3 rows
-- were open tickets with no close date. Filtering them out is the
-- honest fix. NULLS LAST would still pad the result with open tickets
-- if fewer than 3 were closed.
SELECT ticket_id,
       asunto,
       TO_CHAR(cerrado, 'DD/MM/YYYY HH24:MI') AS fecha
FROM   tickets
WHERE  cerrado IS NOT NULL
ORDER  BY cerrado DESC
FETCH FIRST 3 ROWS ONLY;
/*
TICKET_ID  ASUNTO                                FECHA
---------  ------------------------------------  ----------------
1013       Error al generar factura electronica  19/11/2026 09:10
1011       Datos duplicados en clientes          18/11/2026 18:45
1009       Importacion de Excel falla            16/11/2026 09:00
*/
