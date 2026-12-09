-- 1. ОЧИСТКА
TRUNCATE TABLE stop_routes CASCADE; -- Если эта таблица есть
TRUNCATE TABLE bike_stations, transit_stops, bike_paths, residential_blocks, service_areas, bike_operators CASCADE;

ALTER SEQUENCE bike_operators_id_seq RESTART WITH 1;
ALTER SEQUENCE bike_stations_id_seq RESTART WITH 1;
ALTER SEQUENCE transit_stops_id_seq RESTART WITH 1;
ALTER SEQUENCE bike_paths_id_seq RESTART WITH 1;
ALTER SEQUENCE residential_blocks_id_seq RESTART WITH 1;
ALTER SEQUENCE service_areas_id_seq RESTART WITH 1;

-- 2. ОПЕРАТОРЫ
INSERT INTO bike_operators (name) VALUES 
('Velobike'),
('CityRide');

-- 3. ЗОНЫ ОБСЛУЖИВАНИЯ (Полигоны)
INSERT INTO service_areas (name, operator_id, geometry) VALUES
('Central Zone', 1, ST_GeomFromText('POLYGON((396500 6095500, 398500 6095500, 398500 6097500, 396500 6097500, 396500 6095500))', 32643)),
('North District', 1, ST_GeomFromText('POLYGON((397000 6097000, 399000 6097000, 399000 6098500, 397000 6098500, 397000 6097000))', 32643)),
('South Industrial', 2, ST_GeomFromText('POLYGON((396000 6094000, 397000 6094000, 397000 6095500, 396000 6095500, 396000 6094000))', 32643));

-- 4. ЖИЛЫЕ КВАРТАЛЫ (Полигоны)
INSERT INTO residential_blocks (code, geometry) VALUES
('BLK-01', ST_GeomFromText('POLYGON((397000 6096000, 397500 6096000, 397500 6096500, 397000 6096500, 397000 6096000))', 32643)),
('BLK-02', ST_GeomFromText('POLYGON((397500 6096500, 398000 6096500, 398000 6097000, 397500 6097000, 397500 6096500))', 32643)),
('BLK-03', ST_GeomFromText('POLYGON((398500 6098000, 399000 6098000, 399000 6098500, 398500 6098500, 398500 6098000))', 32643)),
('BLK-04', ST_GeomFromText('POLYGON((396200 6094500, 396600 6094500, 396600 6095000, 396200 6095000, 396200 6094500))', 32643)),
('BLK-05', ST_GeomFromText('POLYGON((398200 6095000, 398600 6095000, 398600 6095400, 398200 6095400, 398200 6095000))', 32643));

-- 5. СТАНЦИИ ПРОКАТА (Точки)
INSERT INTO bike_stations (name, capacity, operator_id, geometry) VALUES
('Stn-Center-1', 20, 1, ST_GeomFromText('POINT(397200 6096200)', 32643)), 
('Stn-Center-2', 15, 1, ST_GeomFromText('POINT(397800 6096800)', 32643)),
('Stn-North-1',  10, 1, ST_GeomFromText('POINT(398200 6097500)', 32643)),
('Stn-South-1',  5,  2, ST_GeomFromText('POINT(396400 6094800)', 32643)),
('Stn-Remote',   5,  2, ST_GeomFromText('POINT(400000 6099000)', 32643)); 

-- 6. ОСТАНОВКИ ТРАНСПОРТА (Точки)
INSERT INTO transit_stops (name, geometry) VALUES
('Stop-Metro-A', ST_GeomFromText('POINT(397250 6096250)', 32643)),
('Stop-Park-B',  ST_GeomFromText('POINT(397150 6096150)', 32643)),
('Stop-Mall-C',  ST_GeomFromText('POINT(397850 6096850)', 32643)),
('Stop-Univ-D',  ST_GeomFromText('POINT(398250 6097550)', 32643)),
('Stop-Fab-E',   ST_GeomFromText('POINT(396450 6094850)', 32643)),
('Stop-Railway-X', ST_GeomFromText('POINT(399000 6095000)', 32643)),
('Stop-Hospital-Y', ST_GeomFromText('POINT(396000 6098000)', 32643));

-- 7. ВЕЛОДОРОЖКИ (Линии)
INSERT INTO bike_paths (name, path_type, geometry) VALUES
('Path-Main-Avenue', 'protected', ST_GeomFromText('LINESTRING(396500 6095500, 397500 6096500, 398500 6097500)', 32643)),
('Path-Cross-St',    'shared',    ST_GeomFromText('LINESTRING(397000 6097000, 398000 6096000)', 32643)),
('Path-Park-Loop',   'protected', ST_GeomFromText('LINESTRING(397100 6096100, 397300 6096100, 397300 6096300, 397100 6096300)', 32643)),
('Path-South-Link',  'shared',    ST_GeomFromText('LINESTRING(396300 6094700, 396500 6094900)', 32643)),
('Path-North-Trl',   'protected', ST_GeomFromText('LINESTRING(398800 6098200, 399200 6098200)', 32643));