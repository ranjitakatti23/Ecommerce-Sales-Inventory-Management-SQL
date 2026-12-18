# Data Dictionary

Every table and column of `ecommerce_db`. Generated from the live MySQL schema (`information_schema`), with plain-English descriptions.

Key: **PK** = primary key, **FK** = foreign key, **UQ** = unique, **NN** = NOT NULL, **AI** = AUTO_INCREMENT.

## Customers

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `customer_id` | int | PK, NN, AI | Unique customer number |
| `first_name` | varchar(50) | NN | First name |
| `last_name` | varchar(50) | NN | Last name |
| `email` | varchar(100) | UQ, NN | Login/contact email (unique, stored in lowercase by a trigger) |
| `phone` | varchar(15) | UQ, NN | 10-digit mobile number (unique) |
| `city` | varchar(50) | NN | City of residence |
| `state` | varchar(50) | NN | State of residence |
| `country` | varchar(50) | NN, DEFAULT India | Country (default India) |
| `registration_date` | date | NN | Date the customer signed up |

## Categories

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `category_id` | int | PK, NN, AI | Unique category number |
| `category_name` | varchar(60) | UQ, NN | Category name (unique) |
| `description` | varchar(255) |  | Short description of the category |

## Products

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `product_id` | int | PK, NN, AI | Unique product number |
| `product_name` | varchar(120) | NN | Product name shown to customers |
| `sku` | varchar(20) | UQ, NN | Internal stock keeping code (unique) |
| `category_id` | int | FK -> Categories.category_id, NN | Category the product belongs to |
| `price` | decimal(10,2) | NN | Selling price in rupees (must be > 0) |
| `cost_price` | decimal(10,2) | NN | Purchase cost in rupees (cannot exceed price) |
| `stock_quantity` | int | NN, DEFAULT 0 | Units currently in the warehouse (never negative) |
| `reorder_level` | int | NN, DEFAULT 10 | Re-order when stock falls to this number or lower |
| `added_date` | date | NN | Date the product was added to the catalogue |
| `is_active` | tinyint(1) | NN, DEFAULT 1 | 1 = on sale, 0 = discontinued |

## Orders

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `order_id` | int | PK, NN, AI | Unique order number |
| `customer_id` | int | FK -> Customers.customer_id, NN | Customer who placed the order |
| `order_date` | datetime | NN, DEFAULT CURRENT_TIMESTAMP, GENERATED | Date and time of the order |
| `status` | enum('Pending','Processing','Shipped','Delivered','Cancelled') | NN, DEFAULT Pending | Pending, Processing, Shipped, Delivered or Cancelled |
| `shipping_city` | varchar(50) | NN | City the order is shipped to |
| `total_amount` | decimal(12,2) | NN, DEFAULT 0.00 | Order total in rupees (kept up to date by triggers) |

## Order_Items

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `order_item_id` | int | PK, NN, AI | Unique line number |
| `order_id` | int | FK -> Orders.order_id, NN | Order this line belongs to |
| `product_id` | int | FK -> Products.product_id, NN | Product that was bought |
| `quantity` | int | NN | Units bought (must be > 0) |
| `unit_price` | decimal(10,2) | NN | Price per unit at the time of purchase |
| `line_total` | decimal(12,2) | GENERATED | quantity x unit_price (calculated by MySQL) |

## Payments

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `payment_id` | int | PK, NN, AI | Unique payment number |
| `order_id` | int | FK -> Orders.order_id, UQ, NN | Order that was paid for (one payment per order) |
| `payment_date` | datetime | NN | Date and time of the payment |
| `payment_method` | enum('Credit Card','Debit Card','UPI','Net Banking','Cash on Delivery') | NN | Credit Card, Debit Card, UPI, Net Banking or Cash on Delivery |
| `amount` | decimal(12,2) | NN | Amount paid (must equal the order total) |
| `payment_status` | enum('Paid','Pending','Failed','Refunded') | NN, DEFAULT Pending | Paid, Pending, Failed or Refunded |
| `transaction_ref` | varchar(30) | UQ | Online transaction reference (NULL for Cash on Delivery) |

## Inventory_Log

| Column | Data type | Constraints | Description |
| --- | --- | --- | --- |
| `log_id` | int | PK, NN, AI | Unique log number |
| `product_id` | int | FK -> Products.product_id, NN | Product whose stock changed |
| `change_quantity` | int | NN | Units added (+) or removed (-) |
| `old_stock` | int | NN | Stock before the change |
| `new_stock` | int | NN | Stock after the change |
| `reason` | varchar(100) | NN | Why the stock changed |
| `log_date` | datetime | NN, DEFAULT CURRENT_TIMESTAMP, GENERATED | When the change happened |
