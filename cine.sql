-- =====================================================
-- Proyecto Final: Sistema Cine (PostgreSQL)
-- Cristian Eliezer Guelce Dominici - A00124426
-- Tablas: peliculas, salas, funciones, boletos
-- =====================================================

-- Limpiar si ya existen (para poder re-ejecutar el script)
DROP TABLE IF EXISTS boletos   CASCADE;
DROP TABLE IF EXISTS funciones CASCADE;
DROP TABLE IF EXISTS salas     CASCADE;
DROP TABLE IF EXISTS peliculas CASCADE;

-- =====================================================
-- PARTE 1: CREACIÓN DE TABLAS
-- =====================================================

-- Películas del cine
CREATE TABLE peliculas (
    id            SERIAL PRIMARY KEY,
    titulo        VARCHAR(100) NOT NULL UNIQUE,
    genero        VARCHAR(50)  NOT NULL,
    duracion_min  INTEGER      NOT NULL CHECK (duracion_min > 0),
    clasificacion VARCHAR(5)   NOT NULL CHECK (clasificacion IN ('TP', '+7', '+13', '+16', '+18')),
    anio          INTEGER      NOT NULL CHECK (anio >= 1900)
);

-- Salas del cine
CREATE TABLE salas (
    id        SERIAL PRIMARY KEY,
    nombre    VARCHAR(50) NOT NULL UNIQUE,
    capacidad INTEGER     NOT NULL CHECK (capacidad > 0),
    tipo      VARCHAR(10) NOT NULL CHECK (tipo IN ('2D', '3D', 'IMAX', 'VIP'))
);

-- Funciones: tabla intermedia (muchos a muchos entre películas y salas)
CREATE TABLE funciones (
    id          SERIAL PRIMARY KEY,
    pelicula_id INTEGER       NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    sala_id     INTEGER       NOT NULL REFERENCES salas(id)     ON DELETE CASCADE,
    fecha_hora  TIMESTAMP     NOT NULL,
    precio      NUMERIC(8, 2) NOT NULL CHECK (precio > 0),
    UNIQUE (sala_id, fecha_hora)   -- una sala no puede tener dos funciones a la misma hora
);

-- Boletos vendidos para cada función
CREATE TABLE boletos (
    id            SERIAL PRIMARY KEY,
    funcion_id    INTEGER       NOT NULL REFERENCES funciones(id) ON DELETE CASCADE,
    cliente       VARCHAR(100)  NOT NULL,
    asiento       VARCHAR(5)    NOT NULL,
    precio_pagado NUMERIC(8, 2) NOT NULL CHECK (precio_pagado > 0),
    fecha_compra  DATE          NOT NULL DEFAULT CURRENT_DATE,
    UNIQUE (funcion_id, asiento)   -- un asiento solo se vende una vez por función
);

-- =====================================================
-- INSERTS (mínimo 8 registros por tabla)
-- =====================================================

INSERT INTO peliculas (titulo, genero, duracion_min, clasificacion, anio) VALUES
('Avatar: El camino del agua', 'Ciencia ficción', 192, '+13', 2022),
('Coco',                       'Animación',       105, 'TP',  2017),
('Oppenheimer',                'Drama',           180, '+16', 2023),
('Intensamente 2',             'Animación',        96, 'TP',  2024),
('Dune: Parte Dos',            'Ciencia ficción', 166, '+13', 2024),
('Top Gun: Maverick',          'Acción',          130, '+13', 2022),
('Barbie',                     'Comedia',         114, '+7',  2023),
('El Conjuro',                 'Terror',          112, '+16', 2013),
('Interestelar',               'Ciencia ficción', 169, '+13', 2014);

INSERT INTO salas (nombre, capacidad, tipo) VALUES
('Sala 1', 120, '2D'),
('Sala 2', 100, '2D'),
('Sala 3',  90, '3D'),
('Sala 4',  90, '3D'),
('Sala 5', 200, 'IMAX'),
('Sala 6', 180, 'IMAX'),
('Sala 7',  40, 'VIP'),
('Sala 8',  30, 'VIP');

INSERT INTO funciones (pelicula_id, sala_id, fecha_hora, precio) VALUES
(1, 5, '2026-12-10 18:00', 450),
(1, 3, '2026-12-10 21:00', 350),
(2, 1, '2026-12-10 15:00', 250),
(3, 5, '2026-12-11 19:00', 450),
(4, 2, '2026-12-11 14:00', 250),
(5, 6, '2026-12-11 20:00', 450),
(6, 3, '2026-12-12 18:30', 350),
(7, 7, '2026-12-12 20:00', 600),
(8, 4, '2026-12-12 22:00', 350),
(2, 2, '2026-12-13 16:00', 250),
(3, 8, '2026-12-13 19:30', 600),
(5, 5, '2026-12-13 21:30', 450);

INSERT INTO boletos (funcion_id, cliente, asiento, precio_pagado, fecha_compra) VALUES
(1,  'Carlos Pérez',     'A1', 450, '2026-12-05'),
(1,  'María Gómez',      'A2', 450, '2026-12-05'),
(1,  'Luis Martínez',    'B5', 450, '2026-12-06'),
(2,  'Ana Rodríguez',    'C3', 350, '2026-12-06'),
(3,  'Pedro Santos',     'D4', 250, '2026-12-06'),
(3,  'Laura Díaz',       'D5', 250, '2026-12-07'),
(4,  'Juan Torres',      'E1', 450, '2026-12-07'),
(4,  'Sofía Ramírez',    'E2', 450, '2026-12-07'),
(5,  'Miguel Castillo',  'F3', 250, '2026-12-08'),
(6,  'Carla Núñez',      'G7', 450, '2026-12-08'),
(7,  'José Fernández',   'H2', 350, '2026-12-08'),
(8,  'Elena Vargas',     'V1', 600, '2026-12-09'),
(9,  'Roberto Peña',     'J6', 350, '2026-12-09'),
(11, 'Daniela Cruz',     'V4', 600, '2026-12-09'),
(12, 'Andrés Medina',    'K8', 450, '2026-12-10'),
(12, 'Camila Reyes',     'K9', 450, '2026-12-10');

-- =====================================================
-- PARTE 2: CONSULTAS SELECT (10 o más)
-- =====================================================

-- 1. Listar todas las películas ordenadas por título (ORDER BY)
SELECT id, titulo, genero, duracion_min, clasificacion
FROM peliculas
ORDER BY titulo;

-- 2. Películas de más de 120 minutos (WHERE + ORDER BY)
SELECT titulo, duracion_min
FROM peliculas
WHERE duracion_min > 120
ORDER BY duracion_min DESC;

-- 3. Funciones con película y sala (INNER JOIN)
SELECT p.titulo, s.nombre AS sala, s.tipo, f.fecha_hora, f.precio
FROM funciones f
INNER JOIN peliculas p ON p.id = f.pelicula_id
INNER JOIN salas s     ON s.id = f.sala_id
ORDER BY f.fecha_hora;

-- 4. Películas que no tienen funciones programadas (LEFT JOIN)
SELECT p.titulo
FROM peliculas p
LEFT JOIN funciones f ON f.pelicula_id = p.id
WHERE f.id IS NULL;

-- 5. Boletos vendidos por función (GROUP BY)
SELECT f.id AS funcion, p.titulo, COUNT(b.id) AS boletos_vendidos
FROM funciones f
INNER JOIN peliculas p ON p.id = f.pelicula_id
LEFT JOIN boletos b    ON b.funcion_id = f.id
GROUP BY f.id, p.titulo
ORDER BY boletos_vendidos DESC;

-- 6. Películas con más de 2 boletos vendidos (GROUP BY + HAVING)
SELECT p.titulo, COUNT(b.id) AS total_boletos
FROM peliculas p
INNER JOIN funciones f ON f.pelicula_id = p.id
INNER JOIN boletos b   ON b.funcion_id = f.id
GROUP BY p.titulo
HAVING COUNT(b.id) > 2
ORDER BY total_boletos DESC;

-- 7. Ingresos totales por película (SUM + GROUP BY)
SELECT p.titulo, SUM(b.precio_pagado) AS ingresos
FROM peliculas p
INNER JOIN funciones f ON f.pelicula_id = p.id
INNER JOIN boletos b   ON b.funcion_id = f.id
GROUP BY p.titulo
ORDER BY ingresos DESC;

-- 8. Funciones con precio mayor al promedio (subconsulta)
SELECT f.id, p.titulo, f.precio
FROM funciones f
INNER JOIN peliculas p ON p.id = f.pelicula_id
WHERE f.precio > (SELECT AVG(precio) FROM funciones)
ORDER BY f.precio DESC;

-- 9. Salas con capacidad mayor al promedio (subconsulta)
SELECT nombre, tipo, capacidad
FROM salas
WHERE capacidad > (SELECT AVG(capacidad) FROM salas)
ORDER BY capacidad DESC;

-- 10. Detalle de cada boleto: cliente, película, sala y asiento (JOIN de 4 tablas)
SELECT b.cliente, p.titulo, s.nombre AS sala, b.asiento, b.precio_pagado
FROM boletos b
INNER JOIN funciones f ON f.id = b.funcion_id
INNER JOIN peliculas p ON p.id = f.pelicula_id
INNER JOIN salas s     ON s.id = f.sala_id
ORDER BY b.cliente;

-- 11. Porcentaje de ocupación por función (COUNT + operación)
SELECT p.titulo, s.nombre AS sala,
       COUNT(b.id) AS vendidos, s.capacidad,
       ROUND(COUNT(b.id) * 100.0 / s.capacidad, 2) AS porcentaje_ocupacion
FROM funciones f
INNER JOIN peliculas p ON p.id = f.pelicula_id
INNER JOIN salas s     ON s.id = f.sala_id
LEFT JOIN boletos b    ON b.funcion_id = f.id
GROUP BY f.id, p.titulo, s.nombre, s.capacidad
ORDER BY porcentaje_ocupacion DESC;

-- 12. Películas por género (COUNT + GROUP BY)
SELECT genero, COUNT(*) AS cantidad
FROM peliculas
GROUP BY genero
ORDER BY cantidad DESC;
