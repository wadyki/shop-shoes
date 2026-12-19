-- Run in a database with loaded staging tables and empty business tables.
DELIMITER //
CREATE PROCEDURE import_checked()
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF EXISTS (SELECT 1 FROM category) OR EXISTS (SELECT 1 FROM manufacturer)
       OR EXISTS (SELECT 1 FROM size) OR EXISTS (SELECT 1 FROM app_role) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Target tables must be empty';
    END IF;

    START TRANSACTION;
    DELETE FROM import_issue;
    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'PRODUCT_INVALID','Invalid product fields or price','rejected',NULL
    FROM stg_products s
    WHERE TRIM(COALESCE(category,''))='' OR TRIM(COALESCE(subcategory,''))='' OR TRIM(COALESCE(manufacturer,''))='' OR TRIM(COALESCE(name,''))='' OR COALESCE(price,'') NOT REGEXP '^[0-9]{1,10}([.][0-9]{1,2})?$' OR CAST(price AS DECIMAL(12,2))<=0;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'PRODUCT_DUPLICATE','Duplicate product key','rejected',NULL
    FROM stg_products s
    WHERE (SELECT COUNT(*) FROM stg_products p WHERE p.name=s.name AND p.manufacturer=s.manufacturer)>1;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'SIZE_INVALID','Empty or duplicated size','rejected',NULL
    FROM stg_sizes s
    WHERE TRIM(COALESCE(label,''))='' OR (SELECT COUNT(*) FROM stg_sizes z WHERE z.label=s.label)>1;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'USER_INVALID','Empty user field or duplicated login','rejected',NULL
    FROM stg_users s
    WHERE TRIM(COALESCE(login,''))='' OR TRIM(COALESCE(last_name,''))='' OR TRIM(COALESCE(first_name,''))='' OR TRIM(COALESCE(role,''))='' OR (SELECT COUNT(*) FROM stg_users u WHERE u.login=s.login)>1;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'STOCK_LINK','Product or size not found','rejected',CONCAT_WS(' / ',s.name,s.manufacturer,s.size)
    FROM stg_stock s
    WHERE NOT EXISTS (SELECT 1 FROM stg_products p WHERE p.name=s.name AND p.manufacturer=s.manufacturer) OR NOT EXISTS (SELECT 1 FROM stg_sizes z WHERE z.label=s.size);

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'STOCK_INVALID','Invalid or duplicated stock entry','rejected',NULL
    FROM stg_stock s
    WHERE COALESCE(available,'') NOT REGEXP '^[0-9]{1,10}$' OR CAST(available AS UNSIGNED)>2147483647 OR (SELECT COUNT(*) FROM stg_stock t WHERE t.name=s.name AND t.manufacturer=s.manufacturer AND t.size=s.size)>1;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'ORDER_LINK','Product or stock entry not found','rejected',CONCAT_WS(' / ',s.name,s.manufacturer,s.size)
    FROM stg_orders s
    WHERE NOT EXISTS (SELECT 1 FROM stg_stock t JOIN stg_products p ON p.name=t.name AND p.manufacturer=t.manufacturer WHERE t.name=s.name AND t.manufacturer=s.manufacturer AND t.size=s.size AND p.category=s.category);

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'ORDER_CUSTOMER','Customer not found or ambiguous','rejected',s.full_name
    FROM stg_orders s
    WHERE (SELECT COUNT(*) FROM stg_users u WHERE CONCAT_WS(' ',u.last_name,u.first_name,NULLIF(u.patronymic,''))=s.full_name)<>1;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'ORDER_QUANTITY','Quantity must be a positive integer','rejected',s.quantity
    FROM stg_orders s
    WHERE COALESCE(quantity,'') NOT REGEXP '^[0-9]{1,10}$' OR CAST(quantity AS UNSIGNED) NOT BETWEEN 1 AND 2147483647;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'ORDER_INVALID','Invalid order number, date or price','rejected',NULL
    FROM stg_orders s
    WHERE COALESCE(order_id,'') NOT REGEXP '^[0-9]{1,10}$' OR CAST(order_id AS UNSIGNED) NOT BETWEEN 1 AND 4294967295 OR COALESCE(ordered_at,'') NOT REGEXP '^[1-9][0-9]{3}-(0[1-9]|1[0-2])-([0-2][0-9]|3[01]) ([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$' OR COALESCE(CAST(SUBSTRING(ordered_at,9,2) AS UNSIGNED) BETWEEN 1 AND DAY(LAST_DAY(CONCAT(LEFT(ordered_at,7),'-01'))),0)=0 OR COALESCE(unit_price,'') NOT REGEXP '^[0-9]{1,10}([.][0-9]{1,2})?$' OR CAST(unit_price AS DECIMAL(12,2))<=0;

    INSERT INTO import_issue (source_file,source_row,issue_code,reason,disposition,old_value)
    SELECT s.source_file,s.source_row,'ORDER_CONFLICT','Inconsistent order header or duplicate order position','rejected',NULL
    FROM stg_orders s
    WHERE EXISTS (SELECT 1 FROM stg_orders t WHERE CAST(t.order_id AS UNSIGNED)=CAST(s.order_id AS UNSIGNED) AND t.source_row<>s.source_row AND (NOT(t.ordered_at <=> s.ordered_at) OR NOT(t.full_name <=> s.full_name) OR (t.name=s.name AND t.manufacturer=s.manufacturer AND t.size=s.size)));

    COMMIT;

    IF EXISTS (SELECT 1 FROM import_issue WHERE disposition='rejected') THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Import refused: review import_issue';
    END IF;

    START TRANSACTION;
    INSERT INTO category (name) SELECT DISTINCT category FROM stg_products;
    INSERT INTO subcategory (category_id,name)
        SELECT DISTINCT c.category_id,s.subcategory FROM stg_products s JOIN category c ON c.name=s.category;
    INSERT INTO manufacturer (name) SELECT DISTINCT manufacturer FROM stg_products;
    INSERT INTO size (label) SELECT label FROM stg_sizes;
    INSERT INTO product (subcategory_id,manufacturer_id,name,image_path,description,composition,price)
        SELECT sc.subcategory_id,m.manufacturer_id,s.name,COALESCE(s.image_path,''),
               COALESCE(s.description,''),COALESCE(s.composition,''),CAST(s.price AS DECIMAL(12,2))
        FROM stg_products s JOIN category c ON c.name=s.category
        JOIN subcategory sc ON sc.category_id=c.category_id AND sc.name=s.subcategory
        JOIN manufacturer m ON m.name=s.manufacturer;
    INSERT INTO stock_item (product_id,size_id,available)
        SELECT p.product_id,z.size_id,CAST(s.available AS UNSIGNED)
        FROM stg_stock s JOIN manufacturer m ON m.name=s.manufacturer
        JOIN product p ON p.name=s.name AND p.manufacturer_id=m.manufacturer_id
        JOIN size z ON z.label=s.size;
    INSERT INTO app_role (name) SELECT DISTINCT role FROM stg_users;
    INSERT INTO customer (role_id,login,last_name,first_name,patronymic)
        SELECT r.role_id,s.login,s.last_name,s.first_name,COALESCE(s.patronymic,'')
        FROM stg_users s JOIN app_role r ON r.name=s.role;
    INSERT INTO sales_order (order_id,customer_id,ordered_at)
        SELECT DISTINCT CAST(s.order_id AS UNSIGNED),c.customer_id,s.ordered_at
        FROM stg_orders s JOIN customer c
          ON CONCAT_WS(' ',c.last_name,c.first_name,NULLIF(c.patronymic,''))=s.full_name;
    INSERT INTO order_line (order_id,item_id,quantity,unit_price)
        SELECT CAST(s.order_id AS UNSIGNED),i.item_id,CAST(s.quantity AS UNSIGNED),CAST(s.unit_price AS DECIMAL(12,2))
        FROM stg_orders s JOIN manufacturer m ON m.name=s.manufacturer
        JOIN product p ON p.name=s.name AND p.manufacturer_id=m.manufacturer_id
        JOIN size z ON z.label=s.size
        JOIN stock_item i ON i.product_id=p.product_id AND i.size_id=z.size_id;

    IF (SELECT COUNT(*) FROM product) <> (SELECT COUNT(*) FROM stg_products)
       OR (SELECT COUNT(*) FROM size) <> (SELECT COUNT(*) FROM stg_sizes)
       OR (SELECT COUNT(*) FROM stock_item) <> (SELECT COUNT(*) FROM stg_stock)
       OR (SELECT COUNT(*) FROM customer) <> (SELECT COUNT(*) FROM stg_users)
       OR (SELECT COUNT(*) FROM sales_order) <> (SELECT COUNT(DISTINCT CAST(order_id AS UNSIGNED)) FROM stg_orders)
       OR (SELECT COUNT(*) FROM order_line) <> (SELECT COUNT(*) FROM stg_orders) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Imported row counts do not match';
    END IF;
    COMMIT;
END//
DELIMITER ;
