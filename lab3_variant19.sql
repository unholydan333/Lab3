-- =====================================================================
-- Лабораторная работа №3. Межтабличные связи (PostgreSQL)
-- Вариант 19. Информация обо всех дисциплинах и расписании:
--   1) если дисциплины нет в расписании - пустое поле;
--   2) если в расписании участвует дисциплина, которой нет в БД - пустое поле.
-- Основа: таблицы Disciplines (родительская) и Schedule (зависимая) из lab1.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Проверка ссылочной целостности.
--    Внешний ключ fk_schedule_discipline: Schedule.discipline_id -> Disciplines.discipline_id
--    (проверить можно в ERD For Database; скрин сохранить как
--    «ERD с ссылочной целостностью»)
-- ---------------------------------------------------------------------
SELECT conname, pg_get_constraintdef(oid) AS definition
FROM pg_constraint
WHERE conrelid = 'schedule'::regclass
  AND contype = 'f';


-- ---------------------------------------------------------------------
-- 2. Нарушение ссылочной целостности.
--    При включенном внешнем ключе СУБД не даст добавить «лишние» записи,
--    поэтому сначала удаляем ограничение (после этого на ERD связи нет -
--    сделать скрин «ERD без ссылочной целостности данных»).
-- ---------------------------------------------------------------------
ALTER TABLE Schedule DROP CONSTRAINT fk_schedule_discipline;

-- Добавляем в зависимую таблицу занятия по несуществующим дисциплинам (98 и 99)
INSERT INTO Schedule (group_number, lab_number, discipline_id, day_of_week, lesson_number) VALUES
('ИТ-21', 107, 99, 'Суббота', 1),
('ЭК-21', 108, 98, 'Суббота', 2);

SELECT * FROM Schedule ORDER BY discipline_id;


-- ---------------------------------------------------------------------
-- 3. Левостороннее соединение (скрин «результаты запроса с left join»).
--    Все дисциплины; если дисциплины нет в расписании - поля расписания пустые (NULL).
--    В результате NULL у Английского языка и Философии: их нет в расписании.
-- ---------------------------------------------------------------------
SELECT d.discipline_id, d.name, d.description, d.year_introduced,
       s.group_number, s.lab_number, s.discipline_id AS schedule_discipline_id,
       s.day_of_week, s.lesson_number
FROM Disciplines d
LEFT JOIN Schedule s ON s.discipline_id = d.discipline_id
ORDER BY d.discipline_id, s.group_number, s.lesson_number;


-- ---------------------------------------------------------------------
-- 4. Правостороннее соединение (скрин «результаты запроса с right join»).
--    Все записи расписания; если дисциплины нет в БД - поля дисциплины пустые (NULL).
--    NULL у занятий с discipline_id = 98 и 99 - это нарушение ссылочной целостности.
-- ---------------------------------------------------------------------
SELECT d.discipline_id, d.name, d.description, d.year_introduced,
       s.group_number, s.lab_number, s.discipline_id AS schedule_discipline_id,
       s.day_of_week, s.lesson_number
FROM Disciplines d
RIGHT JOIN Schedule s ON s.discipline_id = d.discipline_id
ORDER BY s.discipline_id, s.group_number, s.lesson_number;


-- ---------------------------------------------------------------------
-- 5. Выявление нарушения ссылочной целостности.
--    Записи расписания, для которых в Disciplines нет родителя.
-- ---------------------------------------------------------------------
SELECT s.*
FROM Disciplines d
RIGHT JOIN Schedule s ON s.discipline_id = d.discipline_id
WHERE d.discipline_id IS NULL;

-- Для сравнения: симметричное (полное) соединение показывает оба случая сразу -
-- и дисциплины без занятий, и занятия без дисциплин.
SELECT d.discipline_id, d.name,
       s.group_number, s.discipline_id AS schedule_discipline_id, s.lesson_number
FROM Disciplines d
FULL JOIN Schedule s ON s.discipline_id = d.discipline_id
ORDER BY d.discipline_id, s.discipline_id;


-- ---------------------------------------------------------------------
-- 6. Восстановление ссылочной целостности:
--    удаляем «висячие» записи и возвращаем внешний ключ.
-- ---------------------------------------------------------------------
DELETE FROM Schedule s
WHERE NOT EXISTS (
    SELECT 1 FROM Disciplines d WHERE d.discipline_id = s.discipline_id
);

ALTER TABLE Schedule
    ADD CONSTRAINT fk_schedule_discipline
    FOREIGN KEY (discipline_id)
    REFERENCES Disciplines(discipline_id)
    ON UPDATE CASCADE
    ON DELETE CASCADE;

-- Проверка: нарушений больше нет (запрос из п. 5 возвращает 0 строк)
SELECT s.*
FROM Disciplines d
RIGHT JOIN Schedule s ON s.discipline_id = d.discipline_id
WHERE d.discipline_id IS NULL;
