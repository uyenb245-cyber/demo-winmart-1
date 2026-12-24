-- =========================================================
-- WinMart Hanoi Inventory Management System (YC 5)
-- File: schema.sql (PostgreSQL 17/18)
-- Chay truoc seed.sql va truoc triggers.sql
-- =========================================================

DROP TABLE IF EXISTS inventory_txn CASCADE;
DROP TABLE IF EXISTS purchase_order CASCADE;
DROP TABLE IF EXISTS transfer_line CASCADE;
DROP TABLE IF EXISTS transfer CASCADE;
DROP TABLE IF EXISTS replenishment_request CASCADE;
DROP TABLE IF EXISTS sales_invoice_line CASCADE;
DROP TABLE IF EXISTS sales_invoice CASCADE;
DROP TABLE IF EXISTS stock CASCADE;
DROP TABLE IF EXISTS batch CASCADE;
DROP TABLE IF EXISTS stock_policy CASCADE;
DROP TABLE IF EXISTS employee CASCADE;
DROP TABLE IF EXISTS location CASCADE;
DROP TABLE IF EXISTS product CASCADE;
DROP TABLE IF EXISTS supplier CASCADE;
DROP TABLE IF EXISTS category CASCADE;

-- 1. MASTER DATA (6 bang)
CREATE TABLE category (
    category_id     SERIAL PRIMARY KEY,
    name            VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE supplier (
    supplier_id     SERIAL PRIMARY KEY,
    name            VARCHAR(150) NOT NULL,
    phone           VARCHAR(30),
    lead_time_days  INTEGER NOT NULL CHECK (lead_time_days >= 0)
);

CREATE TABLE product (
    product_id      SERIAL PRIMARY KEY,
    sku             VARCHAR(50) NOT NULL UNIQUE,
    name            VARCHAR(200) NOT NULL,
    unit            VARCHAR(30) NOT NULL,
    price           NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    category_id     INTEGER NOT NULL REFERENCES category(category_id),
    supplier_id     INTEGER NOT NULL REFERENCES supplier(supplier_id),
    is_fresh        BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE TABLE location (
    location_id     SERIAL PRIMARY KEY,
    code            VARCHAR(20) NOT NULL UNIQUE,
    name            VARCHAR(150) NOT NULL,
    type            VARCHAR(10) NOT NULL CHECK (type IN ('DC', 'STORE')),
    address         VARCHAR(255)
);

CREATE TABLE employee (
    employee_id     SERIAL PRIMARY KEY,
    name            VARCHAR(150) NOT NULL,
    role            VARCHAR(20) NOT NULL CHECK (role IN ('CASHIER', 'STORE_MANAGER', 'WAREHOUSE')),
    location_id     INTEGER NOT NULL REFERENCES location(location_id)
);

CREATE TABLE stock_policy (
    location_id     INTEGER NOT NULL REFERENCES location(location_id),
    product_id      INTEGER NOT NULL REFERENCES product(product_id),
    safety_stock    NUMERIC(12, 2) NOT NULL CHECK (safety_stock >= 0),
    reorder_point   NUMERIC(12, 2) NOT NULL CHECK (reorder_point >= 0),
    max_qty         NUMERIC(12, 2) NOT NULL CHECK (max_qty >= 0),
    PRIMARY KEY (location_id, product_id),
    CHECK (max_qty >= reorder_point)
);

-- 2. KHO / INVENTORY (3 bang)
CREATE TABLE batch (
    batch_id        SERIAL PRIMARY KEY,
    product_id      INTEGER NOT NULL REFERENCES product(product_id),
    batch_no        VARCHAR(60) NOT NULL,
    expiry_date     DATE NOT NULL,
    received_date   DATE NOT NULL DEFAULT CURRENT_DATE,
    UNIQUE (product_id, batch_no)
);

CREATE TABLE stock (
    location_id     INTEGER NOT NULL REFERENCES location(location_id),
    batch_id        INTEGER NOT NULL REFERENCES batch(batch_id),
    quantity        NUMERIC(12, 2) NOT NULL CHECK (quantity >= 0),
    PRIMARY KEY (location_id, batch_id)
);

-- 3. GIAO DICH (6 bang)
CREATE TABLE sales_invoice (
    invoice_id      SERIAL PRIMARY KEY,
    location_id     INTEGER NOT NULL REFERENCES location(location_id),
    cashier_id      INTEGER NOT NULL REFERENCES employee(employee_id),
    sold_at         TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE sales_invoice_line (
    line_id         SERIAL PRIMARY KEY,
    invoice_id      INTEGER NOT NULL REFERENCES sales_invoice(invoice_id) ON DELETE CASCADE,
    batch_id        INTEGER NOT NULL REFERENCES batch(batch_id),
    quantity        NUMERIC(12, 2) NOT NULL CHECK (quantity > 0),
    unit_price      NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0)
);

CREATE TABLE replenishment_request (
    request_id      SERIAL PRIMARY KEY,
    location_id     INTEGER NOT NULL REFERENCES location(location_id),
    product_id      INTEGER NOT NULL REFERENCES product(product_id),
    suggested_qty   NUMERIC(12, 2) NOT NULL CHECK (suggested_qty >= 0),
    approved_qty    NUMERIC(12, 2) CHECK (approved_qty IS NULL OR approved_qty >= 0),
    status          VARCHAR(20) NOT NULL CHECK (
                        status IN ('DRAFT', 'APPROVED', 'REJECTED', 'SHIPPED', 'CLOSED', 'CANCELLED')
                    ),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    approved_by     INTEGER REFERENCES employee(employee_id),
    approved_at     TIMESTAMP
);

-- Lop bao ve chong tao trung yeu cau dang mo cho cung (location_id, product_id)
CREATE UNIQUE INDEX uq_repl_req_open
ON replenishment_request (location_id, product_id)
WHERE status IN ('DRAFT', 'APPROVED', 'SHIPPED');

CREATE TABLE transfer (
    transfer_id         SERIAL PRIMARY KEY,
    request_id          INTEGER NOT NULL UNIQUE REFERENCES replenishment_request(request_id),
    from_location_id    INTEGER NOT NULL REFERENCES location(location_id),
    to_location_id      INTEGER NOT NULL REFERENCES location(location_id),
    status              VARCHAR(20) NOT NULL CHECK (status IN ('PICKING', 'SHIPPED', 'RECEIVED')),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    shipped_at          TIMESTAMP,
    received_at         TIMESTAMP,
    CHECK (from_location_id <> to_location_id)
);

CREATE TABLE transfer_line (
    transfer_line_id    SERIAL PRIMARY KEY,
    transfer_id         INTEGER NOT NULL REFERENCES transfer(transfer_id) ON DELETE CASCADE,
    batch_id            INTEGER NOT NULL REFERENCES batch(batch_id),
    qty_shipped         NUMERIC(12, 2) NOT NULL CHECK (qty_shipped > 0),
    qty_received        NUMERIC(12, 2) NOT NULL DEFAULT 0 CHECK (qty_received >= 0)
);

CREATE TABLE purchase_order (
    po_id           SERIAL PRIMARY KEY,
    request_id      INTEGER REFERENCES replenishment_request(request_id),
    supplier_id     INTEGER NOT NULL REFERENCES supplier(supplier_id),
    product_id      INTEGER NOT NULL REFERENCES product(product_id),
    qty             NUMERIC(12, 2) NOT NULL CHECK (qty > 0),
    status          VARCHAR(20) NOT NULL CHECK (status IN ('CREATED')),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE inventory_txn (
    txn_id          SERIAL PRIMARY KEY,
    txn_time        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    location_id     INTEGER NOT NULL REFERENCES location(location_id),
    batch_id        INTEGER NOT NULL REFERENCES batch(batch_id),
    qty_change      NUMERIC(12, 2) NOT NULL,
    txn_type        VARCHAR(20) NOT NULL CHECK (
                        txn_type IN ('SALE', 'TRANSFER_OUT', 'TRANSFER_IN', 'ADJUST')
                    ),
    ref_table       VARCHAR(50),
    ref_id          INTEGER
);