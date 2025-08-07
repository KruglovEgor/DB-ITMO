CREATE TABLE Strings(
string varchar(255) UNIQUE
);

CREATE TABLE Sorted_strings(
sorted_str varchar(255)
);


CREATE OR REPLACE function checkDuplicate()
RETURNS trigger AS $$
DECLARE
	new_sorted_str varchar(255);
BEGIN
	SELECT string_agg(ch, '' ORDER BY ch)
	INTO new_sorted_str
	FROM unnest(string_to_array(NEW."string", null)) ch;
	
	IF EXISTS (
		SELECT 1
		FROM Sorted_strings
		WHERE sorted_str = new_sorted_str
	)
	THEN RAISE EXCEPTION 'A string with the same pack of letters already exists';
	ELSE
		INSERT INTO Sorted_strings(sorted_str) VALUES (new_sorted_str);
	END IF;
	RETURN NEW;
END; 
$$ LANGUAGE plpgsql;

CREATE OR REPLACE TRIGGER check_duplicate_structure_trigger
BEFORE INSERT ON Strings
FOR EACH ROW
EXECUTE FUNCTION checkDuplicate();



INSERT INTO Strings(string) VALUES 
('abc'), ('fdf'), ('five');

INSERT INTO Strings(string) VALUES 
('acb'), ('ffd'), ('ffive');

INSERT INTO Strings(string) VALUES
('ffive');


--вывести группа, фамилия, дисцилина, оценка

SELECT уч.ГРУППА, чл.ФАМИЛИЯ, дис.НАИМЕНОВАНИЕ, вед.ОЦЕНКА
FROM Н_УЧЕНИКИ уч
JOIN Н_ЛЮДИ чл ON уч.ЧЛВК_ИД = чл.ИД
JOIN Н_ВЕДОМОСТИ вед ON (вед.ЧЛВК_ИД = чл.ИД AND вед.ОЦЕНКА IN ('1', '2', '3', '4', '5'))
JOIN Н_СОДЕРЖАНИЯ_ЭЛЕМЕНТОВ_СТРОК сэс ON сэс.ИД=вед.СЭС_ИД
JOIN Н_ЭЛЕМЕНТЫ_СТРОК эс ON эс.ИД=сэс.ЭСТ_ИД
JOIN Н_СТРОКИ_ПЛАНОВ спл ON спл.ИД=эс.СПЛ_ИД
JOIN Н_ДИСЦИПЛИНЫ дис ON дис.ИД=спл.ДИС_ИД
ORDER BY уч.ГРУППА, чл.ФАМИЛИЯ, дис.НАИМЕНОВАНИЕ
LIMIT 100;

--добавить столбец где будет сумма всех предыдущих оценок + эта

WITH help AS (
SELECT 
row_number() OVER (ORDER BY уч.ГРУППА, чл.ФАМИЛИЯ, дис.НАИМЕНОВАНИЕ) AS num,
уч.ГРУППА, чл.ФАМИЛИЯ, дис.НАИМЕНОВАНИЕ, вед.ОЦЕНКА
FROM Н_УЧЕНИКИ уч
JOIN Н_ЛЮДИ чл ON уч.ЧЛВК_ИД = чл.ИД
JOIN Н_ВЕДОМОСТИ вед ON (вед.ЧЛВК_ИД = чл.ИД AND вед.ОЦЕНКА IN ('1', '2', '3', '4', '5'))
JOIN Н_СОДЕРЖАНИЯ_ЭЛЕМЕНТОВ_СТРОК сэс ON сэс.ИД=вед.СЭС_ИД
JOIN Н_ЭЛЕМЕНТЫ_СТРОК эс ON эс.ИД=сэс.ЭСТ_ИД
JOIN Н_СТРОКИ_ПЛАНОВ спл ON спл.ИД=эс.СПЛ_ИД
JOIN Н_ДИСЦИПЛИНЫ дис ON дис.ИД=спл.ДИС_ИД
ORDER BY num
)


SELECT *, sum(ОЦЕНКА::integer) OVER (PARTITION BY ГРУППА, ФАМИЛИЯ ORDER BY num)
FROM help
ORDER BY num
LIMIT 100;


--когда закончатся представители данной группы добавить строчку 
--с суммой оценок по всей группе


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



--тест
-- 1100 113734   
-- 1101 29753
SELECT gr, SUM(sum_mark)
FROM max_sum
GROUP BY gr
ORDER BY gr
LIMIT 10;



--лежало в файле с лр2, поэтому в конце добавляю

--CREATE VIEW 
CREATE VIEW Sample_gotten_by AS (
SELECT Sample.id, 
Sample.got_by_spaceship_id AS spaceship_id,
Sample.got_by_employee_id AS employee_id,
Sample.got_by_tool_id AS tool_id
FROM Sample
LEFT JOIN Spaceship on Spaceship.id=Sample.got_by_spaceship_id
LEFT JOIN Employee on Employee.id=Sample.got_by_employee_id
LEFT JOIN Tool on Tool.id=Sample.got_by_tool_id);


--CREATE MATERIALIZED VIEW
CREATE MATERIALIZED VIEW Sample_gotten_by AS (
SELECT Sample.id, 
Sample.got_by_spaceship_id AS spaceship_id,
Sample.got_by_employee_id AS employee_id,
Sample.got_by_tool_id AS tool_id
FROM Sample
LEFT JOIN Spaceship on Spaceship.id=Sample.got_by_spaceship_id
LEFT JOIN Employee on Employee.id=Sample.got_by_employee_id
LEFT JOIN Tool on Tool.id=Sample.got_by_tool_id);




--CREATE FUNCTION 
CREATE OR REPLACE FUNCTION saveLogs()
RETURNS trigger AS $$
	DECLARE
	type_name varchar(40);
	
	BEGIN 
	IF TG_OP = 'INSERT' THEN
		type_name := 'Added';
		INSERT INTO Logs_of_Sample(type,
		id_of_sample, got_by_spaceship_id,
		got_by_employee_id,
		got_by_tool_id, date_of_getting,
		description, weight) VALUES 
		(type_name, NEW."id", NEW."got_by_spaceship_id",
		NEW."got_by_employee_id", NEW."got_by_tool_id",
		NEW."date_of_getting", NEW."description", NEW."weight");
		RETURN NEW;
	ELSIF TG_OP = 'UPDATE' THEN
		type_name := 'Updated';
		INSERT INTO Logs_of_Sample(type,
		id_of_sample, got_by_spaceship_id,
		got_by_employee_id,
		got_by_tool_id, date_of_getting,
		description, weight) VALUES 
		(type_name, NEW."id", NEW."got_by_spaceship_id",
		NEW."got_by_employee_id", NEW."got_by_tool_id",
		NEW."date_of_getting", NEW."description", NEW."weight");
		RETURN NEW;
	ELSE
		type_name := 'Deleted';
		INSERT INTO Logs_of_Sample(type,
		id_of_sample, got_by_spaceship_id,
		got_by_employee_id,
		got_by_tool_id, date_of_getting,
		description, weight) VALUES 
		(type_name, OLD."id", OLD."got_by_spaceship_id",
		OLD."got_by_employee_id", OLD."got_by_tool_id",
		OLD."date_of_getting", OLD."description", OLD."weight");
		RETURN OLD;
	END IF;
	END;
	$$ LANGUAGE plpgsql;


--CREATE table with logs
CREATE TABLE Logs_of_Sample(
	type varchar(40),
	id_of_sample integer,
	got_by_spaceship_id integer,
	got_by_employee_id integer,
	got_by_tool_id smallint,
	date_of_getting timestamp,
	description text,
	weight real
);

--CREATE TRIGGER
CREATE OR REPLACE TRIGGER Make_logs_of_Sample 
AFTER INSERT OR UPDATE OR DELETE
ON Sample
FOR EACH ROW EXECUTE PROCEDURE saveLogs();



--задание для 4й лабораторной
/*
найти таблицу с максимальным числом колонок и вывести количество записей в ней
с помощью системных представлений постгреса

сделать analyze запроса со множеством with

рассказать про bitmap, b-tree, hash и мб другие 
https://habr.com/ru/companies/otus/articles/433090/
*/

