-- ============================================================
-- defense.sql — шпаргалка для защиты ЛР 6
-- База: books_lab. Выполнять в pgAdmin по блокам.
-- Книга по умолчанию: 9 («Алые паруса»). Если назвали другую —
-- замените 9 на её book_id во всех запросах ниже.
-- ============================================================

-- 0. Список книг, чтобы найти идентификатор названной книги
SELECT book_id, left(title, 30) AS title, author, size_bytes
FROM book ORDER BY book_id;

-- 1. Карточка книги из каталога: источник, размер, эталонный SHA-256
SELECT book_id, title, author, source_url, file_name, size_bytes, sha256
FROM book WHERE book_id = 9;

-- Запись байтов в файл (через временный Large Object — единственный способ в чистом SQL)
CREATE OR REPLACE FUNCTION save_bytea(p_data bytea, p_path text) RETURNS integer AS $$
DECLARE tmp oid; ok integer;
BEGIN
    tmp := lo_from_bytea(0, p_data);
    ok  := lo_export(tmp, p_path);
    PERFORM lo_unlink(tmp);
    RETURN ok;
END $$ LANGUAGE plpgsql;

-- 2.1. Извлечение из bytea
SELECT save_bytea(data,
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/defense_from_bytea.txt') AS ok
FROM book_bytea WHERE book_id = 9;

-- 2.2. Извлечение из Large Object
SELECT lo_export(lo_oid,
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/defense_from_lo.txt') AS ok
FROM book_lo WHERE book_id = 9;

-- 2.3. Извлечение из внешнего хранилища по пути из каталога
SELECT save_bytea(pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/' || rel_path),
       'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/defense_from_file.txt') AS ok
FROM book_file WHERE book_id = 9;

-- 3. Подтверждение: файлы читаются с диска, каждый байт сверяется с эталонным хешем
SELECT v.name AS file,
       octet_length(x.d) AS size_bytes,
       (encode(sha256(x.d),'hex') = b.sha256) AS sha256_ok
FROM book b
CROSS JOIN (VALUES ('defense_from_bytea.txt'), ('defense_from_lo.txt'), ('defense_from_file.txt')) AS v(name)
CROSS JOIN LATERAL (
    SELECT pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/restored/' || v.name) AS d
) x
WHERE b.book_id = 9;