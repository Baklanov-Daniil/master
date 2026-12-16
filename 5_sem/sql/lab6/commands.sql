-- Работа с каталогом
SELECT b.book_id,
       left(b.title, 28) AS title,
       left(b.author, 22) AS author,
       b.size_bytes,
       (bb.book_id IS NOT NULL) AS in_bytea,
       (bl.book_id IS NOT NULL) AS in_lo,
       (bf.book_id IS NOT NULL) AS in_file
FROM book b
LEFT JOIN book_bytea bb USING (book_id)
LEFT JOIN book_lo   bl USING (book_id)
LEFT JOIN book_file bf USING (book_id)
ORDER BY b.book_id;

SELECT book_id, left(title, 28) AS title, size_bytes,
       round(100.0 * size_bytes / SUM(size_bytes) OVER (), 2) AS percent,
       SUM(size_bytes) OVER (ORDER BY size_bytes DESC, book_id ROWS UNBOUNDED PRECEDING) AS cum_bytes
FROM book
ORDER BY size_bytes DESC, book_id
LIMIT 5;

SELECT count(*) AS books, sum(size_bytes) AS total_bytes, pg_size_pretty(sum(size_bytes)) AS total_pretty
FROM book;

-- Проверка целостности
SELECT b.book_id, left(b.title, 26) AS title,
       (octet_length(x.bdata) = b.size_bytes AND encode(sha256(x.bdata),'hex') = b.sha256) AS bytea_ok,
       (octet_length(x.ldata) = b.size_bytes AND encode(sha256(x.ldata),'hex') = b.sha256) AS lo_ok,
       (octet_length(x.fdata) = b.size_bytes AND encode(sha256(x.fdata),'hex') = b.sha256) AS file_ok
FROM book b
JOIN book_bytea bb USING (book_id)
JOIN book_lo   bl USING (book_id)
JOIN book_file bf USING (book_id)
CROSS JOIN LATERAL (
    SELECT bb.data AS bdata,
           lo_get(bl.lo_oid) AS ldata,
           pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || bf.rel_path) AS fdata
) x
ORDER BY b.book_id;

-- Восстановление
CREATE FUNCTION save_bytea(p_data bytea, p_path text) RETURNS integer AS $$
DECLARE tmp oid; ok integer;
BEGIN
    tmp := lo_from_bytea(0, p_data);
    ok  := lo_export(tmp, p_path);
    PERFORM lo_unlink(tmp);
    RETURN ok;
END $$ LANGUAGE plpgsql;

SELECT save_bytea(data,
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/book09_from_bytea.txt') AS ok
FROM book_bytea WHERE book_id = 9;

SELECT lo_export(lo_oid,
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/book09_from_lo.txt') AS ok
FROM book_lo WHERE book_id = 9;

SELECT save_bytea(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path),
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/book09_from_file.txt') AS ok
FROM book_file WHERE book_id = 9;

SELECT v.name AS restored_file,
       octet_length(x.d) AS size_bytes,
       encode(sha256(x.d),'hex') AS sha256,
       (encode(sha256(x.d),'hex') = b.sha256) AS sha_ok
FROM book b
CROSS JOIN (VALUES ('book09_from_bytea.txt'), ('book09_from_lo.txt'), ('book09_from_file.txt')) AS v(name)
CROSS JOIN LATERAL (
    SELECT pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/' || v.name) AS d
) x
WHERE b.book_id = 9;

-- Чтение фрагмента 
SELECT 'original' AS storage,
       encode(substring(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/' || file_name) from 1 for 128),'hex') AS hex
FROM book WHERE book_id = 9
UNION ALL
SELECT 'bytea', encode(substring(data from 1 for 128),'hex') FROM book_bytea WHERE book_id = 9
UNION ALL
SELECT 'large_object', encode(lo_get(lo_oid, 0, 128),'hex') FROM book_lo WHERE book_id = 9
UNION ALL
SELECT 'external', encode(substring(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path) from 1 for 128),'hex')
FROM book_file WHERE book_id = 9;

WITH frag AS (
    SELECT substring(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/' || file_name) from 1 for 128) AS d
    FROM book WHERE book_id = 9
    UNION ALL SELECT substring(data from 1 for 128) FROM book_bytea WHERE book_id = 9
    UNION ALL SELECT lo_get(lo_oid, 0, 128) FROM book_lo WHERE book_id = 9
    UNION ALL SELECT substring(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path) from 1 for 128)
    FROM book_file WHERE book_id = 9
)
SELECT count(*) AS fragments, count(DISTINCT d) AS distinct_fragments, (count(DISTINCT d) = 1) AS all_equal
FROM frag;

-- Поиск
SELECT p.phrase, s.storage,
       coalesce(array_agg(s.book_id ORDER BY s.book_id) FILTER (WHERE s.book_id IS NOT NULL), '{}') AS ids
FROM (VALUES ('я не знаю'), ('алые паруса')) AS p(phrase)
LEFT JOIN LATERAL (
    SELECT b.book_id, 'bytea' AS storage
    FROM book b JOIN book_bytea bb USING (book_id)
    WHERE strpos(lower(convert_from(bb.data,'UTF8')), lower(p.phrase)) > 0
    UNION ALL
    SELECT b.book_id, 'large_object'
    FROM book b JOIN book_lo bl USING (book_id)
    WHERE strpos(lower(convert_from(lo_get(bl.lo_oid),'UTF8')), lower(p.phrase)) > 0
    UNION ALL
    SELECT b.book_id, 'external'
    FROM book b JOIN book_file bf USING (book_id)
    WHERE strpos(lower(convert_from(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || bf.rel_path),'UTF8')), lower(p.phrase)) > 0
) s ON true
GROUP BY p.phrase, s.storage
ORDER BY p.phrase, s.storage;

cd C:\Users\sosat_polezno\Desktop\git\master\5_sem\sql\lab6\external
Select-String -Path *.txt -Pattern "я не знаю" -Encoding UTF8 -List | Select-Object -ExpandProperty Filename
Select-String -Path *.txt -Pattern "алые паруса" -Encoding UTF8 -List | Select-Object -ExpandProperty Filename

-- Тест с удалением
INSERT INTO book (title, author, source_url, file_name, size_bytes, sha256)
SELECT 'TEST: эксперимент с удалением', 'тест', '—', 'test_delete.txt',
       octet_length(d), encode(sha256(d),'hex')
FROM (SELECT pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/book09.txt') AS d) s
RETURNING book_id;

INSERT INTO book_bytea (book_id, data)
SELECT book_id, pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/book09.txt')
FROM book WHERE file_name = 'test_delete.txt';

INSERT INTO book_lo (book_id, lo_oid)
SELECT book_id, lo_from_bytea(0, pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/book09.txt'))
FROM book WHERE file_name = 'test_delete.txt';

SELECT lo_export(lo_oid, 'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/external/test_delete.txt') AS exported
FROM book_lo WHERE book_id = (SELECT book_id FROM book WHERE file_name = 'test_delete.txt');

INSERT INTO book_file (book_id, rel_path)
SELECT book_id, 'external/test_delete.txt' FROM book WHERE file_name = 'test_delete.txt';

CREATE TABLE delete_probe (
    book_id integer, lo_oid oid, rel_path text, sha256 char(64), size_bytes bigint
);

INSERT INTO delete_probe (book_id, lo_oid, rel_path, sha256, size_bytes)
SELECT b.book_id, l.lo_oid, f.rel_path, b.sha256, b.size_bytes
FROM book b
JOIN book_lo   l USING (book_id)
JOIN book_file f USING (book_id)
WHERE b.file_name = 'test_delete.txt';

SELECT * FROM delete_probe;
SELECT count(*) AS lo_total FROM pg_largeobject_metadata;

DELETE FROM book WHERE file_name = 'test_delete.txt';

SELECT (SELECT count(*) FROM book_bytea WHERE book_id = (SELECT book_id FROM delete_probe)) AS bytea_rows,
       (SELECT count(*) FROM book_lo   WHERE book_id = (SELECT book_id FROM delete_probe)) AS lo_rows,
       (SELECT count(*) FROM book_file WHERE book_id = (SELECT book_id FROM delete_probe)) AS file_rows;

SELECT octet_length(data) AS bytea_size
FROM book_bytea WHERE book_id = (SELECT book_id FROM delete_probe);

SELECT octet_length(lo_get(lo_oid)) AS lo_size,
       (encode(sha256(lo_get(lo_oid)),'hex') = sha256) AS lo_sha_ok
FROM delete_probe;

SELECT octet_length(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path)) AS file_size,
       (encode(sha256(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path)),'hex') = sha256) AS file_sha_ok
FROM delete_probe;

SELECT count(*) AS lo_total FROM pg_largeobject_metadata;

SELECT lo_unlink(lo_oid) AS unlinked FROM delete_probe;

DO $$
BEGIN
    PERFORM lo_get((SELECT lo_oid FROM delete_probe));
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Large Object после lo_unlink: %', SQLERRM;
END $$;