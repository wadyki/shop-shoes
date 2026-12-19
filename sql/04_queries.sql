SELECT
  (SELECT COUNT(*) FROM product) AS products,
  (SELECT COUNT(*) FROM size) AS sizes,
  (SELECT COUNT(*) FROM stock_item) AS stock_items,
  (SELECT COUNT(*) FROM customer) AS customers,
  (SELECT COUNT(*) FROM sales_order) AS sales_orders,
  (SELECT COUNT(*) FROM order_line) AS order_lines,
  (SELECT COALESCE(SUM(available),0) FROM stock_item) AS stock_total,
  (SELECT COALESCE(SUM(quantity*unit_price),0) FROM order_line) AS historical_total,
  (SELECT COUNT(DISTINCT source_file,source_row) FROM import_issue WHERE disposition='rejected') AS rejected_rows;
