-- Rental Property Management System
-- Run this script once against a MySQL 8.0 server using a fresh schema.

CREATE DATABASE IF NOT EXISTS rental_management;
USE rental_management;

CREATE TABLE Property (
    property_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    city VARCHAR(60) NOT NULL,
    owner_name VARCHAR(100) NOT NULL
);

CREATE TABLE Unit (
    unit_id INT PRIMARY KEY,
    property_id INT NOT NULL,
    unit_type VARCHAR(20) NOT NULL,
    monthly_rent DECIMAL(10, 2) NOT NULL,
    status ENUM('Vacant', 'Occupied') NOT NULL DEFAULT 'Vacant',
    CONSTRAINT chk_unit_monthly_rent CHECK (monthly_rent > 0),
    CONSTRAINT fk_unit_property
        FOREIGN KEY (property_id) REFERENCES Property(property_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE Tenant (
    tenant_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    unit_id INT NOT NULL UNIQUE,
    move_in_date DATE NOT NULL,
    CONSTRAINT fk_tenant_unit
        FOREIGN KEY (unit_id) REFERENCES Unit(unit_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE RentPayment (
    payment_id INT PRIMARY KEY,
    tenant_id INT NOT NULL,
    pay_month DATE NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    status ENUM('Paid', 'Pending', 'Late') NOT NULL DEFAULT 'Pending',
    CONSTRAINT chk_payment_amount CHECK (amount > 0),
    CONSTRAINT fk_payment_tenant
        FOREIGN KEY (tenant_id) REFERENCES Tenant(tenant_id)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

INSERT INTO Property (property_id, name, city, owner_name) VALUES
(1, 'Willow Court', 'Austin', 'Maya Patel'),
(2, 'Lakeview Homes', 'Denver', 'Jordan Lee'),
(3, 'Cedar Apartments', 'Portland', 'Alex Morgan'),
(4, 'Maple Grove', 'Austin', 'Taylor Brooks');

INSERT INTO Unit (unit_id, property_id, unit_type, monthly_rent, status) VALUES
(1, 1, '2BHK', 1450.00, 'Occupied'),
(2, 1, '2BHK', 1250.00, 'Vacant'),
(3, 1, '1BHK', 1000.00, 'Vacant'),
(4, 1, 'Studio', 900.00, 'Vacant'),
(5, 2, '2BHK', 1600.00, 'Occupied'),
(6, 2, '1BHK', 1200.00, 'Occupied'),
(7, 2, '2BHK', 1500.00, 'Vacant'),
(8, 3, '2BHK', 1350.00, 'Occupied'),
(9, 3, '3BHK', 1900.00, 'Occupied'),
(10, 3, '1BHK', 1100.00, 'Vacant'),
(11, 4, '1BHK', 1050.00, 'Occupied'),
(12, 4, 'Studio', 850.00, 'Vacant');

INSERT INTO Tenant (tenant_id, name, phone, unit_id, move_in_date) VALUES
(1, 'Elena Ruiz', '555-0101', 1, '2025-03-15'),
(2, 'Marcus Chen', '555-0102', 5, '2025-06-01'),
(3, 'Priya Nair', '555-0103', 6, '2025-09-10'),
(4, 'Samira Johnson', '555-0104', 8, '2025-04-20'),
(5, 'Omar Hassan', '555-0105', 9, '2024-12-01'),
(6, 'Hazel Greene', '555-0106', 11, '2025-08-05');

SET @this_month = CAST(DATE_FORMAT(CURRENT_DATE, '%Y-%m-01') AS DATE);
SET @previous_month = DATE_SUB(@this_month, INTERVAL 1 MONTH);
SET @two_months_ago = DATE_SUB(@this_month, INTERVAL 2 MONTH);

INSERT INTO RentPayment (payment_id, tenant_id, pay_month, amount, status) VALUES
(1, 1, @this_month, 1450.00, 'Paid'),
(2, 1, @previous_month, 1450.00, 'Paid'),
(3, 1, @two_months_ago, 1425.00, 'Paid'),
(4, 2, @this_month, 1600.00, 'Paid'),
(5, 2, @previous_month, 1600.00, 'Paid'),
(6, 3, @this_month, 1200.00, 'Pending'),
(7, 3, @previous_month, 1200.00, 'Paid'),
(8, 4, @this_month, 1350.00, 'Late'),
(9, 4, @previous_month, 1350.00, 'Paid'),
(10, 5, @this_month, 1900.00, 'Paid'),
(11, 5, @previous_month, 1900.00, 'Paid'),
(12, 6, @this_month, 1050.00, 'Pending'),
(13, 6, @previous_month, 1050.00, 'Paid');

-- Safe INSERT and DELETE example: this temporary property has no dependent rows.
INSERT INTO Property (property_id, name, city, owner_name)
VALUES (99, 'Temporary Test Property', 'Austin', 'Demo Owner');
DELETE FROM Property WHERE property_id = 99;

-- ALTER TABLE example without adding a fifth table or changing the requested columns.
ALTER TABLE Unit ADD INDEX idx_unit_status (status);

-- Query 1: Vacant 2BHK units below the selected rent limit.
SET @rent_limit = 1550.00;
SELECT u.unit_id, p.name AS property_name, u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
WHERE u.status = 'Vacant'
  AND u.unit_type = '2BHK'
  AND u.monthly_rent < @rent_limit
ORDER BY u.monthly_rent ASC;

-- Query 2: Total paid rent collected per property.
SELECT p.property_id, p.name AS property_name,
       COALESCE(SUM(CASE WHEN rp.status = 'Paid' THEN rp.amount ELSE 0 END), 0)
           AS total_rent_collected
FROM Property AS p
LEFT JOIN Unit AS u ON u.property_id = p.property_id
LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
LEFT JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
GROUP BY p.property_id, p.name
ORDER BY p.property_id;

-- Query 3: Properties with more than two vacant units.
SELECT p.property_id, p.name AS property_name,
       COUNT(*) AS vacant_unit_count
FROM Property AS p
INNER JOIN Unit AS u ON u.property_id = p.property_id
WHERE u.status = 'Vacant'
GROUP BY p.property_id, p.name
HAVING COUNT(*) > 2;

-- Query 4: Tenant and corresponding property details.
SELECT t.tenant_id, t.name AS tenant_name, t.phone, t.move_in_date,
       p.property_id, p.name AS property_name, p.city, p.owner_name
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
INNER JOIN Property AS p ON p.property_id = u.property_id
ORDER BY t.tenant_id;

-- Query 5: Vacant units with no assigned tenant.
SELECT u.unit_id, p.name AS property_name, u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
WHERE t.tenant_id IS NULL
ORDER BY u.unit_id;

-- Query 6: Pending or late payments for the current month.
SELECT rp.payment_id, t.tenant_id, t.name AS tenant_name,
       rp.pay_month, rp.amount, rp.status
FROM RentPayment AS rp
INNER JOIN Tenant AS t ON t.tenant_id = rp.tenant_id
WHERE rp.pay_month = @this_month
  AND rp.status IN ('Pending', 'Late')
ORDER BY rp.payment_id;

-- Query 7: Tenants whose unit rent is above the average rent paid by tenants.
SELECT t.tenant_id, t.name AS tenant_name, u.monthly_rent
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
WHERE u.monthly_rent > (
    SELECT AVG(u2.monthly_rent)
    FROM Tenant AS t2
    INNER JOIN Unit AS u2 ON u2.unit_id = t2.unit_id
)
ORDER BY u.monthly_rent DESC;

-- Query 8: Tenants who have never had a late payment.
SELECT t.tenant_id, t.name AS tenant_name
FROM Tenant AS t
WHERE NOT EXISTS (
    SELECT 1
    FROM RentPayment AS rp
    WHERE rp.tenant_id = t.tenant_id
      AND rp.status = 'Late'
)
ORDER BY t.tenant_id;

-- Query 9: Record a new tenant moving into unit 2, then mark the unit occupied.
INSERT INTO Tenant (tenant_id, name, phone, unit_id, move_in_date)
VALUES (7, 'Avery Brooks', '555-0107', 2, CURRENT_DATE);

UPDATE Unit
SET status = 'Occupied'
WHERE unit_id = 2 AND status = 'Vacant';

-- Query 10: Create and display the vacant-units view.
CREATE OR REPLACE VIEW vw_vacant_units AS
SELECT u.unit_id, u.property_id, p.name AS property_name,
       u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
WHERE u.status = 'Vacant';

SELECT unit_id, property_id, property_name, unit_type, monthly_rent
FROM vw_vacant_units
ORDER BY unit_id;

-- Query 11: Rank properties by total paid rental income.
SELECT property_id, property_name, total_rental_income,
       RANK() OVER (ORDER BY total_rental_income DESC) AS income_rank
FROM (
    SELECT p.property_id, p.name AS property_name,
           COALESCE(SUM(CASE WHEN rp.status = 'Paid' THEN rp.amount ELSE 0 END), 0)
               AS total_rental_income
    FROM Property AS p
    LEFT JOIN Unit AS u ON u.property_id = p.property_id
    LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
    LEFT JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
    GROUP BY p.property_id, p.name
) AS property_income
ORDER BY income_rank, property_id;

-- Query 12: Number of properties in each city.
SELECT city, COUNT(*) AS property_count
FROM Property
GROUP BY city
ORDER BY city;

-- Query 13: Tenants and their unit rent, highest rent first.
SELECT t.tenant_id, t.name AS tenant_name, u.monthly_rent
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
ORDER BY u.monthly_rent DESC, t.tenant_id;

-- Query 14: Properties whose paid rental income exceeds average property income.
SELECT property_income.property_id, property_income.property_name,
       property_income.total_rental_income
FROM (
    SELECT p.property_id, p.name AS property_name,
           COALESCE(SUM(CASE WHEN rp.status = 'Paid' THEN rp.amount ELSE 0 END), 0)
               AS total_rental_income
    FROM Property AS p
    LEFT JOIN Unit AS u ON u.property_id = p.property_id
    LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
    LEFT JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
    GROUP BY p.property_id, p.name
) AS property_income
WHERE property_income.total_rental_income > (
    SELECT AVG(all_income.total_rental_income)
    FROM (
        SELECT p2.property_id,
               COALESCE(SUM(CASE WHEN rp2.status = 'Paid' THEN rp2.amount ELSE 0 END), 0)
                   AS total_rental_income
        FROM Property AS p2
        LEFT JOIN Unit AS u2 ON u2.property_id = p2.property_id
        LEFT JOIN Tenant AS t2 ON t2.unit_id = u2.unit_id
        LEFT JOIN RentPayment AS rp2 ON rp2.tenant_id = t2.tenant_id
        GROUP BY p2.property_id
    ) AS all_income
)
ORDER BY property_income.total_rental_income DESC;

-- Query 15: Tenants with pending rent payments.
SELECT t.tenant_id, t.name AS tenant_name, rp.pay_month, rp.amount, rp.status
FROM Tenant AS t
INNER JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
WHERE rp.status = 'Pending'
ORDER BY t.tenant_id, rp.pay_month;

-- Additional aggregate examples (COUNT, SUM, AVG, MAX and MIN).
SELECT COUNT(*) AS payment_count,
       SUM(amount) AS total_payment_amount,
       AVG(amount) AS average_payment_amount,
       MAX(amount) AS largest_payment,
       MIN(amount) AS smallest_payment
FROM RentPayment;

-- Demonstrate dropping the view after it has been queried above.
DROP VIEW IF EXISTS vw_vacant_units;
