-- Setup
CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10,2) DEFAULT 0.00
);
CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10,2) NOT NULL
);
INSERT INTO accounts (name, balance) VALUES
('Alice',1000),('Bob',500),('Wally',750);
INSERT INTO products (shop,product,price) VALUES
('Joe''s Shop','Coke',2.50),('Joe''s Shop','Pepsi',3.00);

-- Task 1
BEGIN;
UPDATE accounts SET balance = balance - 100 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100 WHERE name = 'Bob';
COMMIT;
SELECT * FROM accounts ORDER BY id;

-- Task 2
BEGIN;
UPDATE accounts SET balance = balance - 500 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';

-- Task 3
BEGIN;
UPDATE accounts SET balance = balance - 100 WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts SET balance = balance + 100 WHERE name = 'Bob';
ROLLBACK TO my_savepoint;
UPDATE accounts SET balance = balance + 100 WHERE name = 'Wally';
COMMIT;
SELECT * FROM accounts ORDER BY id;

-- Task 4A — Console 1, Step 1
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';

-- Task 4A — Console 2, Step 2
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop,product,price) VALUES ('Joe''s Shop','Fanta',3.50);
COMMIT;

-- Task 4A — Console 1, Step 3
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Task 4B — Console 2, Step 1 (reset)
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop,product,price) VALUES
('Joe''s Shop','Coke',2.50),('Joe''s Shop','Pepsi',3.00);
COMMIT;

-- Task 4B — Console 1, Step 2
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM products WHERE shop = 'Joe''s Shop';

-- Task 4B — Console 2, Step 3
BEGIN;
DELETE FROM products WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop,product,price) VALUES ('Joe''s Shop','Fanta',3.50);
COMMIT;

-- Task 4B — Console 1, Step 4
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Task 5 — Console 1, Step 1
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';

-- Task 5 — Console 2, Step 2
BEGIN;
INSERT INTO products (shop,product,price) VALUES ('Joe''s Shop','Sprite',4.00);
COMMIT;

-- Task 5 — Console 1, Step 3
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Task 6 — Console 1, Step 1
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';

-- Task 6 — Console 2, Step 2
BEGIN;
UPDATE products SET price = 99.99 WHERE product = 'Fanta';

-- Task 6 — Console 1, Step 3
SELECT * FROM products WHERE shop = 'Joe''s Shop';

-- Task 6 — Console 2, Step 4
ROLLBACK;

-- Task 6 — Console 1, Step 5
SELECT * FROM products WHERE shop = 'Joe''s Shop';
COMMIT;

-- Exercise 1
BEGIN;
DO $$
BEGIN
    UPDATE accounts SET balance = balance - 200
    WHERE name = 'Bob' AND balance >= 200;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Insufficient funds or account not found';
    END IF;
    UPDATE accounts SET balance = balance + 200 WHERE name = 'Wally';
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Recipient not found';
    END IF;
END $$;
COMMIT;
SELECT * FROM accounts ORDER BY id;

-- Exercise 2
BEGIN;
INSERT INTO products (shop,product,price) VALUES ('Joe''s Shop','Water',1.50);
SAVEPOINT first_point;
UPDATE products SET price = 2.00 WHERE product = 'Water' AND shop = 'Joe''s Shop';
SAVEPOINT second_point;
DELETE FROM products WHERE product = 'Water' AND shop = 'Joe''s Shop';
ROLLBACK TO first_point;
COMMIT;
SELECT * FROM products ORDER BY id;

-- Exercise 3A — Console 1, Step 1
INSERT INTO accounts (name,balance) VALUES ('Concurrent Test',300);
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 200
WHERE name = 'Concurrent Test' AND balance >= 200 RETURNING *;

-- Exercise 3A — Console 2, Step 2 (waits for Console 1)
BEGIN ISOLATION LEVEL READ COMMITTED;
UPDATE accounts SET balance = balance - 200
WHERE name = 'Concurrent Test' AND balance >= 200 RETURNING *;

-- Exercise 3A — Console 1, Step 3
COMMIT;

-- Exercise 3A — Console 2, Step 4
COMMIT;
SELECT * FROM accounts WHERE name = 'Concurrent Test';

-- Exercise 3B — Console 1, Step 1
UPDATE accounts SET balance = 300 WHERE name = 'Concurrent Test';
BEGIN ISOLATION LEVEL SERIALIZABLE;
UPDATE accounts SET balance = balance - 200
WHERE name = 'Concurrent Test' AND balance >= 200 RETURNING *;

-- Exercise 3B — Console 2, Step 2 (waits for Console 1)
BEGIN ISOLATION LEVEL SERIALIZABLE;
UPDATE accounts SET balance = balance - 200
WHERE name = 'Concurrent Test' AND balance >= 200 RETURNING *;

-- Exercise 3B — Console 1, Step 3
COMMIT;

-- Exercise 3B — Console 2, Step 4 (after expected serialization error)
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Concurrent Test';

-- Exercise 4A — Console 1, Step 1 (autocommit)
CREATE TABLE sells (shop VARCHAR(100), product VARCHAR(100), price DECIMAL(10,2));
INSERT INTO sells VALUES ('Joe''s Shop','Coke',2.50),('Joe''s Shop','Pepsi',3.00);
SELECT MAX(price) FROM sells WHERE shop = 'Joe''s Shop';

-- Exercise 4A — Console 2, Step 2
BEGIN;
DELETE FROM sells WHERE shop = 'Joe''s Shop';
INSERT INTO sells VALUES ('Joe''s Shop','Fanta',3.50);
COMMIT;

-- Exercise 4A — Console 1, Step 3 (MAX 3.00 < MIN 3.50)
SELECT MIN(price) FROM sells WHERE shop = 'Joe''s Shop';

-- Exercise 4B — Console 1, Step 1
BEGIN;
DELETE FROM sells WHERE shop = 'Joe''s Shop';
INSERT INTO sells VALUES ('Joe''s Shop','Coke',2.50),('Joe''s Shop','Pepsi',3.00);
COMMIT;
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price) FROM sells WHERE shop = 'Joe''s Shop';

-- Exercise 4B — Console 2, Step 2
BEGIN;
DELETE FROM sells WHERE shop = 'Joe''s Shop';
INSERT INTO sells VALUES ('Joe''s Shop','Fanta',3.50);
COMMIT;

-- Exercise 4B — Console 1, Step 3
SELECT MIN(price) FROM sells WHERE shop = 'Joe''s Shop';
COMMIT;
SELECT MAX(price), MIN(price) FROM sells WHERE shop = 'Joe''s Shop';
