CREATE DATABASE gym_db;
USE gym_db;
SELECT DATABASE();
SHOW TABLES;
CREATE TABLE instructors (
    id INT PRIMARY KEY,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    engagement VARCHAR(50),
    qualified_on DATE
);
select * from instructors;
DESCRIBE instructors;

ALTER TABLE instructors
CHANGE COLUMN `ï»¿id` id INT NOT NULL;

ALTER TABLE instructors
ADD PRIMARY KEY (id);

DESCRIBE instructors;

SELECT * FROM instructors;
ALTER TABLE instructors
ADD COLUMN qualified_date DATE;

UPDATE instructors
SET qualified_date = STR_TO_DATE(qualified_on, '%d-%m-%Y');

set sql_safe_updates=0;
SELECT id, first_name, qualified_on, qualified_date
FROM instructors;
ALTER TABLE instructors
DROP COLUMN qualified_on;

ALTER TABLE instructors
RENAME COLUMN qualified_date TO qualified_on;
DESCRIBE instructors;
select * from instructors;
SELECT *
FROM instructors
WHERE id IS NULL
   OR first_name IS NULL
   OR last_name IS NULL
   OR engagement IS NULL
   OR qualified_on IS NULL;
   
   SELECT id, COUNT(*) AS duplicate_count
FROM instructors
GROUP BY id
HAVING COUNT(*) > 1;
SELECT first_name, last_name, COUNT(*) AS count
FROM instructors
GROUP BY first_name, last_name
HAVING COUNT(*) > 1;
SELECT DISTINCT engagement
FROM instructors;
SELECT *FROM instructors WHERE qualified_on > CURDATE();
SHOW TABLES;
SELECT * FROM plans;
DESCRIBE `members plans`;
SELECT * FROM `members plans`;
DROP TABLE plans;
RENAME TABLE `members plans` TO plans;
SHOW TABLES;
SELECT * FROM plans;

CREATE TABLE members (
    id INT NOT NULL,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(150),
    birth_date DATE,
    joined_on DATE,
    plan_id INT,
    PRIMARY KEY (id)
);
select * from members;
describe members;
show tables;
RENAME TABLE
`gym-memberships-and-class-bookings-dataset-v1-csv-members`
TO members;
SELECT COUNT(*) AS total_members FROM members;
SELECT * FROM members LIMIT 5;
SELECT *
FROM members
WHERE id IS NULL
   OR first_name IS NULL
   OR last_name IS NULL
   OR email IS NULL
   OR birth_date IS NULL
   OR joined_on IS NULL
   OR plan_id IS NULL;
   select * from members;
   SELECT id, COUNT(*) AS duplicate_count
FROM members
GROUP BY id
HAVING COUNT(*) > 1;
SELECT email, COUNT(*) AS duplicate_count
FROM members
GROUP BY email
HAVING COUNT(*) > 1;
SELECT *
FROM members
WHERE birth_date > CURDATE()
   OR joined_on > CURDATE();
   SELECT m.id, m.first_name, m.plan_id
FROM members m
LEFT JOIN plans p
ON m.plan_id = p.id
WHERE p.id IS NULL;
SELECT first_name, last_name, COUNT(*) AS name_count
FROM members
GROUP BY first_name, last_name
HAVING COUNT(*) > 1;
ALTER TABLE members
MODIFY id INT NOT NULL;
ALTER TABLE members
ADD PRIMARY KEY (id);
DESCRIBE members;

USE gym_db;

CREATE TABLE check_ins (
    id INT NOT NULL,
    member_id INT,
    checked_in_at DATETIME,
    method VARCHAR(50),
    minutes_inside INT,
    PRIMARY KEY (id)
);
show  tables;
select * from check_ins;
SELECT COUNT(*) AS total_checkins
FROM check_ins;
SELECT * FROM check_ins LIMIT 5;
ALTER TABLE check_ins
MODIFY checked_in_at VARCHAR(30);
SELECT *
FROM check_ins
WHERE id IS NULL
   OR member_id IS NULL
   OR checked_in_at IS NULL
   OR method IS NULL
   OR minutes_inside IS NULL;
SELECT id, COUNT(*) AS duplicate_count
FROM check_ins
GROUP BY id
HAVING COUNT(*) > 1;
SELECT c.id, c.member_id
FROM check_ins c
LEFT JOIN members m
ON c.member_id = m.id
WHERE m.id IS NULL;
SELECT *
FROM check_ins
WHERE minutes_inside < 0;
SELECT DISTINCT method
FROM check_ins;

CREATE TABLE classes (
    id INT NOT NULL,
    title VARCHAR(100),
    instructor_id INT,
    capacity INT,
    duration_minutes INT,
    first_session_at DATETIME,
    PRIMARY KEY (id)
);
select * from classes;
show tables;
SELECT COUNT(*) AS total_classes
FROM classes;
DESCRIBE classes;
CREATE TABLE class_sessions (
    id INT NOT NULL,
    class_id INT,
    week_no INT,
    starts_at DATETIME,
    PRIMARY KEY (id)
);
select * from class_sessions;
describe class_sessions;

CREATE TABLE bookings (
    id INT NOT NULL,
    session_id INT,
    member_id INT,
    hours_ahead INT,
    status VARCHAR(50),
    PRIMARY KEY (id)
);
select * from bookings;
describe bookings;
SELECT *
FROM bookings
WHERE id IS NULL
   OR session_id IS NULL
   OR member_id IS NULL
   OR hours_ahead IS NULL
   OR status IS NULL;
   SELECT id, COUNT(*) AS duplicate_count
FROM bookings
GROUP BY id
HAVING COUNT(*) > 1;

ALTER TABLE classes
MODIFY first_session_at VARCHAR(50);
SELECT COUNT(*) AS total_classes
FROM classes;
SELECT * FROM classes;
desc classes;
alter table classes modify column first_session_at datetime;
show tables;

-- ===== DATA CLEANING CHECKS =====
-- C1. Duplicate member emails (expect no rows)
SELECT LOWER(TRIM(email)) AS email, COUNT(*) AS copies FROM members GROUP BY LOWER(TRIM(email)) HAVING COUNT(*) > 1;
-- C2. Duplicate bookings: same member, same session
SELECT member_id, session_id, COUNT(*) AS copies FROM bookings GROUP BY member_id, session_id HAVING COUNT(*) > 1;
-- C3. Invalid values
SELECT COUNT(*) AS bad_checkins FROM check_ins WHERE minutes_inside <= 0 OR method NOT IN ('front_desk','key_fob','app_qr');
-- C4. Visits dated before the member joined
SELECT COUNT(*) AS early_visits FROM check_ins c JOIN members m ON m.id = c.member_id WHERE DATE(c.checked_in_at) < m.joined_on;
-- C5. Standardise text
UPDATE members SET email = LOWER(TRIM(email)), first_name = TRIM(first_name), last_name = TRIM(last_name) WHERE id > 0;

-- ===== BASIC =====
-- Q1. How many members, visits and bookings do we have?
SELECT (SELECT COUNT(*) FROM members) AS members, (SELECT COUNT(*) FROM check_ins) AS visits, (SELECT COUNT(*) FROM bookings) AS bookings;
-- Q2. What happens to bookings?
SELECT status, COUNT(*) AS total, ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM bookings), 1) AS pct FROM bookings GROUP BY status ORDER BY total DESC;
-- Q3. How do members check in?
SELECT method, COUNT(*) AS visits, ROUND(AVG(minutes_inside), 1) AS avg_minutes FROM check_ins GROUP BY method ORDER BY visits DESC;
-- Q4. How long is a typical visit?
SELECT MIN(minutes_inside) AS shortest, ROUND(AVG(minutes_inside), 1) AS average, MAX(minutes_inside) AS longest FROM check_ins;


## Key findings
#1. 63.9% of bookings are attended, 22.4% cancelled and 13.8% no-show.
#2. Evening is the busiest slot: 417 of 1,044 visits (40%).
#3. Tier 2 brings the most revenue: 1,794 of 4,480 per month (40%), assuming every member pays the monthly fee.
#4. Members on every plan attend about 2 booked classes a month, against allowances of 4 to 16.
#5. 52 of 120 members (43%) made fewer than half the average number of visits.
#6. One member (id 96) has 13 no-shows; the next highest has 6.

## Recommendations
#1. Contact low-activity members with a reminder or a free guided session.
#2. Introduce a no-show policy, such as a reminder message and a limit after repeated misses.
#3. Plan more staff for evenings, and help higher-tier members book more classes so they see value in their plan.