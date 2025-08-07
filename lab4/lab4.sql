--1
SELECT t_ved.ИД, ved.ЧЛВК_ИД
FROM Н_ТИПЫ_ВЕДОМОСТЕЙ t_ved
JOIN Н_ВЕДОМОСТИ ved ON (
	ved.ТВ_ИД=t_ved.ИД
	AND
	ved.ЧЛВК_ИД = 117219
)
WHERE t_ved.НАИМЕНОВАНИЕ = 'Перезачет';


--2
SELECT lud.ОТЧЕСТВО, ved.ЧЛВК_ИД, ses.ИД
FROM Н_СЕССИЯ ses
JOIN Н_ЛЮДИ lud ON (
	lud.ИМЯ < 'Николай'
	AND
	ses.ЧЛВК_ИД = lud.ИД
)
JOIN Н_ВЕДОМОСТИ ved ON (
	ved.ЧЛВК_ИД > 142390
	AND
	ved.ЧЛВК_ИД = lud.ИД
);

--2 оптимизация
SELECT lud.ОТЧЕСТВО, lud.ИД, ses.ИД
FROM Н_СЕССИЯ ses
JOIN Н_ЛЮДИ lud ON (
	lud.ИМЯ < 'Николай'
	AND
	lud.ИД > 142390
	AND
	ses.ЧЛВК_ИД = lud.ИД
);



--ans for task 5
DO $$
DECLARE
	tab_name varchar(255);
	query text;
	res integer;
BEGIN
	WITH max_columns AS (
		SELECT table_name
		FROM information_schema.columns 
		WHERE table_schema='s367327'
		GROUP BY table_name
		ORDER BY COUNT(*) DESC
		LIMIT 1
	)
	SELECT table_name
	INTO STRICT tab_name
	FROM max_columns;
	
	query := 'SELECT COUNT(*) FROM ' || tab_name;
	EXECUTE query INTO res;
	RAISE NOTICE 'Count of strings in table with max column count is %', res;
END
$$;




--Not necessary 
CREATE OR REPLACE PROCEDURE createTableWithFK(
    table_name VARCHAR,
    column_name VARCHAR DEFAULT NULL,
    foreign_key_table_name VARCHAR DEFAULT NULL,
    foreign_key_column_name VARCHAR DEFAULT NULL
) LANGUAGE plpgsql
AS $$
	DECLARE
		query1 text;
		query2 text;
	BEGIN
		query1 := 'CREATE TABLE ' || table_name || '();';
		EXECUTE query1;
		IF column_name IS NOT NULL 
		THEN
			IF foreign_key_table_name IS NOT NULL AND foreign_key_column_name IS NOT NULL THEN
				query2 := 'ALTER TABLE ' || table_name || ' ADD COLUMN ' || column_name || ' INTEGER REFERENCES ' || foreign_key_table_name || '(' || foreign_key_column_name || ');';
			ELSE
				query2 := 'ALTER TABLE ' || table_name || ' ADD COLUMN ' || column_name || ' INTEGER;';
			END IF;
			EXECUTE query2;
		END IF;
	END
$$;








--non optimized
WITH row_num AS (
	SELECT
	row_number() OVER (ORDER BY уч.ГРУППА, чл.ФАМИЛИЯ, дис.НАИМЕНОВАНИЕ) AS num,
	уч.ГРУППА as gr, чл.ФАМИЛИЯ as surname, дис.НАИМЕНОВАНИЕ as dis_name, вед.ОЦЕНКА as mark
	FROM Н_УЧЕНИКИ уч
	JOIN Н_ЛЮДИ чл ON уч.ЧЛВК_ИД = чл.ИД
	JOIN Н_ВЕДОМОСТИ вед ON (вед.ЧЛВК_ИД = чл.ИД AND вед.ОЦЕНКА IN ('1', '2', '3', '4', '5'))
	JOIN Н_СОДЕРЖАНИЯ_ЭЛЕМЕНТОВ_СТРОК сэс ON сэс.ИД=вед.СЭС_ИД
	JOIN Н_ЭЛЕМЕНТЫ_СТРОК эс ON эс.ИД=сэс.ЭСТ_ИД
	JOIN Н_СТРОКИ_ПЛАНОВ спл ON спл.ИД=эс.СПЛ_ИД
	JOIN Н_ДИСЦИПЛИНЫ дис ON дис.ИД=спл.ДИС_ИД
	ORDER BY num
),
 run_sum AS (
	SELECT *, sum(mark::integer) OVER (PARTITION BY gr, surname ORDER BY num) as r_sum
	FROM row_num
	ORDER BY num
),
max_sum AS (
	SELECT DISTINCT 
	gr, surname, MAX(r_sum) OVER (PARTITION BY gr, surname) as sum_mark
	FROM run_sum
	ORDER BY gr, surname
),
lag_group AS (
	SELECT LAG(gr) OVER (ORDER BY gr, surname) as lag_gr, gr, surname, sum_mark
	FROM max_sum
	ORDER BY gr, surname
)


SELECT
gr,
CASE WHEN (gr<>lag_gr) OR (lag_gr IS NULL)
	THEN 'has sum'
	ELSE surname
END AS surname,
CASE WHEN (gr <> lag_gr) OR (lag_gr IS NULL)
	THEN SUM(sum_mark) OVER (PARTITION BY gr)
	ELSE sum_mark
END AS sum_of_marks
FROM lag_group
ORDER BY gr, surname
LIMIT 500;



--optimized

--можно сделать materialized view, но думаю это лишнее, так как представление
--не выглядит очень гибким и полезным для других запросов

-- оптимизация с помощью индексов не доступна, так как студенты не могут создавать
-- свои таблицы, представления и и нидексы в базе ucheb

--cluster вроде тоже в бане
WITH studs_sum_mark AS (
	SELECT 
	LAG(уч.ГРУППА) OVER (ORDER BY уч.ГРУППА, чл.ФАМИЛИЯ) as lag_gr,
	уч.ГРУППА as gr, чл.ФАМИЛИЯ as surname, 
	SUM( вед.ОЦЕНКА::smallint) as sum_mark
	FROM Н_УЧЕНИКИ уч
	JOIN Н_ЛЮДИ чл ON уч.ЧЛВК_ИД = чл.ИД
	JOIN Н_ВЕДОМОСТИ вед ON (вед.ЧЛВК_ИД = чл.ИД AND вед.ОЦЕНКА IN ('1', '2', '3', '4', '5'))
	GROUP BY 2, 3
	ORDER BY 2, 3
)
	
SELECT gr,
CASE WHEN (gr<>lag_gr) OR (lag_gr IS NULL)
	THEN 'has sum'
	ELSE surname
END AS surname,
CASE WHEN (gr <> lag_gr) OR (lag_gr IS NULL)
	THEN SUM(sum_mark) OVER (PARTITION BY gr)
	ELSE sum_mark
END AS sum_of_marks
FROM studs_sum_mark
LIMIT 500;


--создаём табличку полёт где будут отображаться кто сейчас в полёте
--при создании плана смотреть кто есть свободный из сотрудников и выводим
--только тех у кого чётный id

INSERT INTO Employee (surname, name, date_of_birthday, specialization_id)
VALUES
('Каркин', 'Виктор', '2224-01-25', 1), 
('Еремин', 'Дмитрий', '2215-10-12', 2),
('Зорин', 'Артём', '2212-03-16', 2),
('Вилкин', 'Олег', '2210-02-11', 1),
('Лимонов', 'Николай', '2194-11-15', 1);

CREATE TABLE Flight(
id_spaceship INTEGER, 
id_employee INTEGER,
CONSTRAINT spaceship_and_member PRIMARY KEY (id_spaceship, id_employee)
);

CREATE OR REPLACE function getFreeSpacemen()
RETURNS trigger AS $$
DECLARE
    spaceman RECORD;
BEGIN
    FOR spaceman IN
        SELECT id, surname, name
        FROM Employee
        WHERE id NOT IN (
            SELECT id_employee
            FROM Flight
        ) AND id % 2 = 0
    LOOP
        RAISE NOTICE 'Spaceman ID: %, Surname: %, Name: %', spaceman.id, spaceman.surname, spaceman.name;
    END LOOP;
	
	RETURN NULL;
END; 
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER get_free_spacemen
AFTER INSERT ON Plan
FOR EACH ROW
EXECUTE FUNCTION getFreeSpacemen();


INSERT INTO Flight(id_spaceship, id_employee) VALUES 
(1, 2), (1, 1), (1, 8);


INSERT INTO Plan(description, name, agreement_date, realized_by_spaceship_id)
VALUES ('Локация: Солнце. Цель: узнать про жар.', 'Атмосфера Солнца', '2267-04-16', 2);