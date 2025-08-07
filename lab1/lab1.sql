CREATE TABLE Sample(
id serial PRIMARY KEY,
got_by_spaceship_id integer,
got_by_employee_id integer,
got_by_tool_id smallint,
date_of_getting timestamp,
description text,
weight real);

CREATE TABLE Spaceship(
id serial PRIMARY KEY,
name varchar(255));

CREATE TABLE Employee(
id serial PRIMARY KEY,
surname varchar(100),
name varchar(100),
date_of_birthday date,
specialization_id smallint);

CREATE TABLE Specialization(
id smallserial PRIMARY KEY,
name varchar(255));

CREATE TABLE Structure_of_sample(
sample_id integer,
chemical_element_id smallint,
percent real);

CREATE TABLE Tool(
id smallserial PRIMARY KEY,
name varchar(200),
description text);

CREATE TABLE Chemical_periodic_table(
id smallint,
short_name varchar(6),
full_name varchar(100));

CREATE TABLE Radio_signal(
id serial PRIMARY KEY,
power real,
frequency real,
date_of_signal timestamp,
target_id integer,
spacehip_id integer);

CREATE TABLE Target(
id serial PRIMARY KEY,
name varchar(255));

CREATE TABLE Plan(
id serial PRIMARY KEY,
description text,
name varchar(255),
agreement_date date,
realized_by_spaceship_id integer);



INSERT INTO Spaceship(name)
VALUES ('Леонов'), ('Восток-1'), 
('Red dragon-1'), ('Skywalker-5'), 
('Red dragon-2');

INSERT INTO Specialization(name)
VALUES ('космонавт'), ('начальник корабля'), 
('научный сотрудник'), ('младший научный сотрудник'), 
('старший научный сотрудник');

INSERT INTO Target(name)
VALUES ('странный камень в форме буквы Т'), 
('пещера глубиной не менее 30 метров'), 
('единственный камень на равнине'), 
('светящийся комок'), 
('парящий в облаке пыли камень');

INSERT INTO Chemical_periodic_table(id, short_name, full_name)
VALUES (1, 'H', 'водород'), (2, 'He', 'гелий'), 
(3, 'Li', 'литий'), (4, 'Be', 'бериллий'), 
(5, 'B', 'бор'), (6, 'C', 'углерод'), 
(7, 'N', 'азот'), (8, 'O', 'кислород'), 
(9, 'F', 'фтор'), (10, 'Ne', 'неон'); 

INSERT INTO Plan(description, name, agreement_date, realized_by_spaceship_id)
VALUES ('Локация: Юпитер. Цель: собрать данные об атмосфере.', 'Атмосфера Юпитера', '2241-02-14', 1),
('Локация: Марс. Цель: собрать данные об атмосфере.', 'Атмосфера Марса', '2246-01-23', 4),
('Марс будет наш!', 'Колонизация Марса', '2022-11-05', 4),
('Юпитер будет наш!', 'Колонизация Юпитера', '2023-01-10', 3),
('Сатурн будет наш!', 'Колонизация Сатурна', '2023-02-24', 1);

INSERT INTO Tool(name, description)
VALUES ('бур-68', 'Большой титановый бур со сверлом диаметром 68 мм.'), 
('Лазерный спектрометр-2', 'Компактный спектрометр, получающий данные путём просвета материала лазером.'), 
('Копалка-24', 'Автоматическая установка, копающая на полметра в минуту под себя.');

INSERT INTO Employee(surname, name, date_of_birthday, specialization_id)
VALUES ('Коровин', 'Виктор', '2214-05-25', 1), 
('Хромов', 'Анатолий', '2205-09-13', 1),
('Климов', 'Сергей', '2220-07-12', 1),
('Самойлов', 'Олег', '2212-03-22', 4),
('Запасов', 'Андрей', '2193-10-11', 3);

INSERT INTO Radio_signal(power, frequency, date_of_signal, target_id, spacehip_id)
VALUES (12.4500, 363.4612, '2241-03-02 14:02:24', 1, 1),
(12.5300, 324.4224, '2241-03-02 14:02:28', 1, 1),
(14.5600, 430.1455, '2241-03-02 14:02:30', 1, 1),
(345.4300, 858.2354, '2246-02-15 03:43:07', 3, 4),
(380.1400, 892.1547, '2246-02-15 03:43:12', 3, 4),
(363.7600, 900.3456, '2246-02-15 03:43:21', 3, 4),
(16.9600, 546.2696, '2241-03-02 14:05:22', 1, 1);

INSERT INTO Sample(got_by_spaceship_id, got_by_employee_id, got_by_tool_id, date_of_getting, description, weight)
VALUES (1, 2, 1, '2241-03-01', 'Хрупкий синий кристалл, переливающийся на свету', 153.3567),
(1, 2, 3, '2241-03-03', 'Комок жёлтой слизи.', 2453.6467),
(4, 1, 1, '2246-02-17', 'Светящийся ярким беллым светом камень, обладающий огромной прочностью.', 6738.7532),
(2, 4, 1, '2243-05-30', 'маленький зелёный камень', 122.5364),
(3, 5, 2, '2244-08-12', 'сгусток жёлтой слизи', 325.4364);

INSERT INTO Structure_of_sample(sample_id, chemical_element_id, percent)
VALUES (1, 3, 45.0000),  (1, 5, 31.5000),
(1, 8, 23.5000), (2, 5, 78.8200),
(2, 2, 21.1800), (3, 8, 63.3647),
(3, 5, 25.7545), (3, 6, 10.8808);



/*Вывести имя корабля, фамилию и имя человека и то, что он добыл*/
SELECT sp.name, emp.surname, emp.name, sam.description
FROM sample sam
JOIN spaceship sp ON sam.got_by_spaceship_id=sp.id
JOIN employee emp ON sam.got_by_employee_id=emp.id;

/*Вывести фамилию человека, и сколько образцов он добыл*/
SELECT emp.surname, count(*)
FROM sample sam 
JOIN employee emp ON sam.got_by_employee_id=emp.id
GROUP BY emp.surname;

/*Вывести имя корабля, и сколько радиосигналов он отправил*/
SELECT sp.name, count(rs.id)
FROM spaceship sp
LEFT OUTER JOIN radio_signal rs ON sp.id=rs.spacehip_id
GROUP BY sp.name;

/*Вывести имена кораблей, отправивших более 3 радиосигналов, и сколько сигналов они отправили*/
SELECT sp.name, count(rs.id) 
FROM spaceship sp 
LEFT OUTER JOIN radio_signal rs ON sp.id=rs.spacehip_id 
group by sp.name
HAVING count(rs.id)>3;

/*Вывести все образцы, если они добыты (старшим/младшим) научным сотрудником,
 то написать рядом "добыт для науки", иначе написать "добыт ради денег"*/
SELECT s.description, e.surname, sp.name, 
CASE WHEN sp.name LIKE '%научный%' THEN 'добыт для науки' ELSE 'добыт для денег' END AS Goal
FROM sample s
JOIN employee e ON s.got_by_employee_id=e.id
jOIN specialization sp ON e.specialization_id = sp.id;

/*Для планов, дата согласования которых больше двух месяцев,
 вывести имя корабля, реализующего этот план, имя плана, 
 его описание и дату согласования*/
SELECT sp.name, p.name, p.description, p.agreement_date
FROM plan p 
JOIN spaceship sp ON p.realized_by_spaceship_id=sp.id
WHERE p.agreement_date < 'now'::date - '2 MONTHS'::interval;

/*Для планов, дата согласования которых больше двух месяцев,
 вывести имя корабля, реализующего этот план, имя плана, 
 его описание и дату согласования. JOIN - НЕ использовать.*/
SELECT name
FROM spaceship
WHERE id IN (
SELECT realized_by_spaceship_id
FROM plan
WHERE agreement_date < 'now'::date - '2 MONTHS'::interval);

/*Для планов, дата согласования которых больше двух месяцев,
 вывести имя корабля, реализующего этот план, имя плана, 
 его описание и дату согласования. JOIN и IN - НЕ использовать.*/
SELECT sp.name
FROM spaceship sp
WHERE (SELECT true
FROM plan p
WHERE (agreement_date < 'now'::date - '2 MONTHS'::interval) AND sp.id=p.realized_by_spaceship_id);

/*Для планов, дата согласования которых больше двух месяцев,
 вывести имя корабля, реализующего этот план, имя плана, 
 его описание и дату согласования. JOIN и IN - НЕ использовать.
 Использовать EXISTS.*/
SELECT sp.name
FROM spaceship sp
WHERE EXISTS (
SELECT true
FROM plan p
WHERE p.realized_by_spaceship_id=sp.id AND agreement_date < 'now'::date - '2 MONTHS'::interval);