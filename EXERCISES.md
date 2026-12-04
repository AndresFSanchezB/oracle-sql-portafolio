# Exercises

Each level adds one group of SQL concepts. Expected results let every query be checked against the data, because a query that runs without error can still be wrong.

Solutions for the completed levels are in [`solutions/`](solutions).

## Level 1 · Explore (done)
- **1.1** Show the structure of `TICKETS` with `USER_TAB_COLUMNS` and work out which columns are mandatory.
- **1.2** List your tables with `USER_TABLES`.
- **1.3** Show the 5 oldest tickets.
- **1.3B** Show the 3 most recently closed tickets.

## Level 2 · Filter (done)
- **2.1** Tickets that are `ABIERTO` or `EN_PROCESO`, using `IN`. Expected: 7.
- **2.2** Tickets with no technician. Try `= NULL` first and see what happens. Expected: 3.
- **2.3** `ALTA` tickets created from 10 to 20 November, both days included. Expected: 4. `BETWEEN` returns 3; explain why.
- **2.4** Clients in Alajuela or Heredia with no phone. Expected: 1.
- **2.5** Tickets whose subject mentions "factura" in any letter case. Expected: 2.

## Level 3 · Functions (done)
- **3.1** Ticket and technician, with `SIN ASIGNAR` where there is none (`NVL`). Read the error if `ORA-01722` appears.
- **3.2** Creation date formatted as `DD/MM/YYYY HH24:MI` (`TO_CHAR`).
- **3.3** Hours each closed ticket took (subtracting dates gives days). Expected: the slowest is 1009 with 70.5 h.
- **3.4** For `ALTA` tickets, `CUMPLE` if closed in 4 h or less (`CASE`). Expected: only 1011 fails.
- **3.5** Days each unclosed ticket has been open (`SYSDATE`).

## Level 4 · Joins (done)
- **4.1** Ticket, client name and technician name (`JOIN`). Expected: 12, not 15. Why?
- **4.2** The same without losing tickets that have no technician (`LEFT JOIN`). Expected: 15.
- **4.3** Technicians with no tickets. Expected: Diego Rojas.

## Level 5 · Aggregate (done)
- **5.1** Number of tickets per status, highest first. Expected: CERRADO 8, ABIERTO 4, EN_PROCESO 3.
- **5.2** Number of tickets per technician, counting the unassigned ones as `SIN ASIGNAR`. Expected: Ana Mora 5, Luis Quesada 4, Carla Vargas 3, SIN ASIGNAR 3.
- **5.2b** Workload of all four technicians, including the one with no tickets. Try `COUNT(*)` first, then `COUNT(t.ticket_id)`, and explain the difference. Expected: Diego Rojas 0.
- **5.3** Clients with 3 or more tickets (`HAVING`). Expected: Ferreteria El Clavo, 4. Explain why the condition cannot go in `WHERE`.
- **5.4** Average resolution hours per priority, closed tickets only, rounded to 2 decimals. Expected: MEDIA 50.5, ALTA 10.33, BAJA 2.17.

## Level 6 · Subqueries (done)
- **6.1** Closed tickets that took longer than the average of all closed tickets, with the average shown. Try `WHERE ... > AVG(...)` first. Expected: 1009, 1011, 1002 (average 18.3 h).
- **6.2** The oldest ticket that is still open, with a `MIN` subquery. Should the "not closed" condition go inside, outside or both? Expected: 1004.
- **6.3** Tickets of the level-1 technician with `= (SELECT ...)`: read the error, then fix it with one word. Expected: 4 tickets, all Luis Quesada.
- **6.4** Clients that have never opened a ticket (`NOT EXISTS`). Expected: Taller Mecanico JR.
- **6.5** Technicians with no tickets using `NOT IN`: explain why it returns 0 rows, then fix it with `NOT EXISTS` and with a condition inside the subquery. Expected: Diego Rojas.

## Level 7 · Changes, carefully (done)
- **7.1** Assign ticket 1008 to Diego (technician 4) and set it to `EN_PROCESO`: `SELECT` before, `UPDATE`, `SELECT`, `ROLLBACK`, `SELECT` again, and check that the change was undone. Then do it again and `COMMIT`.
- **7.2** Create a ticket for client 8 with `seq_ticket.NEXTVAL`, without setting `estado`. Which status did it get, which number, and what does the 6.4 query return now?
- **7.3** Open a second session and update the same row from both without committing. What does each session see, and what happens to the second `UPDATE`?
- **7.4** Run an `UPDATE` without `WHERE`, read the row count, and undo it.
- **7.5** Commit that same damage, then restore every ticket's original status with Flashback Query (`AS OF TIMESTAMP`) and verify before committing.

## Level 8 · Reading ORA- errors (done)
- **8.1** Trigger six errors on purpose and explain each one: a wrong table name (`ORA-00942`), a duplicate `ticket_id` (`ORA-00001`), a ticket without `asunto` (`ORA-01400`), priority `'URGENTE'` (`ORA-02290`), client 99 (`ORA-02291`) and deleting a client that has tickets (`ORA-02292`).
- **8.2** Translate the `SYS_C` names from 8.1 with `USER_CONSTRAINTS` and `USER_CONS_COLUMNS`, follow the foreign key to the key it references with a subquery (expected: the primary key of `CLIENTES`), rename the three constraints, and check that a `CHECK` lets NULL through.
- **8.3** Search a client by phone without quotes and read the `ORA-01722`. Find every non-numeric phone with `REGEXP_LIKE` (expected: Clinica Vida), fix the search two ways without changing data, then clean the data and add a named `CHECK` for exactly 8 digits. The first attempt must fail with `ORA-02293`.

## Level 9 · PL/SQL
- Create the procedure in [`setup/02_cerrar_ticket.sql`](setup/02_cerrar_ticket.sql), then call `cerrar_ticket` with 1014, 1001 and 9999.
- On which line does `ORA-06512` point for each error? Confirm it in `USER_SOURCE`.

## Level 10 · A real case
> "Clinica Vida is calling: they have an urgent locked-user ticket from 20 November and nobody is working on it."

Find the ticket, how many hours it has been open, and assign it to the technician with the **fewest** active tickets (careful: a technician with 0 counts too). Leave the evidence with a final `SELECT`.
