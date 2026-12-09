CREATE EXTENSION IF NOT EXISTS postgis;

-- Таблица операторов
CREATE TABLE bike_operators (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

-- Станции проката (Точки)
CREATE TABLE bike_stations (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    capacity INT CHECK (capacity > 0),
    operator_id INT REFERENCES bike_operators(id),
    geometry GEOMETRY(Point, 32643) NOT NULL
);
CREATE INDEX idx_stations_geom ON bike_stations USING GIST (geometry);

-- Остановки транспорта (Точки)
CREATE TABLE transit_stops (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    geometry GEOMETRY(Point, 32643) NOT NULL
);
CREATE INDEX idx_stops_geom ON transit_stops USING GIST (geometry);

-- Велодорожки (Линии)
CREATE TABLE bike_paths (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    path_type VARCHAR(50),
    geometry GEOMETRY(LineString, 32643) NOT NULL
);
CREATE INDEX idx_paths_geom ON bike_paths USING GIST (geometry);

-- Маршруты от станций до остановок (Линии)
CREATE TABLE stop_routes (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    station_id INT REFERENCES bike_stations(id),
    stop_id INT REFERENCES transit_stops(id),
    geometry GEOMETRY(LineString, 32643) NOT NULL
);
CREATE INDEX idx_routes_geom ON stop_routes USING GIST (geometry);

-- Жилые кварталы (Полигоны)
CREATE TABLE residential_blocks (
    id SERIAL PRIMARY KEY,
    code VARCHAR(20) UNIQUE NOT NULL,
    geometry GEOMETRY(Polygon, 32643) NOT NULL
);
CREATE INDEX idx_blocks_geom ON residential_blocks USING GIST (geometry);

-- Территории обслуживания (Полигоны)
CREATE TABLE service_areas (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    operator_id INT REFERENCES bike_operators(id),
    geometry GEOMETRY(Polygon, 32643) NOT NULL
);
CREATE INDEX idx_areas_geom ON service_areas USING GIST (geometry);