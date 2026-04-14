-- ============================================================
--  SISTEMA DE MATRÍCULA UNIVERSITARIA — CUC
--  TI-152 Administración de Bases de Datos
--  Estudiante: Fabricio Jiménez Brenes
--  MySQL 8.x compatible
-- ============================================================

CREATE DATABASE IF NOT EXISTS sistema_matricula
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE sistema_matricula;

-- ============================================================
-- 1. USUARIO
-- ============================================================
CREATE TABLE usuario (
  id_usuario        INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre            VARCHAR(120)  NOT NULL,
  correo_institucional VARCHAR(150) NOT NULL UNIQUE,
  rol               ENUM('admin','estudiante','tesoreria','docente') NOT NULL DEFAULT 'estudiante',
  estado            ENUM('activo','inactivo','bloqueado') NOT NULL DEFAULT 'activo',
  created_at        DATETIME DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================================
-- 2. AUTENTICACIÓN SSO  (RF-01)
-- ============================================================
CREATE TABLE autenticacion_sso (
  id_sso      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario  INT UNSIGNED NOT NULL,
  proveedor   VARCHAR(60)  NOT NULL,   -- 'google','azure','saml'
  token       TEXT         NOT NULL,
  expires_at  DATETIME,
  created_at  DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_sso_usuario FOREIGN KEY (id_usuario)
    REFERENCES usuario(id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 3. PROGRAMA ACADÉMICO
-- ============================================================
CREATE TABLE programa_academico (
  id_programa INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre      VARCHAR(150) NOT NULL,
  nivel       ENUM('tecnico','bachillerato','licenciatura','maestria') NOT NULL DEFAULT 'tecnico',
  duracion    TINYINT UNSIGNED NOT NULL COMMENT 'En cuatrimestres/semestres',
  estado      ENUM('activo','inactivo') NOT NULL DEFAULT 'activo'
) ENGINE=InnoDB;

-- ============================================================
-- 4. ESTUDIANTE
-- ============================================================
CREATE TABLE estudiante (
  id_estudiante    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario       INT UNSIGNED NOT NULL,
  id_programa      INT UNSIGNED NOT NULL,
  carnet           VARCHAR(20)  NOT NULL UNIQUE,
  estado_academico ENUM('activo','egresado','suspendido','retirado') NOT NULL DEFAULT 'activo',
  estado_financiero ENUM('al_dia','deudor','bloqueado') NOT NULL DEFAULT 'al_dia',
  limite_creditos  TINYINT UNSIGNED NOT NULL DEFAULT 18,
  CONSTRAINT fk_est_usuario  FOREIGN KEY (id_usuario)  REFERENCES usuario(id_usuario)  ON DELETE RESTRICT,
  CONSTRAINT fk_est_programa FOREIGN KEY (id_programa) REFERENCES programa_academico(id_programa) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 5. CURSO
-- ============================================================
CREATE TABLE curso (
  id_curso    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  codigo      VARCHAR(20)  NOT NULL UNIQUE,
  nombre      VARCHAR(150) NOT NULL,
  creditos    TINYINT UNSIGNED NOT NULL DEFAULT 3,
  descripcion TEXT,
  id_programa INT UNSIGNED NOT NULL,
  estado      ENUM('activo','inactivo') NOT NULL DEFAULT 'activo',
  CONSTRAINT fk_curso_prog FOREIGN KEY (id_programa) REFERENCES programa_academico(id_programa) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 6. PRERREQUISITO  (RF-07)
-- ============================================================
CREATE TABLE prerrequisito (
  id_curso          INT UNSIGNED NOT NULL,
  id_curso_requisito INT UNSIGNED NOT NULL,
  tipo              ENUM('prerrequisito','correquisito') NOT NULL DEFAULT 'prerrequisito',
  PRIMARY KEY (id_curso, id_curso_requisito, tipo),
  CONSTRAINT fk_pre_curso   FOREIGN KEY (id_curso)           REFERENCES curso(id_curso) ON DELETE CASCADE,
  CONSTRAINT fk_pre_req     FOREIGN KEY (id_curso_requisito) REFERENCES curso(id_curso) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 7. PLAN DE ESTUDIO
-- ============================================================
CREATE TABLE plan_estudio (
  id_plan     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_programa INT UNSIGNED NOT NULL,
  version     VARCHAR(20)  NOT NULL DEFAULT '1.0',
  CONSTRAINT fk_plan_prog FOREIGN KEY (id_programa) REFERENCES programa_academico(id_programa) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE plan_curso (
  id_plan  INT UNSIGNED NOT NULL,
  id_curso INT UNSIGNED NOT NULL,
  PRIMARY KEY (id_plan, id_curso),
  CONSTRAINT fk_pc_plan  FOREIGN KEY (id_plan)  REFERENCES plan_estudio(id_plan)  ON DELETE CASCADE,
  CONSTRAINT fk_pc_curso FOREIGN KEY (id_curso) REFERENCES curso(id_curso)        ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 8. PERIODO ACADÉMICO  (RF-06)
-- ============================================================
CREATE TABLE periodo (
  id_periodo             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre                 VARCHAR(60)  NOT NULL,
  fecha_inicio           DATE         NOT NULL,
  fecha_fin              DATE         NOT NULL,
  fecha_inicio_matricula DATE         NOT NULL,
  fecha_fin_matricula    DATE         NOT NULL,
  estado                 ENUM('planificado','abierto','cerrado') NOT NULL DEFAULT 'planificado'
) ENGINE=InnoDB;

-- ============================================================
-- 9. SECCIÓN  (RF-08, RF-09, RF-10)
-- ============================================================
CREATE TABLE seccion (
  id_seccion  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_curso    INT UNSIGNED NOT NULL,
  id_periodo  INT UNSIGNED NOT NULL,
  id_docente  INT UNSIGNED NOT NULL,
  aula        VARCHAR(40),
  horario     VARCHAR(120),
  cupo        TINYINT UNSIGNED NOT NULL DEFAULT 30,
  CONSTRAINT fk_sec_curso   FOREIGN KEY (id_curso)   REFERENCES curso(id_curso)   ON DELETE RESTRICT,
  CONSTRAINT fk_sec_periodo FOREIGN KEY (id_periodo) REFERENCES periodo(id_periodo) ON DELETE RESTRICT,
  CONSTRAINT fk_sec_docente FOREIGN KEY (id_docente) REFERENCES usuario(id_usuario) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 10. MATRÍCULA  (RF-11 a RF-14)
-- ============================================================
CREATE TABLE matricula (
  id_matricula  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL,
  id_seccion    INT UNSIGNED NOT NULL,
  fecha         DATETIME DEFAULT CURRENT_TIMESTAMP,
  estado        ENUM('pendiente','confirmada','cancelada','lista_espera') NOT NULL DEFAULT 'pendiente',
  CONSTRAINT fk_mat_est FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE RESTRICT,
  CONSTRAINT fk_mat_sec FOREIGN KEY (id_seccion)    REFERENCES seccion(id_seccion)       ON DELETE RESTRICT,
  UNIQUE KEY uq_mat (id_estudiante, id_seccion)
) ENGINE=InnoDB;

-- ============================================================
-- 11. LISTA DE ESPERA
-- ============================================================
CREATE TABLE lista_espera (
  id_lista      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL,
  id_seccion    INT UNSIGNED NOT NULL,
  fecha         DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_le_est FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE CASCADE,
  CONSTRAINT fk_le_sec FOREIGN KEY (id_seccion)    REFERENCES seccion(id_seccion)       ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 12. HISTORIAL ACADÉMICO
-- ============================================================
CREATE TABLE historial_academico (
  id_historial  INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL,
  id_curso      INT UNSIGNED NOT NULL,
  nota          DECIMAL(4,2),
  aprobado      TINYINT(1) NOT NULL DEFAULT 0,
  periodo_ref   INT UNSIGNED,
  CONSTRAINT fk_hist_est   FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE CASCADE,
  CONSTRAINT fk_hist_curso FOREIGN KEY (id_curso)      REFERENCES curso(id_curso)           ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 13. FACTURA  (RF-15, RF-16)
-- ============================================================
CREATE TABLE factura (
  id_factura    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL,
  monto         DECIMAL(10,2) NOT NULL,
  fecha_emision DATETIME DEFAULT CURRENT_TIMESTAMP,
  estado        ENUM('pendiente','pagada','vencida','anulada') NOT NULL DEFAULT 'pendiente',
  CONSTRAINT fk_fac_est FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE factura_detalle (
  id_factura   INT UNSIGNED NOT NULL,
  id_matricula INT UNSIGNED NOT NULL,
  monto_linea  DECIMAL(10,2) NOT NULL DEFAULT 0,
  PRIMARY KEY (id_factura, id_matricula),
  CONSTRAINT fk_fd_fac FOREIGN KEY (id_factura)   REFERENCES factura(id_factura)     ON DELETE CASCADE,
  CONSTRAINT fk_fd_mat FOREIGN KEY (id_matricula) REFERENCES matricula(id_matricula) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 14. PAGO  (RF-17, RF-19)
-- ============================================================
CREATE TABLE pago (
  id_pago    INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_factura INT UNSIGNED NOT NULL,
  fecha      DATETIME DEFAULT CURRENT_TIMESTAMP,
  monto      DECIMAL(10,2) NOT NULL,
  metodo     ENUM('tarjeta','sinpe','transferencia','efectivo') NOT NULL,
  CONSTRAINT fk_pago_fac FOREIGN KEY (id_factura) REFERENCES factura(id_factura) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 15. PASARELA DE PAGO  (RF-17)
-- ============================================================
CREATE TABLE pasarela_pago (
  id_transaccion VARCHAR(80) PRIMARY KEY,
  id_pago        INT UNSIGNED NOT NULL,
  proveedor      VARCHAR(60)  NOT NULL,
  estado         ENUM('exitoso','fallido','pendiente','revertido') NOT NULL DEFAULT 'pendiente',
  fecha          DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_pas_pago FOREIGN KEY (id_pago) REFERENCES pago(id_pago) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ============================================================
-- 16. ESTADO DE CUENTA  (RF-16)
-- ============================================================
CREATE TABLE estado_cuenta (
  id_estado     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL UNIQUE,
  saldo         DECIMAL(10,2) NOT NULL DEFAULT 0.00,
  updated_at    DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_ec_est FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 17. BECA
-- ============================================================
CREATE TABLE beca (
  id_beca       INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_estudiante INT UNSIGNED NOT NULL,
  porcentaje    DECIMAL(5,2) NOT NULL DEFAULT 0.00,
  descripcion   VARCHAR(200),
  activa        TINYINT(1) NOT NULL DEFAULT 1,
  CONSTRAINT fk_beca_est FOREIGN KEY (id_estudiante) REFERENCES estudiante(id_estudiante) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 18. NOTIFICACIÓN  (RF-23, RF-24)
-- ============================================================
CREATE TABLE notificacion (
  id_notificacion INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario      INT UNSIGNED NOT NULL,
  mensaje         TEXT NOT NULL,
  tipo            ENUM('matricula','pago','sistema','academico') NOT NULL DEFAULT 'sistema',
  leida           TINYINT(1) NOT NULL DEFAULT 0,
  fecha           DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_noti_usr FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================================
-- 19. REPORTE  (RF-20, RF-21, RF-22)
-- ============================================================
CREATE TABLE reporte (
  id_reporte     INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  tipo           ENUM('matricula','financiero','academico','auditoria') NOT NULL,
  formato        ENUM('csv','pdf','excel') NOT NULL DEFAULT 'csv',
  fecha_generado DATETIME DEFAULT CURRENT_TIMESTAMP,
  generado_por   INT UNSIGNED,
  CONSTRAINT fk_rep_usr FOREIGN KEY (generado_por) REFERENCES usuario(id_usuario) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
-- 20. AUDITORÍA  (RF-03)
-- ============================================================
CREATE TABLE auditoria (
  id_auditoria   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  id_usuario     INT UNSIGNED,
  accion         ENUM('INSERT','UPDATE','DELETE','SELECT','LOGIN','LOGOUT') NOT NULL,
  tabla_afectada VARCHAR(60),
  detalle        TEXT,
  ip_origen      VARCHAR(45),
  fecha          DATETIME DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_audit_usr FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ============================================================
-- ÍNDICES ADICIONALES
-- ============================================================
CREATE INDEX idx_est_carnet        ON estudiante(carnet);
CREATE INDEX idx_mat_estado        ON matricula(estado);
CREATE INDEX idx_fac_estado        ON factura(estado);
CREATE INDEX idx_audit_fecha       ON auditoria(fecha);
CREATE INDEX idx_sec_periodo       ON seccion(id_periodo);

-- ============================================================
-- DATOS DE PRUEBA
-- ============================================================

-- Usuarios
INSERT INTO usuario (nombre, correo_institucional, rol, estado) VALUES
('Fabricio Jiménez Brenes',  'fabricio@cuc.ac.cr',   'estudiante', 'activo'),
('Ana Rojas Vega',           'ana.rojas@cuc.ac.cr',  'estudiante', 'activo'),
('Luis Solano Mora',         'luis.solano@cuc.ac.cr','estudiante', 'activo'),
('Karen Mora Chinchilla',    'karen.mora@cuc.ac.cr', 'estudiante', 'activo'),
('Mario Castro Pérez',       'mario.castro@cuc.ac.cr','estudiante','activo'),
('Prof. Carlos Vargas',      'cvargas@cuc.ac.cr',    'docente',    'activo'),
('Prof. María Fonseca',      'mfonseca@cuc.ac.cr',   'docente',    'activo'),
('Admin TI',                 'admin@cuc.ac.cr',      'admin',      'activo'),
('Asst. Tesorería',          'atesoreria@cuc.ac.cr', 'tesoreria',  'activo');

-- Programas
INSERT INTO programa_academico (nombre, nivel, duracion) VALUES
('Tecnologías de Información',  'tecnico',       12),
('Ingeniería en Sistemas',      'bachillerato',  16),
('Redes y Telecomunicaciones',  'tecnico',       10);

-- Planes
INSERT INTO plan_estudio (id_programa, version) VALUES (1,'2024-A'),(2,'2024-A'),(3,'2024-A');

-- Cursos
INSERT INTO curso (codigo, nombre, creditos, descripcion, id_programa) VALUES
('TI-152', 'Administración de Base de Datos', 4, 'Diseño, implementación y administración de BD relacionales.', 1),
('BD-101', 'Bases de Datos I',               4, 'Fundamentos de bases de datos y modelo relacional.',         1),
('IS-203', 'Ingeniería de Software',         4, 'Ciclo de vida del software, metodologías ágiles.',           2),
('MA-110', 'Matemática Discreta',            4, 'Lógica, conjuntos, grafos y combinatoria.',                  2),
('RE-215', 'Redes de Computadoras',          3, 'Protocolos TCP/IP, subredes, routing básico.',               3),
('PR-101', 'Programación I',                 4, 'Introducción a la programación estructurada.',               1),
('PR-202', 'Programación II',                4, 'Programación orientada a objetos.',                          1);

-- Prerrequisitos
INSERT INTO prerrequisito (id_curso, id_curso_requisito, tipo) VALUES
(1, 2, 'prerrequisito'),   -- TI-152 requiere BD-101
(2, 4, 'correquisito'),    -- BD-101 correq MA-110
(7, 6, 'prerrequisito');   -- PR-202 requiere PR-101

-- Plan-Curso
INSERT INTO plan_curso (id_plan, id_curso) VALUES
(1,1),(1,2),(1,4),(1,6),(1,7),
(2,3),(2,4),(2,6),(2,7),
(3,5);

-- Periodo
INSERT INTO periodo (nombre, fecha_inicio, fecha_fin, fecha_inicio_matricula, fecha_fin_matricula, estado) VALUES
('2026-I Cuatrimestre', '2026-04-07','2026-07-31','2026-03-17','2026-03-28','abierto');

-- Secciones
INSERT INTO seccion (id_curso, id_periodo, id_docente, aula, horario, cupo) VALUES
(1, 1, 6, 'A-201', 'Lunes y Miércoles 07:00-09:00', 30),
(2, 1, 6, 'A-202', 'Martes y Jueves 07:00-09:00',   30),
(3, 1, 7, 'B-101', 'Lunes y Miércoles 09:00-11:00', 25),
(4, 1, 7, 'B-102', 'Martes y Jueves 09:00-11:00',   40),
(5, 1, 6, 'C-301', 'Viernes 07:00-10:00',           20);

-- Estudiantes
INSERT INTO estudiante (id_usuario, id_programa, carnet, estado_academico, estado_financiero, limite_creditos) VALUES
(1, 1, '2023-001', 'activo', 'al_dia',  18),
(2, 1, '2023-045', 'activo', 'al_dia',  18),
(3, 2, '2022-112', 'activo', 'al_dia',  18),
(4, 1, '2023-088', 'activo', 'al_dia',  18),
(5, 2, '2021-200', 'activo', 'bloqueado',18);

-- Estado de cuenta
INSERT INTO estado_cuenta (id_estudiante, saldo) VALUES
(1,0.00),(2,108000.00),(3,95000.00),(4,0.00),(5,240000.00);

-- Becas
INSERT INTO beca (id_estudiante, porcentaje, descripcion) VALUES
(1, 25.00, 'Beca de excelencia académica');

-- Matrículas
INSERT INTO matricula (id_estudiante, id_seccion, fecha, estado) VALUES
(1, 1, '2026-03-23 14:22:00', 'confirmada'),
(2, 5, '2026-03-22 10:15:00', 'pendiente'),
(3, 3, '2026-03-21 09:00:00', 'pendiente'),
(4, 2, '2026-03-20 11:30:00', 'confirmada');

-- Facturas
INSERT INTO factura (id_estudiante, monto, fecha_emision, estado) VALUES
(4, 120000.00, '2026-03-20 11:35:00', 'pagada'),
(3,  95000.00, '2026-03-21 09:05:00', 'pendiente'),
(5, 240000.00, '2026-02-15 08:00:00', 'vencida'),
(1, 120000.00, '2026-03-23 14:25:00', 'pagada'),
(2, 108000.00, '2026-03-22 10:20:00', 'pendiente');

-- Factura detalles
INSERT INTO factura_detalle (id_factura, id_matricula, monto_linea) VALUES
(1,4,120000.00),(4,1,120000.00),(2,2,108000.00),(3,3,95000.00);

-- Pagos
INSERT INTO pago (id_factura, fecha, monto, metodo) VALUES
(1, '2026-03-20 11:40:00', 120000.00, 'tarjeta'),
(4, '2026-03-23 14:28:00', 120000.00, 'sinpe');

-- Pasarela
INSERT INTO pasarela_pago (id_transaccion, id_pago, proveedor, estado) VALUES
('TXN-20260320-001', 1, 'Credomatic', 'exitoso'),
('TXN-20260323-001', 2, 'SINPE Móvil','exitoso');

-- Historial académico
INSERT INTO historial_academico (id_estudiante, id_curso, nota, aprobado, periodo_ref) VALUES
(1, 2, 82.00, 1, NULL),  -- Fabricio aprobó BD-101
(3, 6, 90.00, 1, NULL),  -- Luis aprobó PR-101
(4, 4, 75.00, 1, NULL);  -- Karen aprobó MA-110

-- Notificaciones
INSERT INTO notificacion (id_usuario, mensaje, tipo, leida) VALUES
(1,'Su matrícula en TI-152-01 fue confirmada exitosamente.','matricula',0),
(1,'Pago de ₡120,000 registrado por SINPE Móvil.','pago',0),
(2,'Recuerde que tiene facturas pendientes de pago.','pago',0),
(5,'Su cuenta está bloqueada por deuda. Saldo: ₡240,000.','sistema',0);

-- Auditoría inicial
INSERT INTO auditoria (id_usuario, accion, tabla_afectada, detalle, ip_origen) VALUES
(8,'INSERT','matricula','id_matricula=1 confirmada','10.0.0.1'),
(8,'INSERT','pago','₡120,000 SINPE TXN-20260323-001','10.0.0.1'),
(9,'UPDATE','factura','F-0004 marcada como pagada','10.0.0.8'),
(8,'INSERT','seccion','TI-152-01 creada para 2026-I','10.0.0.1');