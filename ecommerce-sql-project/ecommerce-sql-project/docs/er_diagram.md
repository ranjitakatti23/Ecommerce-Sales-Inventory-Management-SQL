# ER Diagram

The database has **6 core tables** plus one bonus audit table (`Inventory_Log`).

![ER diagram](er_diagram.png)

(Vector version: [er_diagram.svg](er_diagram.svg))

## Diagram as code (Mermaid)

GitHub draws this automatically.

```mermaid
erDiagram
    Categories ||--o{ Products : "has"
    Customers  ||--o{ Orders : "places"
    Orders     ||--|{ Order_Items : "contains"
    Products   ||--o{ Order_Items : "sold in"
    Orders     ||--o| Payments : "is paid by"
    Products   ||--o{ Inventory_Log : "stock changes logged in"

    Categories {
        int category_id PK
        varchar category_name UK
        varchar description
    }
    Customers {
        int customer_id PK
        varchar first_name
        varchar last_name
        varchar email UK
        varchar phone UK
        varchar city
        varchar state
        varchar country
        date registration_date
    }
    Products {
        int product_id PK
        varchar product_name
        varchar sku UK
        int category_id FK
        decimal price
        decimal cost_price
        int stock_quantity
        int reorder_level
        date added_date
        tinyint is_active
    }
    Orders {
        int order_id PK
        int customer_id FK
        datetime order_date
        enum status
        varchar shipping_city
        decimal total_amount
    }
    Order_Items {
        int order_item_id PK
        int order_id FK
        int product_id FK
        int quantity
        decimal unit_price
        decimal line_total
    }
    Payments {
        int payment_id PK
        int order_id FK
        datetime payment_date
        enum payment_method
        decimal amount
        enum payment_status
        varchar transaction_ref UK
    }
    Inventory_Log {
        int log_id PK
        int product_id FK
        int change_quantity
        int old_stock
        int new_stock
        varchar reason
        datetime log_date
    }
```

## Relationships in plain English

| Relationship | Type | Meaning | On delete |
| --- | --- | --- | --- |
| Categories -> Products | one-to-many | A category has many products; a product belongs to one category | RESTRICT (a category with products cannot be deleted) |
| Customers -> Orders | one-to-many | A customer can place many orders | RESTRICT (customers with orders cannot be deleted) |
| Orders -> Order_Items | one-to-many | An order contains one or more products | CASCADE (deleting an order deletes its items) |
| Products -> Order_Items | one-to-many | A product can appear in many orders | RESTRICT (a sold product cannot be deleted) |
| Orders -> Payments | one-to-one | Each order has exactly one payment record | CASCADE |
| Products -> Inventory_Log | one-to-many | Every stock change of a product is logged | CASCADE |

`Orders` and `Products` are connected in a **many-to-many** way (an order has many products, a product is in many orders). The `Order_Items` table is the "bridge" table that resolves this relationship.
