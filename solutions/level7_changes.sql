-- =====================================================================
-- Level 7 - Changing data carefully
-- UPDATE, INSERT, COMMIT / ROLLBACK, row locks, the UPDATE without WHERE,
-- and recovering committed damage with Flashback Query.
-- Results come from Oracle AI Database 26ai Free.
-- Do NOT run this file as a script: 7.4 and 7.5 damage data on purpose,
-- and 7.5 uses a timestamp from the original session. Run step by step.
-- Rule used throughout: run a SELECT with the same WHERE first, compare
-- "N rows updated" with what you expected, and only then COMMIT.
-- =====================================================================


-- 7.1 Assign a ticket, undo it, then do it for real -------------------------
SELECT ticket_id, asunto, estado, tecnico_id FROM tickets WHERE ticket_id = 1008;
-- 1008  Duda sobre reporte mensual  ABIERTO  (null)      <- the "before" picture

UPDATE tickets
SET    estado = 'EN_PROCESO', tecnico_id = 4
WHERE  ticket_id = 1008;                        -- 1 row updated.
-- SELECT now shows EN_PROCESO / 4, but only this session sees it.

ROLLBACK;
-- SELECT shows ABIERTO / (null) again: the change was never saved.

UPDATE tickets
SET    estado = 'EN_PROCESO', tecnico_id = 4
WHERE  ticket_id = 1008;                        -- 1 row updated.
COMMIT;
-- 1008  Duda sobre reporte mensual  EN_PROCESO  4
-- A ROLLBACK after the COMMIT changes nothing: committed work can only be
-- reversed by another UPDATE, which is why the "before" SELECT matters.


-- 7.2 Register a new ticket ------------------------------------------------------
-- estado is left out, so its DEFAULT applies.
INSERT INTO tickets (ticket_id, cliente_id, asunto, prioridad, creado)
VALUES (seq_ticket.NEXTVAL, 8, 'No puede ingresar al sistema', 'MEDIA', SYSDATE);
COMMIT;

SELECT ticket_id, asunto, estado, tecnico_id FROM tickets WHERE cliente_id = 8;
/*
TICKET_ID  ASUNTO                        ESTADO   TECNICO_ID
---------  ----------------------------  -------  ----------
1056       No puede ingresar al sistema  ABIERTO  (null)
1056, not 1016: every NEXTVAL used in earlier experiments was consumed,
including the ones whose INSERT was rolled back.
*/
-- The level 6.4 query (clients that never opened a ticket) now returns no
-- rows. A check like that only proves something if it COULD return rows:
-- "tickets JOIN clientes WHERE t.ticket_id IS NULL" always returns 0,
-- because an inner join never produces a NULL primary key.


-- 7.3 A lock between two sessions ---------------------------------------------
-- Session A (VS Code notebook) and session B (SQL*Plus), both as PRACTICA.
--   A: UPDATE tickets SET prioridad = 'ALTA' WHERE ticket_id = 1056;  -- no COMMIT
--   B: SELECT prioridad FROM tickets WHERE ticket_id = 1056;          -- MEDIA
--      B reads the last committed value and does not wait: in Oracle,
--      readers never block writers and writers never block readers.
--   B: UPDATE tickets SET prioridad = 'BAJA' WHERE ticket_id = 1056;  -- hangs
--      The row is locked by A's open transaction. No error, no timeout:
--      this is the "system froze when I saved" ticket. A DBA finds the
--      blocking session through V$SESSION.BLOCKING_SESSION.
--   A: COMMIT;   -> B's UPDATE completes immediately.
--   B: ROLLBACK; -> the committed value stays ALTA.
-- If B had committed, BAJA would silently overwrite A's change (lost update).
-- Trap: SQL*Plus EXIT commits pending work by default, so ROLLBACK first.
UPDATE tickets SET prioridad = 'ALTA' WHERE ticket_id = 1056;
COMMIT;


-- 7.4 The UPDATE without WHERE ----------------------------------------------------
SELECT estado, COUNT(*) AS cantidad FROM tickets GROUP BY estado ORDER BY estado;
-- ABIERTO 4 / CERRADO 8 / EN_PROCESO 4

UPDATE tickets SET estado = 'CERRADO';         -- 16 rows updated.
-- Changing one ticket should say "1 row updated". 16 means stop.
ROLLBACK;
-- The count is back to ABIERTO 4 / CERRADO 8 / EN_PROCESO 4.


-- 7.5 Recover committed damage with Flashback Query --------------------------------
-- Oracle keeps older row versions in UNDO for a while (minutes to hours,
-- not guaranteed). Inside that window a table can be read as it was.
-- Too late gives ORA-01555 (snapshot too old) or ORA-08180, and then only
-- a backup is left. If you break data, report it immediately.
SELECT TO_CHAR(SYSTIMESTAMP, 'YYYY-MM-DD HH24:MI:SS') AS antes FROM dual;
-- 2026-12-01 22:51:58

UPDATE tickets SET estado = 'CERRADO';         -- 16 rows updated.
COMMIT;                                         -- the damage is now permanent

SELECT ticket_id, estado
FROM   tickets AS OF TIMESTAMP TO_TIMESTAMP('2026-12-01 22:51:58', 'YYYY-MM-DD HH24:MI:SS')
ORDER  BY ticket_id;                            -- the original states, read from the past

-- Repair: a correlated subquery that reads each ticket's old state.
UPDATE tickets t
SET    t.estado = (SELECT h.estado
                   FROM   tickets AS OF TIMESTAMP
                          TO_TIMESTAMP('2026-12-01 22:51:58', 'YYYY-MM-DD HH24:MI:SS') h
                   WHERE  h.ticket_id = t.ticket_id);   -- 16 rows updated.

SELECT estado, COUNT(*) AS cantidad FROM tickets GROUP BY estado ORDER BY estado;
-- ABIERTO 4 / CERRADO 8 / EN_PROCESO 4   <- verified before confirming
COMMIT;
