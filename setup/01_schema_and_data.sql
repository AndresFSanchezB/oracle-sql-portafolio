-- =====================================================================
-- 01_schema_and_data.sql
-- Help desk schema (clients, technicians, tickets) and sample data.
-- Run as user PRACTICA on FREEPDB1, as a script (F5 in SQL Developer).
-- It can be re-run: it drops and recreates every object.
-- Check after loading: 15 tickets, 8 clientes, 4 tecnicos.
-- =====================================================================
DROP TABLE IF EXISTS tickets;
DROP TABLE IF EXISTS clientes;
DROP TABLE IF EXISTS tecnicos;
DROP SEQUENCE IF EXISTS seq_ticket;

CREATE TABLE tecnicos (
  tecnico_id  NUMBER       PRIMARY KEY,
  nombre      VARCHAR2(50) NOT NULL,
  nivel       NUMBER(1)    CHECK (nivel BETWEEN 1 AND 3)
);

CREATE TABLE clientes (
  cliente_id  NUMBER       PRIMARY KEY,
  nombre      VARCHAR2(60) NOT NULL,
  correo      VARCHAR2(80) UNIQUE,
  telefono    VARCHAR2(20),
  provincia   VARCHAR2(20)
);

CREATE TABLE tickets (
  ticket_id   NUMBER        PRIMARY KEY,
  cliente_id  NUMBER        NOT NULL REFERENCES clientes (cliente_id),
  tecnico_id  NUMBER        REFERENCES tecnicos (tecnico_id),
  asunto      VARCHAR2(100) NOT NULL,
  prioridad   VARCHAR2(10)  CHECK (prioridad IN ('BAJA', 'MEDIA', 'ALTA')),
  estado      VARCHAR2(12)  DEFAULT 'ABIERTO' CHECK (estado IN ('ABIERTO', 'EN_PROCESO', 'CERRADO')),
  creado      DATE          NOT NULL,
  cerrado     DATE
);

CREATE SEQUENCE seq_ticket START WITH 1016;

INSERT INTO tecnicos VALUES (1, 'Ana Mora', 2);
INSERT INTO tecnicos VALUES (2, 'Luis Quesada', 1);
INSERT INTO tecnicos VALUES (3, 'Carla Vargas', 3);
INSERT INTO tecnicos VALUES (4, 'Diego Rojas', 1);

INSERT INTO clientes VALUES (1, 'Ferreteria El Clavo', 'ventas@elclavo.cr', '24401122', 'Alajuela');
INSERT INTO clientes VALUES (2, 'Panaderia Dona Lia', 'lia@panlia.cr', '22223344', 'San Jose');
INSERT INTO clientes VALUES (3, 'Agro Cartago S.A.', 'info@agrocartago.cr', '25515566', 'Cartago');
INSERT INTO clientes VALUES (4, 'Clinica Vida', 'admin@clinicavida.cr', '2440-7788', 'Alajuela');
INSERT INTO clientes VALUES (5, 'Transportes Rapidos', 'ops@trapidos.cr', NULL, 'Heredia');
INSERT INTO clientes VALUES (6, 'Libreria Letras', NULL, '22609900', 'Heredia');
INSERT INTO clientes VALUES (7, 'Hotel Volcan', 'reservas@hotelvolcan.cr', '24601234', 'Alajuela');
INSERT INTO clientes VALUES (8, 'Taller Mecanico JR', 'jr@tallerjr.cr', '27701111', 'Puntarenas');

INSERT INTO tickets VALUES (1001, 1, 1,    'No puede iniciar sesion',              'ALTA',  'CERRADO',    TO_DATE('2026-11-02 08:10', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-02 10:40', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1002, 2, 2,    'Factura no se imprime',                'MEDIA', 'CERRADO',    TO_DATE('2026-11-03 09:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-04 15:30', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1003, 3, 3,    'Error ORA-00942 al abrir reporte',     'ALTA',  'CERRADO',    TO_DATE('2026-11-05 13:20', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-05 17:00', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1004, 1, 1,    'Lentitud en modulo de inventario',     'MEDIA', 'EN_PROCESO', TO_DATE('2026-11-10 07:45', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1005, 4, NULL, 'Usuario bloqueado',                    'ALTA',  'ABIERTO',    TO_DATE('2026-11-20 08:05', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1006, 5, 2,    'Cambio de contrasena',                 'BAJA',  'CERRADO',    TO_DATE('2026-11-11 11:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-11 11:20', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1007, 7, 3,    'Integracion con pasarela de pago',     'ALTA',  'EN_PROCESO', TO_DATE('2026-11-12 14:10', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1008, 2, NULL, 'Duda sobre reporte mensual',           'BAJA',  'ABIERTO',    TO_DATE('2026-11-24 16:00', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1009, 3, 1,    'Importacion de Excel falla',           'MEDIA', 'CERRADO',    TO_DATE('2026-11-13 10:30', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-16 09:00', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1010, 6, 2,    'Instalacion en equipo nuevo',          'BAJA',  'CERRADO',    TO_DATE('2026-11-14 08:00', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-14 12:00', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1011, 1, 3,    'Datos duplicados en clientes',         'ALTA',  'CERRADO',    TO_DATE('2026-11-17 09:15', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-18 18:45', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1012, 7, 1,    'Correo de notificaciones no llega',    'MEDIA', 'EN_PROCESO', TO_DATE('2026-11-18 13:00', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1013, 4, 2,    'Error al generar factura electronica', 'ALTA',  'CERRADO',    TO_DATE('2026-11-19 07:30', 'YYYY-MM-DD HH24:MI'), TO_DATE('2026-11-19 09:10', 'YYYY-MM-DD HH24:MI'));
INSERT INTO tickets VALUES (1014, 5, NULL, 'Solicitud de capacitacion',            'BAJA',  'ABIERTO',    TO_DATE('2026-11-25 10:00', 'YYYY-MM-DD HH24:MI'), NULL);
INSERT INTO tickets VALUES (1015, 1, 1,    'Backup no se ejecuto',                 'ALTA',  'ABIERTO',    TO_DATE('2026-11-26 06:50', 'YYYY-MM-DD HH24:MI'), NULL);

COMMIT;
