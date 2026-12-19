-- ПМ.11, вариант 13. Промежуточный слой для неизменённых CSV.
-- source_row начинается с 2: первая запись после заголовка.
-- При загрузке явно перечисляйте только столбцы CSV, в их порядке.

CREATE TABLE stg_products (
    source_row INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL DEFAULT 'products.csv',
    `category` TEXT NULL,
    `subcategory` TEXT NULL,
    `image_path` TEXT NULL,
    `name` TEXT NULL,
    `manufacturer` TEXT NULL,
    `description` TEXT NULL,
    `composition` TEXT NULL,
    `price` TEXT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_sizes (
    source_row INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL DEFAULT 'sizes.csv',
    `label` TEXT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_stock (
    source_row INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL DEFAULT 'stock.csv',
    `name` TEXT NULL,
    `manufacturer` TEXT NULL,
    `size` TEXT NULL,
    `available` TEXT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_users (
    source_row INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL DEFAULT 'users.csv',
    `last_name` TEXT NULL,
    `first_name` TEXT NULL,
    `patronymic` TEXT NULL,
    `login` TEXT NULL,
    `role` TEXT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE stg_orders (
    source_row INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL DEFAULT 'orders.csv',
    `order_id` TEXT NULL,
    `ordered_at` TEXT NULL,
    `full_name` TEXT NULL,
    `category` TEXT NULL,
    `name` TEXT NULL,
    `manufacturer` TEXT NULL,
    `size` TEXT NULL,
    `quantity` TEXT NULL,
    `unit_price` TEXT NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;

CREATE TABLE import_issue (
    issue_id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,
    source_file VARCHAR(64) NOT NULL,
    source_row INT UNSIGNED NOT NULL,
    issue_code VARCHAR(64) NOT NULL,
    reason VARCHAR(255) NOT NULL,
    disposition VARCHAR(32) NOT NULL,
    old_value TEXT NULL,
    new_value TEXT NULL,
    UNIQUE (source_file, source_row, issue_code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_bin;
