-- =====================================================================
-- Level 4 - Joins
-- INNER JOIN, LEFT JOIN, join chains, anti-join.
-- Results were captured in Oracle AI Database 26ai Free.
-- =====================================================================


-- 4.0 Ticket with its client name -----------------------------------------
-- INNER JOIN cannot lose a ticket here: cliente_id is NOT NULL and a
-- foreign key, so every ticket has a client that exists.
SELECT t.ticket_id, t.asunto, c.nombre AS cliente
FROM   tickets t
JOIN   clientes c ON t.cliente_id = c.cliente_id
ORDER  BY t.ticket_id;
/*
TICKET_ID  ASUNTO                                CLIENTE
---------  ------------------------------------  -------------------
1001       No puede iniciar sesion               Ferreteria El Clavo
1002       Factura no se imprime                 Panaderia Dona Lia
1003       Error ORA-00942 al abrir reporte      Agro Cartago S.A.
1004       Lentitud en modulo de inventario      Ferreteria El Clavo
1005       Usuario bloqueado                     Clinica Vida
1006       Cambio de contrasena                  Transportes Rapidos
1007       Integracion con pasarela de pago      Hotel Volcan
1008       Duda sobre reporte mensual            Panaderia Dona Lia
1009       Importacion de Excel falla            Agro Cartago S.A.
1010       Instalacion en equipo nuevo           Libreria Letras
1011       Datos duplicados en clientes          Ferreteria El Clavo
1012       Correo de notificaciones no llega     Hotel Volcan
1013       Error al generar factura electronica  Clinica Vida
1014       Solicitud de capacitacion             Transportes Rapidos
1015       Backup no se ejecuto                  Ferreteria El Clavo
Client 8 (Taller Mecanico JR) never appears: it has no tickets.
*/


-- 4.1 Add the technician name: 12 rows, not 15 ------------------------------
-- Tickets 1005, 1008 and 1014 have tecnico_id NULL, and "NULL = te.tecnico_id"
-- is UNKNOWN for every technician, so the INNER JOIN drops them.
-- Both CLIENTES and TECNICOS have a NOMBRE column: an unqualified
-- "nombre" raises ORA-00918 (column ambiguously defined).
SELECT t.ticket_id, t.asunto, c.nombre AS cliente, te.nombre AS tecnico
FROM   tickets t
JOIN   clientes c  ON t.cliente_id = c.cliente_id
JOIN   tecnicos te ON t.tecnico_id = te.tecnico_id;
/*
TICKET_ID  ASUNTO                                CLIENTE              TECNICO
---------  ------------------------------------  -------------------  ------------
1001       No puede iniciar sesion               Ferreteria El Clavo  Ana Mora
1004       Lentitud en modulo de inventario      Ferreteria El Clavo  Ana Mora
1011       Datos duplicados en clientes          Ferreteria El Clavo  Carla Vargas
1015       Backup no se ejecuto                  Ferreteria El Clavo  Ana Mora
1002       Factura no se imprime                 Panaderia Dona Lia   Luis Quesada
1003       Error ORA-00942 al abrir reporte      Agro Cartago S.A.    Carla Vargas
1009       Importacion de Excel falla            Agro Cartago S.A.    Ana Mora
1013       Error al generar factura electronica  Clinica Vida         Luis Quesada
1006       Cambio de contrasena                  Transportes Rapidos  Luis Quesada
1010       Instalacion en equipo nuevo           Libreria Letras      Luis Quesada
1007       Integracion con pasarela de pago      Hotel Volcan         Carla Vargas
1012       Correo de notificaciones no llega     Hotel Volcan         Ana Mora
Left without ORDER BY on purpose: with a three-table join Oracle picked
another plan and the rows came back grouped by client. No ORDER BY, no
guaranteed order.
*/


-- 4.2 All 15 tickets, unassigned ones on top ---------------------------------
-- Joins run as a chain: each one takes everything above it as its left
-- side. Only the TECNICOS join can lose rows, so only that one is LEFT.
-- Sort by the raw column: the NVL label is never NULL, so
-- "ORDER BY tecnico NULLS FIRST" would sort 'SIN ASIGNAR' alphabetically.
SELECT t.ticket_id,
       t.asunto,
       c.nombre                      AS cliente,
       NVL(te.nombre, 'SIN ASIGNAR') AS tecnico
FROM   tickets t
JOIN   clientes c       ON t.cliente_id = c.cliente_id
LEFT JOIN tecnicos te   ON t.tecnico_id = te.tecnico_id
ORDER  BY te.nombre NULLS FIRST, t.ticket_id;
/*
TICKET_ID  ASUNTO                                CLIENTE              TECNICO
---------  ------------------------------------  -------------------  ------------
1005       Usuario bloqueado                     Clinica Vida         SIN ASIGNAR
1008       Duda sobre reporte mensual            Panaderia Dona Lia   SIN ASIGNAR
1014       Solicitud de capacitacion             Transportes Rapidos  SIN ASIGNAR
1001       No puede iniciar sesion               Ferreteria El Clavo  Ana Mora
1004       Lentitud en modulo de inventario      Ferreteria El Clavo  Ana Mora
1009       Importacion de Excel falla            Agro Cartago S.A.    Ana Mora
1012       Correo de notificaciones no llega     Hotel Volcan         Ana Mora
1015       Backup no se ejecuto                  Ferreteria El Clavo  Ana Mora
1003       Error ORA-00942 al abrir reporte      Agro Cartago S.A.    Carla Vargas
1007       Integracion con pasarela de pago      Hotel Volcan         Carla Vargas
1011       Datos duplicados en clientes          Ferreteria El Clavo  Carla Vargas
1002       Factura no se imprime                 Panaderia Dona Lia   Luis Quesada
1006       Cambio de contrasena                  Transportes Rapidos  Luis Quesada
1010       Instalacion en equipo nuevo           Libreria Letras      Luis Quesada
1013       Error al generar factura electronica  Clinica Vida         Luis Quesada
*/


-- 4.3 Technicians with no tickets (anti-join) --------------------------------
-- Start from TECNICOS so the LEFT JOIN keeps every technician, then keep
-- the rows where no ticket matched. Test the right table's primary key:
-- it is never NULL on a real row (t.cerrado would also be NULL for any
-- open ticket).
--
-- Mistake made on the way: an extra "JOIN clientes c ON te.tecnico_id =
-- c.cliente_id" ran without error and paired Diego (technician 4) with
-- Clinica Vida (client 4). TECNICOS and CLIENTES have no direct
-- relationship. Every ON must follow a real foreign key.
SELECT te.nombre AS tecnico
FROM   tecnicos te
LEFT JOIN tickets t ON t.tecnico_id = te.tecnico_id
WHERE  t.ticket_id IS NULL;
/*
TECNICO
-----------
Diego Rojas
*/
