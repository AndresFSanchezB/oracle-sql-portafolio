-- =====================================================================
-- 02_cerrar_ticket.sql  (Level 9 material)
-- Closes a ticket and raises a custom error (-20001) if it was
-- already closed. Level 9 calls it with valid and invalid tickets
-- and traces each error back to its line.
-- Run as user PRACTICA after 01_schema_and_data.sql.
-- =====================================================================
CREATE OR REPLACE PROCEDURE cerrar_ticket(p_ticket_id IN NUMBER) AS
  v_estado tickets.estado%TYPE;
BEGIN
  SELECT estado INTO v_estado FROM tickets WHERE ticket_id = p_ticket_id;
  IF v_estado = 'CERRADO' THEN
    RAISE_APPLICATION_ERROR(-20001, 'El ticket ' || p_ticket_id || ' ya estaba cerrado');
  END IF;
  UPDATE tickets SET estado = 'CERRADO', cerrado = SYSDATE WHERE ticket_id = p_ticket_id;
END;
/
