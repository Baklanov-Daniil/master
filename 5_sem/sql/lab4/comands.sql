-- О1. Точки и зоны (Статус принадлежности)
SELECT 
    ts.id, 
    ts.name,
	ts.geometry,
    CASE 
        WHEN ST_Within(ts.geometry, sa.geometry) THEN 'внутри'
        WHEN ST_Touches(ts.geometry, sa.geometry) THEN 'на границе'
        ELSE 'снаружи'
    END AS status
FROM transit_stops ts, service_areas sa 
WHERE sa.name = 'Central Zone';

-- О2. Расстояния между точками
SELECT 
    ts.id AS stop_id, 
    ts.name AS neighbor_name, 
    ROUND(ST_Distance(ts.geometry, ref.geometry)::numeric, 2) AS distance_m,
    ts.geometry
FROM transit_stops ts
CROSS JOIN (
    SELECT geometry FROM transit_stops WHERE name = 'Stop-Metro-A'
) ref
WHERE ST_DWithin(ts.geometry, ref.geometry, 500) 
AND ts.id != 1
ORDER BY distance_m, ts.id;

-- О3. Пересечения линий (ST_Crosses)
SELECT 
    bp1.id || '-' || bp2.id AS pair_id,
    bp1.name AS path1_name,
    bp2.name AS path2_name,
    ST_Intersection(bp1.geometry, bp2.geometry) AS intersection_geom
FROM bike_paths bp1
JOIN bike_paths bp2 
    ON ST_Crosses(bp1.geometry, bp2.geometry)
WHERE bp1.id < bp2.id; 

-- О4. Длина линии в зоне
SELECT 
    bp.id AS path_id, 
    rb.code AS block_code,
    ST_Length(ST_Intersection(bp.geometry, rb.geometry)) AS length_in_block
FROM bike_paths bp, residential_blocks rb
WHERE ST_Intersects(bp.geometry, rb.geometry)
AND ST_GeometryType(ST_Intersection(bp.geometry, rb.geometry)) != 'ST_Point';

-- О5. Общая площадь полигонов
SELECT 
    sa1.name AS zone1_id, 
    sa2.name AS zone2_id,
    ST_Area(ST_Intersection(sa1.geometry, sa2.geometry)) AS overlap_area_m2,
    ST_Intersection(sa1.geometry, sa2.geometry) AS overlap_geom
FROM service_areas sa1, service_areas sa2
WHERE sa1.id < sa2.id AND ST_Intersects(sa1.geometry, sa2.geometry);

-- B1. Найдите остановки не дальше 300 м от любой станции проката
SELECT 
    ts.id AS stop_id,
    ts.name AS stop_name,
    bs.id AS nearest_station_id,
    bs.name AS nearest_station_name,
    ROUND(ST_Distance(ts.geometry, bs.geometry)::numeric, 2) AS distance_m,
    ST_MakeLine(ARRAY[ts.geometry, bs.geometry]) AS connector_geom 
FROM transit_stops ts
CROSS JOIN LATERAL (
    SELECT s.id, s.name, s.geometry
    FROM bike_stations s
    WHERE ST_DWithin(ts.geometry, s.geometry, 300) 
    ORDER BY 
        ST_Distance(ts.geometry, s.geometry), 
        s.id ASC                             
    LIMIT 1                                  
) bs;

-- В2. Доступ к велодорожке. Для станций на расстоянии свыше 150 м от ближайшей велодорожки постройте кратчайший соединительный отрезок до неё.
WITH nearest_path AS (
    SELECT 
        bs.id AS station_id,
        bs.name AS station_name,
        bp.id AS path_id,
        bp.name AS path_name,
        ST_Distance(bs.geometry, bp.geometry) AS dist_m,
        ST_ShortestLine(bs.geometry, bp.geometry) AS connector_geom
    FROM bike_stations bs
    CROSS JOIN LATERAL (
        SELECT p.id, p.name, p.geometry
        FROM bike_paths p
        ORDER BY 
            ST_Distance(bs.geometry, p.geometry), 
            p.id ASC                            
        LIMIT 1                                 
    ) bp
)
SELECT 
    station_id,
    station_name,
    path_id,
    path_name,
    ROUND(dist_m::numeric, 2) AS distance_to_path_m,
    connector_geom
FROM nearest_path
WHERE dist_m > 150

-- B3.  Покрытие  кварталов.  Для  каждого  жилого  квартала  вычислите долю площади, покрытую территориями обслуживания. Покажите кварталы с покрытием менее 70 %, включая кварталы с нулевым покрытием
WITH unified_zones AS (
    SELECT ST_Union(geometry) AS geom 
    FROM service_areas
),
calc_coverage AS (
    SELECT 
        rb.id,
        rb.code,
        rb.geometry,
        ST_Area(rb.geometry) AS total_area,
        COALESCE(ST_Area(ST_Intersection(rb.geometry, uz.geom)), 0) AS covered_area
    FROM residential_blocks rb
    CROSS JOIN unified_zones uz
)
SELECT 
    id,
    code,
    geometry,
    ROUND((covered_area / NULLIF(total_area, 0))::numeric * 100, 2) AS coverage_pct
FROM calc_coverage
WHERE coverage_pct < 70;