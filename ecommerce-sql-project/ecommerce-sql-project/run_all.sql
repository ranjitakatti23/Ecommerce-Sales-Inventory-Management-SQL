-- =====================================================================
-- File    : run_all.sql
-- Purpose : Builds the whole project from the MySQL command line.
--
-- How to run (open a terminal INSIDE the project folder):
--     mysql -u root -p < run_all.sql
--
-- NOTE: SOURCE is a mysql command-line feature. MySQL Workbench does not
-- run SOURCE inside the editor; Workbench users should open
-- sql/00_setup_all_in_one.sql instead.
-- =====================================================================

SOURCE sql/01_schema/01_create_database.sql;
SOURCE sql/01_schema/02_create_tables.sql;

SOURCE sql/02_data/01_insert_categories.sql;
SOURCE sql/02_data/02_insert_customers.sql;
SOURCE sql/02_data/03_insert_products.sql;
SOURCE sql/02_data/04_insert_orders.sql;
SOURCE sql/02_data/05_insert_order_items.sql;
SOURCE sql/02_data/06_insert_payments.sql;
SOURCE sql/02_data/07_verify_data.sql;

SOURCE sql/03_views/01_create_views.sql;
SOURCE sql/04_stored_procedures/01_create_procedures.sql;
SOURCE sql/05_triggers/01_create_triggers.sql;
