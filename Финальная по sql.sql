CREATE DATABASE Customers_transactions;
UPDATE customers SET Gender= NULL WHERE Gender ='';
UPDATE customers SET Age= NULL WHERE Age ='';
ALTER TABLE customers MODIFY Age INT NULL;

SELECT * FROM customers;

CREATE TABLE Transactions
(date_new DATE,
Id_check INT,
ID_client INT,
Count_products DECIMAL (10,3),
Sum_payment DECIMAL (10,2));

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\TRANSACTIONS_final.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW VARIABLES LIKE 'secure_file_priv';

SELECT * FROM transactions;



# Задание 1

# Отфильтруем транзакции по периоду

SELECT *
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'


# Найдём клиентов с транзакциями в каждом месяце

SELECT ID_client
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ID_client
HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12


# Рассчитаем метрики по этим клиентам

SELECT
    t.ID_client,
    COUNT(*) AS total_transactions,
    AVG(t.Sum_payment) AS avg_check,
    SUM(t.Sum_payment) / 12 AS avg_monthly_sum
FROM transactions t
JOIN (
    SELECT ID_client
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    GROUP BY ID_client
    HAVING COUNT(DISTINCT DATE_FORMAT(date_new, '%Y-%m')) = 12
) active_clients ON t.ID_client = active_clients.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.ID_client



# Задание 2

# Подготовим транзакции с месяцем

SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(*) AS total_operations,
    SUM(Sum_payment) AS total_payment,
    ROUND(AVG(Sum_payment), 2) AS avg_check
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month

# Среднее количество клиентов в месяц

SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(DISTINCT ID_client) AS active_clients
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month


# Доля операций и суммы в месяц от общего за год

SELECT
    DATE_FORMAT(date_new, '%Y-%m') AS month,
    COUNT(*) AS ops_month,
    SUM(Sum_payment) AS sum_month,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM transactions WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'), 4) 
    AS share_ops,
    ROUND(SUM(Sum_payment) / (SELECT SUM(Sum_payment) FROM transactions WHERE date_new BETWEEN '2015-06-01' 
    AND '2016-06-01'), 4) AS share_sum
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month
ORDER BY month


# % соотношение M/F/NA в каждом месяце + их доля затрат

SELECT
    DATE_FORMAT(t.date_new, '%Y-%m') AS month,
    COALESCE(c.Gender, 'NA') AS gender_group,
    COUNT(DISTINCT t.ID_client) AS client_count,
    SUM(t.Sum_payment) AS total_payment,
    ROUND(SUM(t.Sum_payment) / (
        SELECT SUM(Sum_payment)
        FROM transactions
        WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    ), 4) AS share_of_total
FROM transactions t
JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY month, gender_group
ORDER BY month, gender_group


# Задание 3

# Создаем возрастные группы

SELECT
    CASE
        WHEN Age IS NULL THEN 'Unknown'
        WHEN Age BETWEEN 0 AND 9 THEN '0–9'
        WHEN Age BETWEEN 10 AND 19 THEN '10–19'
        WHEN Age BETWEEN 20 AND 29 THEN '20–29'
        WHEN Age BETWEEN 30 AND 39 THEN '30–39'
        WHEN Age BETWEEN 40 AND 49 THEN '40–49'
        WHEN Age BETWEEN 50 AND 59 THEN '50–59'
        WHEN Age BETWEEN 60 AND 69 THEN '60–69'
        WHEN Age BETWEEN 70 AND 79 THEN '70–79'
        WHEN Age >= 80 THEN '80+'
    END AS age_group,
    COUNT(*) AS client_count
FROM customers c
GROUP BY age_group
ORDER BY age_group


# Объединяем с транзакциями

SELECT
    DATE_FORMAT(t.date_new, '%Y') AS years,
    age_group,
    COUNT(*) AS operations,
    SUM(t.Sum_payment) AS total_payment
FROM transactions t
JOIN (
    SELECT
        ID_client,
        CASE
            WHEN Age IS NULL THEN 'Unknown'
            WHEN Age BETWEEN 0 AND 9 THEN '0–9'
            WHEN Age BETWEEN 10 AND 19 THEN '10–19'
            WHEN Age BETWEEN 20 AND 29 THEN '20–29'
            WHEN Age BETWEEN 30 AND 39 THEN '30–39'
            WHEN Age BETWEEN 40 AND 49 THEN '40–49'
            WHEN Age BETWEEN 50 AND 59 THEN '50–59'
            WHEN Age BETWEEN 60 AND 69 THEN '60–69'
            WHEN Age BETWEEN 70 AND 79 THEN '70–79'
            WHEN Age >= 80 THEN '80+'
        END AS age_group
    FROM customers
) age_map ON t.ID_client = age_map.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY years, age_group
ORDER BY years, age_group


# Добавим поквартально - средние показатели и %.

SELECT
    CONCAT(YEAR(t.date_new), '-Q', QUARTER(t.date_new)) AS quarter,
    age_group,
    COUNT(*) AS operations,
    SUM(t.Sum_payment) AS total_payment,
    ROUND(AVG(t.Sum_payment), 2) AS avg_payment,
    ROUND(COUNT(*) * 1.0 / (
        SELECT COUNT(*) FROM transactions
        WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    ), 4) AS share_of_ops,
    ROUND(SUM(t.Sum_payment) / (
        SELECT SUM(Sum_payment) FROM transactions
        WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
    ), 4) AS share_of_sum
FROM transactions t
JOIN (
    SELECT
        ID_client,
        CASE
            WHEN Age IS NULL THEN 'Unknown'
            WHEN Age BETWEEN 0 AND 9 THEN '0–9'
            WHEN Age BETWEEN 10 AND 19 THEN '10–19'
            WHEN Age BETWEEN 20 AND 29 THEN '20–29'
            WHEN Age BETWEEN 30 AND 39 THEN '30–39'
            WHEN Age BETWEEN 40 AND 49 THEN '40–49'
            WHEN Age BETWEEN 50 AND 59 THEN '50–59'
            WHEN Age BETWEEN 60 AND 69 THEN '60–69'
            WHEN Age BETWEEN 70 AND 79 THEN '70–79'
            WHEN Age >= 80 THEN '80+'
        END AS age_group
    FROM customers
) age_map ON t.ID_client = age_map.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY quarter, age_group
ORDER BY quarter, age_group