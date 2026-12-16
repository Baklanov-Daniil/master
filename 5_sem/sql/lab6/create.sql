\set ON_ERROR_STOP on
\encoding UTF8

DROP VIEW IF EXISTS v_integrity, v_book_storage CASCADE;
DROP TABLE IF EXISTS book CASCADE;
DROP TABLE IF EXISTS delete_probe;
DROP FUNCTION IF EXISTS save_bytea(bytea, text);

CREATE TABLE book (
    book_id    integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    title      text    NOT NULL,
    author     text    NOT NULL,
    source_url text    NOT NULL,
    file_name  text    NOT NULL,
    size_bytes bigint  NOT NULL,
    sha256     char(64) NOT NULL
);

CREATE TABLE book_bytea (
    book_id integer PRIMARY KEY REFERENCES book(book_id) ON DELETE CASCADE,
    data    bytea NOT NULL
);
ALTER TABLE book_bytea ALTER COLUMN data SET STORAGE EXTERNAL;

CREATE TABLE book_lo (
    book_id integer PRIMARY KEY REFERENCES book(book_id) ON DELETE CASCADE,
    lo_oid  oid NOT NULL UNIQUE
);

CREATE TABLE book_file (
    book_id  integer PRIMARY KEY REFERENCES book(book_id) ON DELETE CASCADE,
    rel_path text NOT NULL UNIQUE
);

WITH src (title, author, source_url, file_name) AS (
    VALUES
    ('Шутка мецената','Аверченко Аркадий','http://lib.ru/RUSSLIT/AWERCHENKO/shutka.txt','book01.txt'),
    ('Рассказы','Аверченко Аркадий','http://lib.ru/RUSSLIT/AWERCHENKO/rasskazy.txt','book02.txt'),
    ('Пародии. Эпиграммы','Архангельский Александр','http://lib.ru/RUSSLIT/ARHANGELSKY/epigrammy.txt','book03.txt'),
    ('Детство темы','Гарин-Михайловский Николай','http://lib.ru/RUSSLIT/GARIN/detstvo.txt','book04.txt'),
    ('Гимназисты','Гарин-Михайловский Николай','http://lib.ru/RUSSLIT/GARIN/gimnaz.txt','book05.txt'),
    ('Москва и москвичи','Гиляровский Владимир','http://lib.ru/RUSSLIT/GILQROWSKIJ/gilqrowskij.txt','book06.txt'),
    ('Мои скитания','Гиляровский Владимир','http://lib.ru/RUSSLIT/GILQROWSKIJ/skitania.txt','book07.txt'),
    ('Трущебные люди','Гиляровский Владимир','http://lib.ru/RUSSLIT/GILQROWSKIJ/rasskazy.txt','book08.txt'),
    ('Алые паруса','Грин Александр','http://lib.ru/RUSSLIT/GRIN/parusa.txt','book09.txt'),
    ('Crimson sails','Грин Александр','http://lib.ru/RUSSLIT/GRIN/parusa_engl.txt','book10.txt'),
    ('Бегущая по волнам','Грин Александр','http://lib.ru/RUSSLIT/GRIN/begush.txt','book11.txt'),
    ('Азеф','Гуль Роман','http://lib.ru/RUSSLIT/GUL/azef.txt','book12.txt'),
    ('Конь рыжий','Гуль Роман','http://lib.ru/RUSSLIT/GUL/horse.txt','book13.txt'),
    ('Дзержинский (Начало террора)','Гуль Роман','http://lib.ru/RUSSLIT/GUL/dzerzhinsky.txt','book14.txt'),
    ('Сказки и легенды','Дорошевич Влас','http://lib.ru/RUSSLIT/DOROSHEWICH/skazki.txt','book15.txt')
)
INSERT INTO book (title, author, source_url, file_name, size_bytes, sha256)
SELECT s.title, s.author, s.source_url, s.file_name,
       octet_length(f.data), encode(sha256(f.data),'hex')
FROM src s
CROSS JOIN LATERAL (
    SELECT pg_read_binary_file('C:\Users\sosat_polezno\Desktop\git\master\5_sem\sql\lab6\text\' || s.file_name) AS data
) f
ORDER BY s.file_name;

SELECT count(*) AS books,
       count(DISTINCT sha256) AS uniq_sha,
       count(DISTINCT file_name) AS uniq_files,
       sum(size_bytes) AS total_bytes,
       min(book_id) AS min_id, max(book_id) AS max_id
FROM book;

INSERT INTO book_bytea (book_id, data)
SELECT book_id,
       pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/' || file_name)
FROM book
ORDER BY book_id;

INSERT INTO book_lo (book_id, lo_oid)
SELECT book_id,
       lo_from_bytea(0, pg_read_binary_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/text/' || file_name))
FROM book
ORDER BY book_id;

SELECT b.book_id,
       lo_export(l.lo_oid,
                 'C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/external/' || b.file_name) AS exported
FROM book_lo l JOIN book b USING (book_id)
ORDER BY b.book_id;

INSERT INTO book_file (book_id, rel_path)
SELECT book_id, 'external/' || file_name
FROM book
ORDER BY book_id;

SELECT (SELECT count(*) FROM book)                    AS books,
       (SELECT count(*) FROM book_bytea)              AS bytea_copies,
       (SELECT count(*) FROM book_lo)                 AS lo_copies,
       (SELECT count(*) FROM book_file)               AS file_copies,
       (SELECT count(*) FROM pg_largeobject_metadata) AS lo_objects,
       (SELECT sum(size_bytes) FROM book)             AS total_bytes;

SELECT count(*) AS external_files
FROM pg_ls_dir('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/external') AS f
WHERE f LIKE '%.txt';

Remove-Item "C:\Users\sosat_polezno\Desktop\git\master\5_sem\sql\lab6\external\test_delete.txt"

SELECT * FROM pg_ls_dir('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/external') AS f ORDER BY 1;

DO $$
BEGIN
    PERFORM pg_stat_file('C:/Users/sosat_polezno/Desktop/git/master/5_sem/sql/lab6/external/test_delete.txt');
EXCEPTION WHEN OTHERS THEN
    RAISE NOTICE 'Внешний файл после удаления: %', SQLERRM;
END $$;

SELECT (SELECT count(*) FROM book)                 AS books,
       (SELECT count(*) FROM book_bytea)           AS bytea_copies,
       (SELECT count(*) FROM book_lo)              AS lo_copies,
       (SELECT count(*) FROM book_file)            AS file_copies,
       (SELECT count(*) FROM pg_largeobject_metadata) AS lo_objects;