# Rental Property Management System

A beginner-friendly MySQL 8.0 DBMS mini-project for managing rental properties, units, tenants, vacancies, and rent payments.

## 1. Introduction and objectives

Small landlords need a simple way to track where their properties are, which units are vacant, who occupies each unit, and whether rent has been paid. This database organizes that information into related tables and demonstrates common SQL operations used to retrieve and maintain it.

Objectives:

- Store properties, units, tenants, and monthly rent payments.
- Preserve relationships with primary and foreign keys.
- Prevent invalid rents, duplicate tenant phone numbers, and multiple current tenants in one unit.
- Find vacant units, rent collection totals, pending payments, and property income rankings.
- Practice joins, aggregates, subqueries, views, updates, inserts, deletes, and window functions.

## 2. Database creation

The script creates and selects the `rental_management` database. It is intended to run once on a fresh schema; it does not delete an existing database or its data.

```sql
CREATE DATABASE IF NOT EXISTS rental_management;
USE rental_management;
```

Run the complete script with MySQL 8.0, for example from Command Prompt:

```text
mysql -u root -p < rental_management.sql
```

The complete, executable schema, sample data, and queries are in [rental_management.sql](./rental_management.sql).

## 3. Tables and constraints

The database has exactly four base tables:

| Table | Columns |
|---|---|
| `Property` | `property_id` (PK), `name`, `city`, `owner_name` |
| `Unit` | `unit_id` (PK), `property_id` (FK), `unit_type`, `monthly_rent`, `status` |
| `Tenant` | `tenant_id` (PK), `name`, `phone`, `unit_id` (FK), `move_in_date` |
| `RentPayment` | `payment_id` (PK), `tenant_id` (FK), `pay_month`, `amount`, `status` |

Important constraints and defaults:

- All primary keys and required descriptive fields are `NOT NULL`.
- `Unit.monthly_rent` and `RentPayment.amount` must be greater than zero (`CHECK`).
- `Tenant.phone` is `UNIQUE`; `Tenant.unit_id` is also `UNIQUE` so one current tenant occupies a unit.
- Foreign keys connect units to properties, tenants to units, and payments to tenants. Deletes of referenced parent rows are restricted.
- Unit status is `Vacant` or `Occupied` and defaults to `Vacant`.
- Payment status is `Paid`, `Pending`, or `Late` and defaults to `Pending`.
- Monetary values use `DECIMAL(10,2)`; dates use `DATE`.

## 4. Relationship explanation

```text
Property (1) ───< Unit (1) ─── 0..1 Tenant (1) ───< RentPayment
```

- A property can contain many units; each unit belongs to one property.
- A unit has at most one current tenant; each tenant is assigned to one unit.
- A tenant can have many rent-payment records; each payment belongs to one tenant.

## 5. Sample data

The script inserts four properties in Austin, Denver, and Portland; twelve units; six initial tenants; and thirteen payments. It includes vacant and occupied units, three vacant units at Willow Court, and paid, pending, and late payments. Payment months are based on the current month at execution time.

The script also demonstrates a safe insert/delete using an unreferenced temporary property, and uses `ALTER TABLE` to add an index to the unit status column. These operations do not add a fifth table or extra columns.

## 6–8. Queries, explanations, and execution results

The following outputs were captured by executing the complete SQL script on MySQL 8.0.44 on **2026-12-14**. The month is calculated dynamically by the script; the captured current month is `2026-12-01`.

### Query 1 — Vacant 2BHK units under a selected rent

Uses a rent limit of `$1,550` and sorts qualifying vacant 2BHK units from least to most expensive.

```sql
SET @rent_limit = 1550.00;
SELECT u.unit_id, p.name AS property_name, u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
WHERE u.status = 'Vacant'
  AND u.unit_type = '2BHK'
  AND u.monthly_rent < @rent_limit
ORDER BY u.monthly_rent ASC;
```

| unit_id | property_name | unit_type | monthly_rent |
|---:|---|---|---:|
| 2 | Willow Court | 2BHK | 1250.00 |
| 7 | Lakeview Homes | 2BHK | 1500.00 |

### Query 2 — Total rent collected per property

Adds up payments with status `Paid`, grouped by property. Pending and late payments are not counted as collected.

```sql
SELECT p.property_id, p.name AS property_name,
       COALESCE(SUM(CASE WHEN rp.status = 'Paid' THEN rp.amount ELSE 0 END), 0)
           AS total_rent_collected
FROM Property AS p
LEFT JOIN Unit AS u ON u.property_id = p.property_id
LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
LEFT JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
GROUP BY p.property_id, p.name
ORDER BY p.property_id;
```

| property_id | property_name | total_rent_collected |
|---:|---|---:|
| 1 | Willow Court | 4325.00 |
| 2 | Lakeview Homes | 4400.00 |
| 3 | Cedar Apartments | 5150.00 |
| 4 | Maple Grove | 1050.00 |

### Query 3 — Properties with more than two vacant units

Filters to vacant units, groups them by property, and uses `HAVING` to keep groups with a count greater than two.

```sql
SELECT p.property_id, p.name AS property_name,
       COUNT(*) AS vacant_unit_count
FROM Property AS p
INNER JOIN Unit AS u ON u.property_id = p.property_id
WHERE u.status = 'Vacant'
GROUP BY p.property_id, p.name
HAVING COUNT(*) > 2;
```

| property_id | property_name | vacant_unit_count |
|---:|---|---:|
| 1 | Willow Court | 3 |

### Query 4 — Tenant and property details

Uses `INNER JOIN` across tenants, units, and properties to show each initial tenant's property.

```sql
SELECT t.tenant_id, t.name AS tenant_name, t.phone, t.move_in_date,
       p.property_id, p.name AS property_name, p.city, p.owner_name
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
INNER JOIN Property AS p ON p.property_id = u.property_id
ORDER BY t.tenant_id;
```

| tenant_id | tenant_name | phone | move_in_date | property_id | property_name | city | owner_name |
|---:|---|---|---|---:|---|---|---|
| 1 | Elena Ruiz | 555-0101 | 2025-03-15 | 1 | Willow Court | Austin | Maya Patel |
| 2 | Marcus Chen | 555-0102 | 2025-06-01 | 2 | Lakeview Homes | Denver | Jordan Lee |
| 3 | Priya Nair | 555-0103 | 2025-09-10 | 2 | Lakeview Homes | Denver | Jordan Lee |
| 4 | Samira Johnson | 555-0104 | 2025-04-20 | 3 | Cedar Apartments | Portland | Alex Morgan |
| 5 | Omar Hassan | 555-0105 | 2024-12-01 | 3 | Cedar Apartments | Portland | Alex Morgan |
| 6 | Hazel Greene | 555-0106 | 2025-08-05 | 4 | Maple Grove | Austin | Taylor Brooks |

### Query 5 — Units without an assigned tenant

Uses a `LEFT JOIN` and a `NULL` check to find units with no tenant record.

```sql
SELECT u.unit_id, p.name AS property_name, u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
LEFT JOIN Tenant AS t ON t.unit_id = u.unit_id
WHERE t.tenant_id IS NULL
ORDER BY u.unit_id;
```

| unit_id | property_name | unit_type | monthly_rent |
|---:|---|---|---:|
| 2 | Willow Court | 2BHK | 1250.00 |
| 3 | Willow Court | 1BHK | 1000.00 |
| 4 | Willow Court | Studio | 900.00 |
| 7 | Lakeview Homes | 2BHK | 1500.00 |
| 10 | Cedar Apartments | 1BHK | 1100.00 |
| 12 | Maple Grove | Studio | 850.00 |

### Query 6 — Current-month pending or late payments

Filters the payment month to the current month and returns both pending and late payment statuses.

```sql
SELECT rp.payment_id, t.tenant_id, t.name AS tenant_name,
       rp.pay_month, rp.amount, rp.status
FROM RentPayment AS rp
INNER JOIN Tenant AS t ON t.tenant_id = rp.tenant_id
WHERE rp.pay_month = @this_month
  AND rp.status IN ('Pending', 'Late')
ORDER BY rp.payment_id;
```

| payment_id | tenant_id | tenant_name | pay_month | amount | status |
|---:|---:|---|---|---:|---|
| 6 | 3 | Priya Nair | 2026-12-01 | 1200.00 | Pending |
| 8 | 4 | Samira Johnson | 2026-12-01 | 1350.00 | Late |
| 12 | 6 | Hazel Greene | 2026-12-01 | 1050.00 | Pending |

### Query 7 — Tenants paying above the average rent

The subquery calculates average rent across current tenants' units; the outer query returns rents above that average (`$1,425.00`).

```sql
SELECT t.tenant_id, t.name AS tenant_name, u.monthly_rent
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
WHERE u.monthly_rent > (
    SELECT AVG(u2.monthly_rent)
    FROM Tenant AS t2
    INNER JOIN Unit AS u2 ON u2.unit_id = t2.unit_id
)
ORDER BY u.monthly_rent DESC;
```

| tenant_id | tenant_name | monthly_rent |
|---:|---|---:|
| 5 | Omar Hassan | 1900.00 |
| 2 | Marcus Chen | 1600.00 |
| 1 | Elena Ruiz | 1450.00 |

### Query 8 — Tenants who have never made a late payment

`NOT EXISTS` excludes any tenant with at least one late payment.

```sql
SELECT t.tenant_id, t.name AS tenant_name
FROM Tenant AS t
WHERE NOT EXISTS (
    SELECT 1
    FROM RentPayment AS rp
    WHERE rp.tenant_id = t.tenant_id
      AND rp.status = 'Late'
)
ORDER BY t.tenant_id;
```

| tenant_id | tenant_name |
|---:|---|
| 1 | Elena Ruiz |
| 2 | Marcus Chen |
| 3 | Priya Nair |
| 5 | Omar Hassan |
| 6 | Hazel Greene |

### Query 9 — Move in a tenant and update unit status

The script first inserts Avery Brooks as the new tenant in vacant unit 2. It then runs the requested `UPDATE`; one row is changed from `Vacant` to `Occupied`.

```sql
INSERT INTO Tenant (tenant_id, name, phone, unit_id, move_in_date)
VALUES (7, 'Avery Brooks', '555-0107', 2, CURRENT_DATE);

UPDATE Unit
SET status = 'Occupied'
WHERE unit_id = 2 AND status = 'Vacant';
```

Execution result: **1 tenant inserted; 1 unit updated.**

### Query 10 — Create and query the vacant-units view

Creates `vw_vacant_units` from units whose current status is vacant, then selects the view.

```sql
CREATE OR REPLACE VIEW vw_vacant_units AS
SELECT u.unit_id, u.property_id, p.name AS property_name,
       u.unit_type, u.monthly_rent
FROM Unit AS u
INNER JOIN Property AS p ON p.property_id = u.property_id
WHERE u.status = 'Vacant';

SELECT unit_id, property_id, property_name, unit_type, monthly_rent
FROM vw_vacant_units
ORDER BY unit_id;
```

| unit_id | property_id | property_name | unit_type | monthly_rent |
|---:|---:|---|---|---:|
| 3 | 1 | Willow Court | 1BHK | 1000.00 |
| 4 | 1 | Willow Court | Studio | 900.00 |
| 7 | 2 | Lakeview Homes | 2BHK | 1500.00 |
| 10 | 3 | Cedar Apartments | 1BHK | 1100.00 |
| 12 | 4 | Maple Grove | Studio | 850.00 |

### Query 11 — Rank properties by rental income

Calculates paid rental income per property and ranks it using MySQL's `RANK()` window function.

```sql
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
```

| property_id | property_name | total_rental_income | income_rank |
|---:|---|---:|---:|
| 3 | Cedar Apartments | 5150.00 | 1 |
| 2 | Lakeview Homes | 4400.00 | 2 |
| 1 | Willow Court | 4325.00 | 3 |
| 4 | Maple Grove | 1050.00 | 4 |

### Query 12 — Property count by city

Groups properties by city and counts each group.

```sql
SELECT city, COUNT(*) AS property_count
FROM Property
GROUP BY city
ORDER BY city;
```

| city | property_count |
|---|---:|
| Austin | 2 |
| Denver | 1 |
| Portland | 1 |

### Query 13 — Tenants and monthly rent, highest first

Joins tenants to their units and sorts by monthly rent in descending order. This runs after Query 9, so Avery Brooks is included.

```sql
SELECT t.tenant_id, t.name AS tenant_name, u.monthly_rent
FROM Tenant AS t
INNER JOIN Unit AS u ON u.unit_id = t.unit_id
ORDER BY u.monthly_rent DESC, t.tenant_id;
```

| tenant_id | tenant_name | monthly_rent |
|---:|---|---:|
| 5 | Omar Hassan | 1900.00 |
| 2 | Marcus Chen | 1600.00 |
| 1 | Elena Ruiz | 1450.00 |
| 4 | Samira Johnson | 1350.00 |
| 7 | Avery Brooks | 1250.00 |
| 3 | Priya Nair | 1200.00 |
| 6 | Hazel Greene | 1050.00 |

### Query 14 — Properties above average property income

The subquery calculates average paid income across all properties (`$3,731.25`), including properties with no paid payments.

```sql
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
```

| property_id | property_name | total_rental_income |
|---:|---|---:|
| 3 | Cedar Apartments | 5150.00 |
| 2 | Lakeview Homes | 4400.00 |
| 1 | Willow Court | 4325.00 |

### Query 15 — Tenants with pending payments

Uses an inner join and filters payment records to `Pending`.

```sql
SELECT t.tenant_id, t.name AS tenant_name, rp.pay_month, rp.amount, rp.status
FROM Tenant AS t
INNER JOIN RentPayment AS rp ON rp.tenant_id = t.tenant_id
WHERE rp.status = 'Pending'
ORDER BY t.tenant_id, rp.pay_month;
```

| tenant_id | tenant_name | pay_month | amount | status |
|---:|---|---|---:|---|
| 3 | Priya Nair | 2026-12-01 | 1200.00 | Pending |
| 6 | Hazel Greene | 2026-12-01 | 1050.00 | Pending |

## 9. View and additional SQL operations

The vacant-unit view is created and queried in Query 10. The full script drops it after the query to demonstrate `DROP VIEW`. It also demonstrates:

- `INSERT` and safe `DELETE`: creates and removes the unreferenced property with ID 99.
- `UPDATE`: marks unit 2 occupied after Avery's tenant record is inserted.
- `ALTER TABLE`: adds `idx_unit_status` to `Unit`.
- Aggregates: `COUNT()`, `SUM()`, `AVG()`, `MAX()`, and `MIN()` over rent payments.
- `GROUP BY`, `HAVING`, `INNER JOIN`, `LEFT JOIN`, subqueries, `NOT EXISTS`, and `RANK()`.

Aggregate execution result:

| payment_count | total_payment_amount | average_payment_amount | largest_payment | smallest_payment |
|---:|---:|---:|---:|---:|
| 13 | 18525.00 | 1425.000000 | 1900.00 | 1050.00 |

The view is dropped at the end of the script after its output has been returned. The four base tables remain.

## 10. Conclusion

This project demonstrates a normalized, relational design for a small rental portfolio. Its keys and constraints protect important relationships and values, while its sample queries provide useful views of vacancies, tenants, payment status, and property income. The script runs on MySQL 8.0 and produces the result sets shown above.
"# sql_project" 
"# sql_project" 

