# Oracle SQL Practice: Help Desk Database

Hands-on Oracle SQL practice by **Andrés Sánchez Beins**, built around a small help desk database: clients, technicians and support tickets. Each level adds a group of SQL concepts, and every solution records the trap it exposed. Most of them are mistakes that return wrong data without raising any error, which is exactly what ends up as a support ticket.

Object names and sample data are in Spanish (a Costa Rican help desk).

## Environment

- **Oracle AI Database 26ai Free**, installed locally on Windows, working in the pluggable database `FREEPDB1`
- **Oracle SQL Developer extension for VS Code**, using a SQL notebook
- A dedicated least-privilege user, `practica`, instead of working as `SYSTEM`

## Schema

```mermaid
erDiagram
    CLIENTES ||--o{ TICKETS : "opens"
    TECNICOS |o--o{ TICKETS : "is assigned"
    CLIENTES {
        NUMBER cliente_id PK
        VARCHAR2 nombre "NOT NULL"
        VARCHAR2 correo "UNIQUE"
        VARCHAR2 telefono
        VARCHAR2 provincia
    }
    TECNICOS {
        NUMBER tecnico_id PK
        VARCHAR2 nombre "NOT NULL"
        NUMBER nivel "CHECK 1-3"
    }
    TICKETS {
        NUMBER ticket_id PK
        NUMBER cliente_id FK "NOT NULL"
        NUMBER tecnico_id FK "nullable: unassigned"
        VARCHAR2 asunto "NOT NULL"
        VARCHAR2 prioridad "CHECK BAJA, MEDIA, ALTA"
        VARCHAR2 estado "DEFAULT ABIERTO"
        DATE creado "NOT NULL"
        DATE cerrado "NULL while open"
    }
```

The sample data has 8 clients, 4 technicians and 15 tickets, with deliberate edge cases: unassigned tickets, a technician with no tickets, a client with no tickets, a missing phone, a missing email and a phone number stored with a dash.

## Progress

| Level | Topic | Status | Solutions |
|---|---|---|---|
| 1 | Explore: data dictionary, constraints, transactions, `ORDER BY`, `FETCH FIRST` | Done | [level1_explore.sql](solutions/level1_explore.sql) |
| 2 | Filter: `WHERE`, `IN`, `IS NULL`, `AND`/`OR` precedence, date ranges, `LIKE` | Done | [level2_filter.sql](solutions/level2_filter.sql) |
| 3 | Functions: `NVL`, `TO_CHAR`, date arithmetic, `ROUND`, `CASE` | Done | [level3_functions.sql](solutions/level3_functions.sql) |
| 4 | Joins: `INNER` vs `LEFT`, join chains, anti-join | Done | [level4_joins.sql](solutions/level4_joins.sql) |
| 5 | Aggregate: `COUNT`, `AVG`, `GROUP BY`, `HAVING` | Done | [level5_aggregate.sql](solutions/level5_aggregate.sql) |
| 6 | Subqueries: single value, `IN`, `EXISTS` / `NOT EXISTS`, subquery in `FROM` | Done | [level6_subqueries.sql](solutions/level6_subqueries.sql) |
| 7 | Changes: `UPDATE`, `INSERT`, `COMMIT`, `ROLLBACK`, locks, Flashback Query | Done | [level7_changes.sql](solutions/level7_changes.sql) |
| 8 | Errors: reading `ORA-` messages, constraints in the data dictionary, `REGEXP_LIKE` data cleanup | Done | [level8_errors.sql](solutions/level8_errors.sql) |
| 9 | PL/SQL: tracing errors with `ORA-06512` | Next | |
| 10 | A real support case, end to end | Pending | |

The full list of exercises, with expected results, is in [EXERCISES.md](EXERCISES.md).

## What the traps taught

**NULL**
- `= NULL` never matches. Any comparison with NULL is *unknown*, and `WHERE` keeps only *true*.
- `!=` silently drops NULL rows: `tecnico_id = 1` (5) plus `tecnico_id != 1` (7) is 12, not 15.
- `PRIMARY KEY` implies `NOT NULL`. `DEFAULT` does not make a column mandatory, and `CHECK` lets NULL through.
- Arithmetic with NULL returns NULL, and a `CASE ... ELSE` swallows the unknown case. Handle NULL in its own `WHEN`, first.

**Dates**
- A `DATE` always carries a time, so `BETWEEN` on whole days loses most of the last day. Use `>= first_day AND < day_after_last`.
- Never compare a `DATE` with a bare string. The implicit conversion depends on session settings (`ORA-01861`). Use `DATE 'YYYY-MM-DD'`.
- Subtracting two dates gives days; multiply by 24 for hours.

**Text and types**
- Text comparison and `LIKE` are case-sensitive. One wrong letter in `'En_PROCESO'` hid 3 of 7 rows with no error.
- `NVL` takes its type from its first argument. Mixing a number with text raises `ORA-01722`.
- Format in `SELECT`, sort by the raw column. Sorting a `TO_CHAR` result sorts text, not dates.
- Round for display, never for decisions.

**Logic and ordering**
- `AND` binds tighter than `OR`. Use parentheses or `IN`.
- A column alias exists in `ORDER BY` but not in `WHERE`, because the logical processing order is `FROM → WHERE → SELECT → ORDER BY`.
- Without `ORDER BY` there is no guaranteed order. A three-table join returned the same rows in a different order.
- `ORDER BY ... DESC` puts NULLs first.

**Joins**
- `INNER JOIN` drops unmatched rows on both sides. `LEFT JOIN` keeps the unmatched rows of everything above it in the chain.
- Use `LEFT JOIN` only where a match can be missing.
- To find what has no match, use `LEFT JOIN` and test the right table's primary key with `IS NULL`.
- A wrong `ON` key raises no error, just false data. Joining technician 4 to client 4 produced a relationship that does not exist.

**Aggregation**
- `COUNT(*)` counts rows; `COUNT(column)` counts non-NULL values. After a `LEFT JOIN`, `COUNT(*)` gave an idle technician 1 ticket; counting the right table's key gave 0.
- `GROUP BY` puts every NULL in one group, even though `NULL = NULL` is not true in a comparison.
- `WHERE` filters rows before grouping, `HAVING` filters groups after it (`WHERE COUNT(*) >= 3` raises `ORA-00934`).
- Round once, at the end: `ROUND(AVG(x), 2)`. Rounding inside the average turned 10.33 into 10.335, and rounding days before converting to hours turned it into 6.
- Show the count next to an average: one 33.5 h ticket made urgent tickets look slower than low-priority ones.

**Subqueries**
- A subquery gives `WHERE` a ready-made aggregate (`WHERE x > (SELECT AVG(x) ...)`); `WHERE x > AVG(x)` raises `ORA-00934`.
- A subquery used with `=` must return one row, or `ORA-01427`. Use `IN` for lists.
- Computing a value once in `FROM` (`CROSS JOIN` a one-row result) lets the report show the same number it filtered on.
- The outer query must repeat the conditions the subquery used, or the value means something else outside.
- In a correlated subquery the alias decides everything: an outer alias used by mistake made an `IN` always true, with no error.
- `NOT IN` returns nothing when the list contains a NULL. `NOT EXISTS` has no such trap.

**Transactions and changes**
- Before an `UPDATE` or `DELETE`, run a `SELECT` with the same `WHERE`; if "N rows updated" is not the number you expected, `ROLLBACK`. An `UPDATE` without `WHERE` reported 16 rows.
- Uncommitted changes are visible only to their own session and lock the rows. Reading never blocks; two sessions writing the same row do: the second one waits with no error.
- If two sessions change the same row, the last commit wins and the first change is silently lost.
- SQL*Plus `EXIT` commits pending work by default.
- `ROLLBACK` cannot undo a commit. Committed damage was repaired with Flashback Query (`AS OF TIMESTAMP`), which only works while Oracle still keeps the old versions; after that, only a backup is left.
- Sequence numbers are never given back, even after a `ROLLBACK`. Gaps in generated IDs are normal.
- Every DDL statement (`ALTER`, `CREATE`, `DROP`) commits pending work implicitly. Close the transaction on purpose before running one.

**Errors and constraints**
- Read the whole message. 26ai adds the column and the offending value (`ORA-03301`, `ORA-03302`); 19c often says only `invalid number` or a constraint name.
- `ORA-00942` also means "no privilege": Oracle does not distinguish a missing table from one you cannot see.
- Unnamed constraints get `SYS_C` names. `USER_CONSTRAINTS` joined to `USER_CONS_COLUMNS` translates them, and `R_CONSTRAINT_NAME` leads from a foreign key to the key it references. Better: name constraints in the `CREATE TABLE`.
- One foreign key raises two errors: `ORA-02291` for a child without a parent, `ORA-02292` for deleting a parent that still has children.
- `WHERE` keeps only *true*, but `CHECK` rejects only *false*: NULL passes a `CHECK`. A mandatory column also needs `NOT NULL`.
- Comparing a `VARCHAR2` column with a number converts the column on every row: one client's dashed phone broke a search for a different client, and no index can be used. Compare text with text.
- Look for dirty data by describing what is valid (`[^0-9]`), not the bad character you already know (`[-]`).
- A rule cannot be added while existing rows break it (`ORA-02293`). Count, fix, verify and commit the cleanup first, then add the constraint.
- Dictionary names are stored in uppercase. A lowercase literal returns no rows and no error.

## How to run

1. As `SYSTEM`, connected to `localhost:1521/FREEPDB1`, run [`setup/00_create_user.sql`](setup/00_create_user.sql). It asks for the new user's password.
2. Connect as `practica` and run [`setup/01_schema_and_data.sql`](setup/01_schema_and_data.sql) as a script. Check that `SELECT COUNT(*) FROM tickets;` returns 15.
3. Open the files in [`solutions/`](solutions), or the original notebook in [`notebook/`](notebook) with the SQL Developer extension.

## Repository layout

```
setup/
  00_create_user.sql        least-privilege practice user
  01_schema_and_data.sql    tables, constraints, sequence and sample data
  02_cerrar_ticket.sql      PL/SQL procedure used in level 9
solutions/
  level1_explore.sql ... level8_errors.sql   queries, results and notes per level
notebook/
  practica.sqlnb            original VS Code SQL notebook with captured outputs
EXERCISES.md                all exercises with expected results
```

The schema, sample data and exercise statements come from a guided study plan. The queries in `solutions/` and in the notebook are my own work from the practice sessions, tidied for readability. The results shown under each query come from Oracle AI Database 26ai Free.
