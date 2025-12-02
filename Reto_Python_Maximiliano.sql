/* =========================================================
   RETO TEST PYTHON FOR DATA - NORTHWIND
   Autor: Maximiliano Boarini
   Base de datos: Northwind (PostgreSQL)
   ========================================================= */

/* ===========================
   EJERCICIO 2 - PRIMERAS CONSULTAS
   =========================== */

/* 2.1 ¿Cuántos empleados tenemos contratados?
        Mostrar id, nombre, apellido, ciudad y país. */
SELECT
    employee_id,
    first_name,
    last_name,
    city,
    country
FROM employees;

/* 2.2 ¿Qué productos tenemos?
        id producto, id proveedor, nombre, precio por unidad,
        unidades en stock, unidades pedidas, discontinuados. */
SELECT
    product_id,
    supplier_id,
    product_name,
    unit_price,
    units_in_stock,
    units_on_order,
    discontinued
FROM products;

/* 2.3 ¿Tenemos productos descontinuados?
        Nombre del producto y cantidad en stock. */
SELECT
    product_name,
    units_in_stock
FROM products
WHERE discontinued = 1;

/* 2.4 ¿Qué proveedores tenemos?
        id compañía, nombre compañía, ciudad y país. */
SELECT
    supplier_id AS company_id,
    company_name,
    city,
    country
FROM suppliers;

/* 2.5 ¿Qué pedidos hemos tenido?
        número de pedido, id cliente, id transportista,
        fecha pedido, fecha requerida y fecha envío real. */
SELECT
    order_id,
    customer_id,
    ship_via AS shipper_id,
    order_date,
    required_date,
    shipped_date
FROM orders;

/* 2.6 ¿Cuántos pedidos hemos tenido? */
SELECT
    COUNT(*) AS total_orders
FROM orders;

/* 2.7 ¿Cuántos clientes tenemos?
        id cliente, nombre compañía, ciudad y país. */
SELECT
    customer_id,
    company_name,
    city,
    country
FROM customers;

SELECT
    COUNT(*) AS total_customers
FROM customers;

/* 2.8 ¿Con qué empresas de transporte trabajamos?
        id transportista y nombre compañía. */
SELECT
    shipper_id,
    company_name
FROM shippers;

/* 2.9 Relaciones de reporte entre empleados
        (quién reporta a quién). */
SELECT
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.reports_to,
    m.first_name || ' ' || m.last_name AS manager_name
FROM employees e
LEFT JOIN employees m
       ON e.reports_to = m.employee_id
ORDER BY manager_name NULLS FIRST, employee_name;


/* ===========================
   EJERCICIO 3 - ANÁLISIS DE LA EMPRESA
   =========================== */

/* 3.1 Evolución de los pedidos en el tiempo:
        meses, años y número de pedidos por mes. */
SELECT
    DATE_PART('year', order_date)  AS year,
    DATE_PART('month', order_date) AS month,
    COUNT(*)                       AS orders_count
FROM orders
GROUP BY year, month
ORDER BY year, month;

/* 3.2 Países con más ventas y distribución por continente.
   CONTINENTE según el diccionario del enunciado. */
SELECT
    c.country,
    CASE
        WHEN c.country IN ('Austria','Belgium','Denmark','Finland','France',
                           'Germany','Ireland','Italy','Norway','Poland',
                           'Portugal','Spain','Sweden','Switzerland','UK')
            THEN 'Europe'
        WHEN c.country IN ('Argentina','Brazil','Canada','Mexico','USA','Venezuela')
            THEN 'America'
        ELSE 'Other'
    END AS continent,
    COUNT(*) AS total_orders
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.country, continent
ORDER BY total_orders DESC;

/* (Opcional: distribución solo por continente) */
SELECT
    CASE
        WHEN c.country IN ('Austria','Belgium','Denmark','Finland','France',
                           'Germany','Ireland','Italy','Norway','Poland',
                           'Portugal','Spain','Sweden','Switzerland','UK')
            THEN 'Europe'
        WHEN c.country IN ('Argentina','Brazil','Canada','Mexico','USA','Venezuela')
            THEN 'America'
        ELSE 'Other'
    END AS continent,
    COUNT(*) AS total_orders
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY continent
ORDER BY total_orders DESC;

/* 3.3 Retrasos en pedidos por compañía de transporte.
        Diferencia entre fecha enviada y fecha requerida. */
SELECT
    o.ship_via AS shipper_id,
    s.company_name AS shipper_name,
    (o.shipped_date::date - o.required_date::date) AS delay_days
FROM orders o
JOIN shippers s ON o.ship_via = s.shipper_id
WHERE o.shipped_date IS NOT NULL;

/* 3.4 Distribución media del precio del pedido por país del cliente.
   Primero obtenemos el total de cada pedido. */
WITH order_totals AS (
    SELECT
        od.order_id,
        SUM(od.unit_price * od.quantity * (1 - od.discount)) AS order_total
    FROM order_details od
    GROUP BY od.order_id
)
SELECT
    c.country,
    AVG(ot.order_total) AS avg_order_total
FROM order_totals ot
JOIN orders o   ON ot.order_id = o.order_id
JOIN customers c ON o.customer_id = c.customer_id
GROUP BY c.country
ORDER BY avg_order_total DESC;

/* 3.5 Clientes sin pedidos y porcentaje sobre el total. */
WITH customers_with_orders AS (
    SELECT
        c.customer_id,
        c.company_name,
        COUNT(o.order_id) AS order_count
    FROM customers c
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.company_name
)
SELECT
    COUNT(*) FILTER (WHERE order_count = 0) AS customers_without_orders,
    COUNT(*)                               AS total_customers,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE order_count = 0) / COUNT(*),
        2
    ) AS pct_customers_without_orders
FROM customers_with_orders;

/* (Opcional: listado de clientes sin pedidos) */
SELECT
    c.customer_id,
    c.company_name
FROM customers c
LEFT JOIN orders o ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL;

/* 3.6 Productos más demandados (por cantidad vendida). */
SELECT
    p.product_id,
    p.product_name,
    SUM(od.quantity) AS total_quantity_sold
FROM order_details od
JOIN products p ON od.product_id = p.product_id
GROUP BY p.product_id, p.product_name
ORDER BY total_quantity_sold DESC;

/* 3.6 (parte restock) Productos con 20 o menos unidades en stock
        y que además tienen unidades pedidas. */
SELECT
    p.product_id,
    p.product_name,
    p.units_in_stock,
    p.units_on_order
FROM products p
WHERE p.units_in_stock <= 20
  AND p.units_on_order > 0
ORDER BY p.units_in_stock ASC;


/* ===========================
   EJERCICIO 4 - QUERIES AVANZADAS
   =========================== */

/* 4.1 Última vez que se pidió un producto de cada categoría. */
SELECT
    c.category_id,
    c.category_name,
    MAX(o.order_date) AS last_order_date
FROM categories c
JOIN products p      ON p.category_id = c.category_id
JOIN order_details od ON od.product_id = p.product_id
JOIN orders o        ON o.order_id = od.order_id
GROUP BY c.category_id, c.category_name
ORDER BY last_order_date DESC;

/* 4.2 Productos que nunca se han vendido por su precio original
        (todas sus ventas tienen descuento > 0). */
SELECT
    p.product_id,
    p.product_name
FROM products p
JOIN order_details od ON od.product_id = p.product_id
GROUP BY p.product_id, p.product_name
HAVING MIN(od.discount) > 0;

/* 4.3 Información de productos de la categoría "Confections":
        id producto, nombre producto, id categoría. */
SELECT
    product_id,
    product_name,
    category_id
FROM products
WHERE category_id = (
    SELECT category_id
    FROM categories
    WHERE category_name = 'Confections'
);

/* 4.4 Proveedores de los que se puede prescindir
        (todos sus productos están discontinuados). */
SELECT
    s.supplier_id,
    s.company_name
FROM suppliers s
JOIN products p ON p.supplier_id = s.supplier_id
GROUP BY s.supplier_id, s.company_name
HAVING BOOL_AND(p.discontinued = 1);

/* 4.5 Clientes que compraron más de 30 artículos "Chai"
        en un único pedido. */
SELECT
    c.customer_id,
    c.company_name,
    o.order_id,
    SUM(od.quantity) AS total_chai_quantity
FROM customers c
JOIN orders o        ON o.customer_id = c.customer_id
JOIN order_details od ON od.order_id = o.order_id
JOIN products p      ON p.product_id = od.product_id
WHERE p.product_name = 'Chai'
GROUP BY c.customer_id, c.company_name, o.order_id
HAVING SUM(od.quantity) > 30
ORDER BY total_chai_quantity DESC;

/* 4.6 Clientes cuya suma total de carga ("freight")
        en sus pedidos es mayor de 1000. */
SELECT
    c.customer_id,
    c.company_name,
    SUM(o.freight) AS total_freight
FROM customers c
JOIN orders o ON o.customer_id = c.customer_id
GROUP BY c.customer_id, c.company_name
HAVING SUM(o.freight) > 1000
ORDER BY total_freight DESC;

/* 4.7 Ciudades con 5 o más empleados. */
SELECT
    city,
    COUNT(*) AS employee_count
FROM employees
GROUP BY city
HAVING COUNT(*) >= 5
ORDER BY employee_count DESC;
