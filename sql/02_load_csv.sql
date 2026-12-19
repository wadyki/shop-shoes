-- Выполнять из корня проекта в базе с пустыми stg-таблицами.
-- Исходные CSV имеют окончания строк CRLF и заголовки.
START TRANSACTION;

LOAD DATA LOCAL INFILE 'data/variant-13/products.csv'
INTO TABLE stg_products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(`category`, `subcategory`, `image_path`, `name`, `manufacturer`, `description`, `composition`, `price`);

LOAD DATA LOCAL INFILE 'data/variant-13/sizes.csv'
INTO TABLE stg_sizes
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(`label`);

LOAD DATA LOCAL INFILE 'data/variant-13/stock.csv'
INTO TABLE stg_stock
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(`name`, `manufacturer`, `size`, `available`);

LOAD DATA LOCAL INFILE 'data/variant-13/users.csv'
INTO TABLE stg_users
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(`last_name`, `first_name`, `patronymic`, `login`, `role`);

LOAD DATA LOCAL INFILE 'data/variant-13/orders.csv'
INTO TABLE stg_orders
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' ESCAPED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(`order_id`, `ordered_at`, `full_name`, `category`, `name`, `manufacturer`, `size`, `quantity`, `unit_price`);

COMMIT;

SELECT 'products.csv' AS source_file, COUNT(*) AS rows_loaded FROM stg_products
UNION ALL SELECT 'sizes.csv', COUNT(*) FROM stg_sizes
UNION ALL SELECT 'stock.csv', COUNT(*) FROM stg_stock
UNION ALL SELECT 'users.csv', COUNT(*) FROM stg_users
UNION ALL SELECT 'orders.csv', COUNT(*) FROM stg_orders;
