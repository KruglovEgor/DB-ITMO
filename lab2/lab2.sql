/*1
Сделать запрос для получения атрибутов из указанных таблиц, 
применив фильтры по указанным условиям:
Н_ТИПЫ_ВЕДОМОСТЕЙ, Н_ВЕДОМОСТИ.
Вывести атрибуты: Н_ТИПЫ_ВЕДОМОСТЕЙ.ИД, Н_ВЕДОМОСТИ.ЧЛВК_ИД.
Фильтры (AND):
a) Н_ТИПЫ_ВЕДОМОСТЕЙ.НАИМЕНОВАНИЕ = Перезачет.
b) Н_ВЕДОМОСТИ.ЧЛВК_ИД = 117219.
c) Н_ВЕДОМОСТИ.ЧЛВК_ИД = 117219.
Вид соединения: INNER JOIN.*/
SELECT DISTINCT t_ved.ИД, ved.ЧЛВК_ИД
FROM Н_ВЕДОМОСТИ ved
INNER JOIN Н_ТИПЫ_ВЕДОМОСТЕЙ t_ved ON (
	t_ved.НАИМЕНОВАНИЕ = 'Перезачет'
	AND
	ved.ТВ_ИД=t_ved.ИД
)
WHERE ved.ЧЛВК_ИД=145789;

--fixed, there were no problems (really). Also added DISTINCT for t_ved.ИД


/*2
Сделать запрос для получения атрибутов из указанных таблиц,
применив фильтры по указанным условиям:
Таблицы: Н_ЛЮДИ, Н_ВЕДОМОСТИ, Н_СЕССИЯ.
Вывести атрибуты: Н_ЛЮДИ.ОТЧЕСТВО, Н_ВЕДОМОСТИ.ЧЛВК_ИД, Н_СЕССИЯ.ИД.
Фильтры (AND):
a) Н_ЛЮДИ.ИМЯ < Николай.
b) Н_ВЕДОМОСТИ.ЧЛВК_ИД > 142390.
Вид соединения: INNER JOIN.*/
SELECT lud.ОТЧЕСТВО, ved.ЧЛВК_ИД, ses.ИД
FROM Н_ВЕДОМОСТИ ved
INNER JOIN Н_ЛЮДИ lud ON (
	lud.ИМЯ < 'Николай'
	AND
	lud.ИД=ved.ЧЛВК_ИД
)
INNER JOIN Н_СЕССИЯ ses ON ses.СЭС_ИД=ved.СЭС_ИД
WHERE ved.ЧЛВК_ИД > 142390
LIMIT 50;




/*3
Вывести число студентов вечерней формы обучения, которые без ИНН.
Ответ должен содержать только одно число.*/
SELECT COUNT(*)
FROM Н_ПЛАНЫ pl
JOIN Н_ФОРМЫ_ОБУЧЕНИЯ f_ob ON f_ob.ИД=pl.ФО_ИД
JOIN Н_УЧЕНИКИ uch ON pl.ИД=uch.ПЛАН_ИД
JOIN Н_ЛЮДИ lud ON (
	lud.ИНН IS NULL
	AND
	lud.ИД=uch.ЧЛВК_ИД
);





/*4
Найти группы, в которых в 2011 году было ровно 
10 обучающихся студентов на ФКТИУ.
Для реализации использовать соединение таблиц.*/

SELECT uch.ГРУППА, COUNT(DISTINCT uch.ЧЛВК_ИД)
FROM Н_УЧЕНИКИ uch
JOIN Н_ПЛАНЫ pl ON uch.ПЛАН_ИД=pl.ИД
JOIN Н_ОТДЕЛЫ otd ON (
	otd.КОРОТКОЕ_ИМЯ = 'КТиУ'
	AND
	pl.ОТД_ИД = otd.ИД
)
WHERE (
	uch.ПРИЗНАК='обучен'
	AND
	DATE_PART('year', uch.НАЧАЛО) <= '2011'
	AND
	DATE_PART('year', uch.КОНЕЦ) >= '2011'
)
GROUP BY uch.ГРУППА
HAVING COUNT(DISTINCT uch.ИД) = 10;


/*5
Выведите таблицу со средним возрастом студентов
 во всех группах (Группа, Средний возраст), 
 где средний возраст больше максимального возраста
 в группе 1100.*/
WITH task5 AS (
SELECT uch.ГРУППА, AVG(AGE(lud.ДАТА_РОЖДЕНИЯ)) AS AVG_AGE, 
MAX(AGE(lud.ДАТА_РОЖДЕНИЯ)) AS MAX_AGE
FROM Н_УЧЕНИКИ uch
JOIN Н_ЛЮДИ lud ON lud.ИД = uch.ЧЛВК_ИД
GROUP BY uch.ГРУППА
)

SELECT ГРУППА, AVG_AGE, MAX_AGE
FROM task5
WHERE AVG_AGE > (SELECT MAX_AGE FROM task5 WHERE ГРУППА='1100');


/*6
Получить список студентов, отчисленных после первого 
сентября 2012 года с очной формы обучения 
(специальность: Программная инженерия). В результат включить:
номер группы;
номер, фамилию, имя и отчество студента;
номер пункта приказа;
Для реализации использовать соединение таблиц.
*/
SELECT uch.ГРУППА, 
lud.ИД, lud.ФАМИЛИЯ || ' ' || lud.ИМЯ || ' ' || lud.ОТЧЕСТВО AS ФИО,
uch.ПЛАН_ИД
FROM Н_УЧЕНИКИ uch
JOIN Н_ЛЮДИ lud ON uch.ЧЛВК_ИД=lud.ИД
JOIN Н_ПЛАНЫ pl ON pl.ИД=uch.ПЛАН_ИД
JOIN Н_ФОРМЫ_ОБУЧЕНИЯ form ON (
	form.НАИМЕНОВАНИЕ='Очная' 
	AND 
	form.ИД=pl.ФО_ИД
)
JOIN Н_НАПРАВЛЕНИЯ_СПЕЦИАЛ nap_code ON nap_code.ИД = pl.НАПС_ИД
JOIN Н_НАПР_СПЕЦ nap_name ON (
	nap_name.НАИМЕНОВАНИЕ = 'Программная инженерия'
	AND 
	nap_name.ИД = nap_code.НС_ИД 
)
WHERE (
	uch.ПРИЗНАК = 'отчисл' 
	AND 
	uch.СОСТОЯНИЕ = 'утвержден'
	AND
	DATE(uch.КОНЕЦ) > '2012-09-01'
);




/*7
Вывести список студентов, имеющих одинаковые фамилии,
но не совпадающие даты рождения.*/

WITH help AS (
SELECT DISTINCT uch.ЧЛВК_ИД, lud1.ФАМИЛИЯ, lud1.ИМЯ, lud1.ДАТА_РОЖДЕНИЯ
FROM Н_УЧЕНИКИ uch
JOIN Н_ЛЮДИ lud1 ON lud1.ИД=uch.ЧЛВК_ИД)


SELECT h1.ЧЛВК_ИД, h1.ФАМИЛИЯ, h1.ИМЯ, h1.ДАТА_РОЖДЕНИЯ
FROM help h1
WHERE (EXISTS (
	SELECT h2.ЧЛВК_ИД
	FROM help h2
	WHERE h1.ФАМИЛИЯ=h2.ФАМИЛИЯ AND h1.ЧЛВК_ИД <> h2.ЧЛВК_ИД
	) 
AND NOT EXISTS (
	SELECT h3.ЧЛВК_ИД
	FROM help h3
	WHERE (h1.ФАМИЛИЯ=h3.ФАМИЛИЯ 
			AND 
			h1.ЧЛВК_ИД <> h3.ЧЛВК_ИД 
			AND 
			h1.ДАТА_РОЖДЕНИЯ = h3.ДАТА_РОЖДЕНИЯ)
	)
)
LIMIT 50;






ALTER TABLE Employee ADD COLUMN sex CHAR(1),
CONSTRAINT M_or_W
	CHECK (sex in ('M', 'W'));

-- ALTER TABLE Employee ADD COLUMN sex CHAR(1)
-- ALTER TABLE Employee ADD CONSTRAINT M_or_W CHECK (sex in ('M', 'W'));
	
INSERT INTO Employee(surname, name, date_of_birthday, specialization_id, sex)
VALUES
('Буткин', 'Михаил', '2224-04-13', 2, 'M'),
('Абрамов', 'Михаил', '2232-05-25', 4, 'R'),
('Иванова', 'Софья', '2261-02-22', 3, 'W'),
('Коралова', 'Ольга', '2213-10-04', 1, 'T');



INSERT INTO Employee(surname, name, date_of_birthday, specialization_id, sex)
VALUES
('Буткин', 'Михаил', '2224-04-13', 2, 'M'),
('Иванова', 'Софья', '2261-02-22', 3, 'W');

INSERT INTO Employee(surname, name, date_of_birthday, specialization_id, sex)
VALUES
('Абрамов', 'Михаил', '2232-05-25', 4, 'R');