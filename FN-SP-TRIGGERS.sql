use production 
use sales


CREATE PROCEDURE sp_FindProducts
AS

BEGIN
SELECT product_name, list_price
FROM production.dbo.products
ORDER BY list_price
END;

EXEC sp_FindProducts 200;

ALTER PROCEDURE	sp_FindProducts(@min_list_price AS decimal)
AS
BEGIN
SELECT product_name, product_id, list_price
FROM production.dbo.products
WHERE list_price >= @min_list_price
ORDER BY product_name
END;

DROP PROCEDURE	sp_ListOfProducts

ALTER PROCEDURE	sp_FindProducts
(@min_list_price AS decimal,
@max_list_price AS decimal,
@name AS varchar(max) 
)

AS
BEGIN
SELECT product_name, product_id, list_price
FROM production.dbo.products
WHERE list_price >= @min_list_price 
AND list_price <= @max_list_price
AND product_name LIKE '%' +@name+ '%'
ORDER BY list_price
END;

EXEC sp_FindProducts 200, 500, 'Trek';
-- Both the above and below exec works
EXEC sp_FindProducts 
@min_list_price = 200, 
@max_list_price = 500,
@name = 'Trek';


ALTER PROCEDURE sp_OrderManagement
(
@OrderId AS int
)
AS
BEGIN
SELECT p.product_name, 
oi.order_id, 
quantity, 
oi.list_price,
oi.discount, 
(oi.quantity * oi.list_price) - oi.discount AS Total
FROM sales.dbo.order_items oi
JOIN production.dbo.products p
ON oi.product_id = p.product_id
WHERE oi.order_id = @OrderId
END;

EXEC sp_OrderManagement 13;


SELECT quantity, list_price, discount, (quantity * list_price) - (discount) AS netSales
FROM sales.dbo.order_items;



SELECT store_id, product_id
FROM production.dbo.stocks

-- calculates the net sales based on the quantity, list price, and discount:

CREATE OR ALTER FUNCTION Fn_NetSale
(
    @quantity INT,
    @list_price DEC(10,2),
    @discount DEC(4,2)
)
RETURNS DEC(10,2)
AS 
BEGIN
    RETURN (@quantity * @list_price) - (@discount);
END;

SELECT sales.dbo.Fn_NetSale(10, 100, 0.1) NetSale;

SELECT order_id, SUM(sales.dbo.Fn_NetSale(quantity, list_price, discount)) AS netAmount
FROM sales.dbo.order_items
GROUP BY order_id
ORDER BY netAmount DESC;

-- create a table-valued function that returns a list of products including 
-- product name, model year and the list price for a specific model year:

CREATE OR ALTER FUNCTION Fn_ProductInYear
(
@model_year INT
)
RETURNS TABLE
AS
RETURN
    SELECT product_name, model_year, list_price
    FROM production.dbo.products
    WHERE model_year = @model_year;

    SELECT * 
    FROM Fn_ProductInYear (2018);

--  the following statement modifies the udfProductInYear 
-- by changing the existing parameter and adding one more parameter:

CREATE OR ALTER FUNCTION Fn_ProductInYear
(
@start_year INT,
@end_year INT
)
RETURNS TABLE
AS
RETURN
    SELECT product_name, model_year, list_price
    FROM production.dbo.products
    WHERE model_year BETWEEN @start_year AND @end_year;

    SELECT product_name, model_year, list_price
    FROM Fn_ProductInYear (2017, 2018)
    ORDER BY model_year DESC;


    -- Multi-statement table-valued functions (MSTVF) 
CREATE OR ALTER FUNCTION Fn_Contacts()
RETURNS @contacts TABLE
(
        first_name VARCHAR(50),
        last_name VARCHAR(50),
        email VARCHAR(255),
        phone VARCHAR(25),
        contact_type VARCHAR(20)
)
AS
BEGIN
    INSERT INTO @contacts
    SELECT first_name, last_name,email, phone, 'Staff'
    FROM sales.dbo.staffs 

    INSERT INTO @contacts
    SELECT first_name, last_name,email, phone, 'Customer'
    FROM sales.dbo.customers
Return
END;

SELECT *
FROM Fn_Contacts();
-- ------------------------------------------------------------------------------------------------------

CREATE TABLE production.dbo.product_audits
(
change_id INT IDENTITY (1,1) PRIMARY KEY,
product_id INT NOT NULL,
product_name VARCHAR(255) NOT NULL,
brand_id INT NOT NULL,
category_id INT NOT NULL,
model_year SMALLINT NOT NULL,
list_price DEC(10,2) NOT NULL,
updated_at DATETIME NOT NULL,
operation CHAR(3) NOT NULL,
CHECK(operation = 'INS' or operation='DEL')
);

DROP TABLE production.dbo.product_audits;

CREATE TRIGGER trg_product_audit
ON products
AFTER INSERT, DELETE
AS
BEGIN
SET NOCOUNT ON;
INSERT INTO product_audits
(
    product_id, 
    product_name,
    brand_id,
    category_id,
    model_year,
    list_price, 
    updated_at, 
    operation
)
SELECT
    i.product_id,
    product_name,
    brand_id,
    category_id,
    model_year,
    i.list_price,
    GETDATE(),
    'INS'
FROM
    inserted i
UNION ALL
SELECT
        d.product_id,
        product_name,
        brand_id,
        category_id,
        model_year,
        d.list_price,
        GETDATE(),
        'DEL'
    FROM
        deleted d;
END;

DROP TRIGGER trg_product_audit

INSERT INTO production.dbo.products
(
    product_name, 
    brand_id, 
    category_id, 
    model_year, 
    list_price
)
VALUES (
    'Test product',
    1,
    1,
    2018,
    599
);

SELECT 
    * 
FROM 
   production.dbo.product_audits;

-- Write a procedure to return all orders for a given customer_id.

   CREATE PROCEDURE sp_Orders
   AS
   BEGIN
   SELECT c.customer_id, o.order_id
   FROM sales.dbo.customers c
   JOIN sales.dbo.orders o
   ON c.customer_id = o.customer_id
   END;

-- Same as above using func method
CREATE FUNCTION Fn_Orders
(
@customer_id INT
)
returns table 
AS
return
    SELECT customer_id, order_id
    FROM sales.dbo.orders
    WHERE customer_id = @customer_id


SELECT * FROM Fn_Orders(2);

-- - Create a procedure to update the order_status of an order.

INSERT INTO sales.dbo.orders
  ( customer_id, order_status,order_date, required_date, shipped_date, store_id, staff_id)
  VALUES
  (1445, 3, GETDATE(), GETDATE(), GETDATE(), 1, 2 );
  
CREATE PROCEDURE sp_orderStatus
(@order_id INT,
@newStatus INT
)
   AS
   BEGIN
   UPDATE sales.dbo.orders
   SET order_status = @newStatus
   WHERE order_id =@order_id
   END;

   EXEC sp_orderStatus 1617

  SELECT * FROM sales.dbo.orders
  ORDER BY order_id DESC;

  -- - Build a procedure to calculate the total amount of an order.

  CREATE PROCEDURE sp_orderAmount
  (
  @order_id INT, 
  @ordAmt DECIMAL (10,2) OUTPUT
  )
   AS
   BEGIN
   SET NOCOUNT ON;

   SELECT @ordAmt = SUM(quantity * list_price) 
   FROM sales.dbo.order_items
   WHERE order_id = @order_id
   END;

   DECLARE @Total DECIMAL(10,2);

EXEC sp_orderAmount @order_id = 101, @ordAmt = @Total OUTPUT;

PRINT 'Total Amount: ' + CAST(@Total AS VARCHAR);
 
-- Create a procedure to list all products in a given category.
use production

CREATE PROCEDURE sp_products
(
@category_name VARCHAR(255)
)

AS
BEGIN
SELECT p.product_name, c.category_name, c.category_id
FROM production.dbo.products p 
JOIN production.dbo.categories c
ON p.category_id = c.category_id
WHERE c.category_name = @category_name
END;

EXEC sp_products 'Mountain Bikes';

-- Build a procedure to return staff working in a given store.
use sales
CREATE PROCEDURE sp_staff
(
@store_name VARCHAR(255)
)

AS
BEGIN
SELECT st.first_name, st.last_name, s.store_id, s.store_name
FROM sales.dbo.staffs st
JOIN sales.dbo.stores s
ON st.store_id = s.store_id
WHERE s.store_name = @store_name
END;

EXEC sp_staff 'Santa Cruz Bikes'

-- 7.Write a procedure to return the top N customers by total spending.

ALTER PROCEDURE sp_CustTopN
(
@GrandTotal DECIMAL(10,2) OUTPUT
)
AS
BEGIN

SELECT @GrandTotal = SUM((oi.quantity * oi.list_price) - oi.discount)
FROM sales.dbo.orders o 
JOIN sales.dbo.order_items oi
ON o.order_id = oi.order_id

SELECT (c.first_name + ' ' + c.last_name) AS CustomerName, o.customer_id, 
        SUM((oi.quantity * oi.list_price) - oi.discount) AS TotalSpent
FROM sales.dbo.customers c
JOIN sales.dbo.orders o 
ON c.customer_id = o.customer_id
JOIN sales.dbo.order_items oi
ON o.order_id = oi.order_id
GROUP BY o.customer_id, c.first_name, c.last_name
ORDER BY TotalSpent DESC
END;
EXEC sp_CustTopN


DECLARE @Total DECIMAL(15,2);

EXEC sp_CustTopN   @GrandTotal  = @Total OUTPUT

PRINT 'Total Amount: ' + CAST(@Total AS VARCHAR)
 

-- - Create a procedure to search orders using optional parameters (customer_id, store_id, order_status).

ALTER PROCEDURE sp_OptionalParameters
(
@customer_id INT = NULL,
@store_id INT = NULL,
@order_status INT = NULL
)
AS
BEGIN
SELECT (c.first_name + ' ' + c.last_name) AS CustomerName, 
c.customer_id, o.store_id, o.order_status
FROM sales.dbo.orders o
JOIN sales.dbo.customers c
ON o.customer_id = c.customer_id
WHERE (@customer_id IS NULL OR c.customer_id = @customer_id)
AND (@store_id IS NULL OR  o.store_id = @store_id)
AND (@order_status IS NULL OR o.order_status = @order_status)
END;

EXEC sp_OptionalParameters @store_id = 1


CREATE PROCEDURE SearchOrders
(
    @customer_id INT = NULL,
    @store_id INT = NULL,
    @order_status VARCHAR(50) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        order_id,
        customer_id,
        store_id,
        order_status,
        order_date
    FROM sales.dbo.orders
    WHERE 
        (@customer_id IS NULL OR customer_id = @customer_id)
        AND (@store_id IS NULL OR store_id = @store_id)
        AND (@order_status IS NULL OR order_status = @order_status);
END;

-- Search by customer only
EXEC SearchOrders @customer_id = 101;

-- Search by store and status
EXEC SearchOrders @store_id = 5, @order_status = 4

-- Search all orders (no filters)
EXEC SearchOrders;


-- Build a procedure to return monthly sales totals for a given year.

ALTER PROCEDURE sp_MonthlySales
(@year INT)
AS
BEGIN
SELECT MONTH(o.order_date) AS MonthNum, YEAR(o.order_date) AS YearNum, 
SUM((oi.quantity * oi.list_price) - oi.discount) AS Sales
FROM sales.dbo.order_items oi
JOIN sales.dbo.orders o
ON oi.order_id = o.order_id
GROUP BY MONTH(o.order_date), YEAR(o.order_date)
HAVING YEAR(o.order_date) = @year
ORDER BY MonthNum, YearNum
END;

EXEC sp_MonthlySales @year = 2018

-- Write a procedure to deduct stock quantities after an order is completed.

CREATE PROCEDURE sp_stockQuantity

AS
BEGIN 
UPDATE s 
SET s.quantity = s.quantity - oi.quantity
FROM production.dbo.stocks s
JOIN sales.dbo.order_items oi
ON s.product_id = oi.product_id
JOIN sales.dbo.orders o
ON oi.order_id = o.order_id
WHERE o.order_status = 4
END;

EXEC sp_stockQuantity

--  Create a function that calculates line total: (quantity * list_price) - discount.

CREATE FUNCTION fn_Linetotal
(
@quantity INT,
@list_price DECIMAL(10,2),
@discount DECIMAL(10,2)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
      DECLARE @line_total DECIMAL (18,2);
      SET @line_total = (@quantity * @list_price) - @discount;
      RETURN @line_total;
END;

SELECT dbo.fn_LineTotal(5, 100.00, 20.00) AS LineTotal;

SELECT 
    oi.order_id,
    dbo.fn_LineTotal(oi.quantity, oi.list_price, oi.discount) AS LineTotal
FROM sales.dbo.order_items oi;


-- Write a function that returns the full name of a customer given customer_id.
use sales
ALTER FUNCTION fn_FullName
(
@customer_id INT
)
RETURNS NVARCHAR (200)
AS
BEGIN
    DECLARE @FULLNAME NVARCHAR(200)
    SELECT @FULLNAME = (first_name + ' ' + last_name) 
    FROM sales.dbo.customers 
    WHERE customer_id = @customer_id
    RETURN @FULLNAME;
END;

SELECT dbo.fn_FullName(4) 

SELECT 
    o.order_id,
    dbo.fn_FullName(o.customer_id) AS CustomerName
FROM sales.dbo.orders o;


--  Create a function that calculates discount percentage given list_price and discount.

ALTER FUNCTION fn_discount
(
@list_price DECIMAL (10,2),
@discount DECIMAL (10,2)
)

/*RETURNS TABLE 
AS
RETURN
      (
      SELECT
      @list_price * (1 - @discount) AS Amount,
     (@discount * 100) AS discpercent
      );*/

  AS RETURN DECIMAL (10,2)
  BEGIN
      DECLARE @vdiscount DECIMAL (10,2)
      SET @vdiscount = (@discount/@list_price) * 100
      RETURN (@vdiscount);

END

select dbo.fn_discount(599.99, 0.20)

ALTER FUNCTION dbo.fn_discount
(
    @list_price DECIMAL(10,2),
    @discount DECIMAL(10,2)
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        (@list_price - @discount) AS Amount,  -- final price after discount
        ((@discount / @list_price) * 100) AS discpercent  -- discount percentage
);
GO

-- Write a function that returns the number of orders placed by a given customer.
use sales;
CREATE FUNCTION fn_OrderByCustomer
(
@customer_ID INT
)
RETURNS TABLE
AS

RETURN
(
SELECT (c.first_name + ' ' + c.last_name) AS customerName, COUNT(o.order_id) AS NumberOfOrders
FROM sales.dbo.customers c
JOIN sales.dbo.orders o
ON c.customer_id = o.customer_id
WHERE c.customer_id = @customer_ID
GROUP BY c.first_name, c.last_name
)

SELECT * 
FROM fn_OrderByCustomer(1);

CREATE FUNCTION dbo.GetCustomerOrderCount (@CustomerID INT)
RETURNS INT
AS
BEGIN
    DECLARE @OrderCount INT;

    SELECT @OrderCount = COUNT(*)
    FROM sales.dbo.orders
    WHERE customer_id = @CustomerID;

    RETURN @OrderCount;
END;

SELECT dbo.GetCustomerOrderCount(1) AS OrderCount;


-- Build a function that returns the total stock of a product across all stores.
use production;

CREATE FUNCTION fn_TotalStock
(
@product_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @TotalStock INT;
    SELECT @TotalStock = SUM(quantity)
    FROM production.dbo.stocks 
    WHERE product_id = @product_id
RETURN @TotalStock
END;

SELECT dbo.fn_TotalStock(1) AS TotalStock;

-- Create a function that returns the average order value for a given customer.
use sales;

ALTER FUNCTION fn_AvgOrdValue
(
@customer_id INT
)
RETURNS DECIMAL (18,2)
AS
BEGIN
    DECLARE @AverageOrderValue DECIMAL (18,2)
    SELECT @AverageOrderValue = AVG(oi.list_price * oi.quantity * (1- oi.discount))
    FROM sales.dbo.order_items oi
    JOIN sales.dbo.orders o
    ON oi.order_id = o.order_id
    WHERE o.customer_id = @customer_id
    GROUP BY o.order_id
RETURN @AverageOrderValue
END;

SELECT dbo.fn_AvgOrdValue(1) AS AverageOrderValue

USE sales;
GO

ALTER FUNCTION fn_AvgOrdValue
(
    @customer_id INT
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @AverageOrderValue DECIMAL(18,2);

    ;WITH OrderTotals AS
    (
        SELECT 
            o.order_id,
            SUM(oi.list_price * oi.quantity * (1 - oi.discount)) AS OrderValue
        FROM sales.dbo.orders o
        JOIN sales.dbo.order_items oi
            ON o.order_id = oi.order_id
        WHERE o.customer_id = @customer_id
        GROUP BY o.order_id
    )
    SELECT @AverageOrderValue = AVG(OrderValue)
    FROM OrderTotals;
    RETURN @AverageOrderValue;
END;
GO

SELECT dbo.fn_AvgOrdValue(1) AS AverageOrderValue;

-- Write a function that returns the revenue generated by a given product.

CREATE FUNCTION fn_Revenue
(
@product_id INT 
)
RETURNS DECIMAL (18,2)
AS
BEGIN
    DECLARE @Revenue DECIMAL (18,2)
    SELECT @Revenue = SUM(list_price * quantity * (1-discount))
    FROM sales.dbo.order_items
    WHERE product_id = @product_id
RETURN @Revenue
END;

SELECT dbo.fn_Revenue(3) AS Revenue
    
-- Build a function that returns the number of staff in a given store
use sales;

CREATE FUNCTION fn_NumOfStaff
(
@store_id INT
)
RETURNS INT
AS
BEGIN
    DECLARE @StaffCount INT
    SELECT @StaffCount = COUNT(*)
    FROM sales.dbo.staffs
    WHERE store_id = @store_id
RETURN @StaffCount
END;

SELECT dbo.fn_NumOfStaff(2) AS StaffCount


-- Create a function that returns the total revenue for a given year.
use sales;

CREATE FUNCTION fn_YearlyRevenue
(
@year INT
)
RETURNS DECIMAL (18,2)
AS
BEGIN
    DECLARE @Revenue DECIMAL (18,2)
    SELECT @Revenue = SUM(oi.list_price * oi.quantity * (1-oi.discount))
    FROM sales.dbo.order_items oi
    JOIN sales.dbo.orders o
    ON oi.order_id = o.order_id
    WHERE YEAR(o.order_date) = @year
RETURN @Revenue
END;

SELECT dbo.fn_YearlyRevenue(2016) AS Revenue



-- Create a trigger that updates production.stocks when a new order item is inserted.
CREATE TRIGGER trg_UpdateStocks
ON sales.dbo.order_items
AFTER INSERT 
AS 
BEGIN
    SET NOCOUNT ON;
    UPDATE s
    SET s.quantity = s.quantity - oi.quantity
    FROM production.dbo.stocks s
    JOIN sales.dbo.order_items oi
    ON s.product_id = oi.product_id
END;

EXEC trg_UpdateStocks



-- Write a trigger that prevents deleting a customer if they have existing orders.
use sales;

CREATE TRIGGER trg_preventDelete
ON sales.dbo.customers
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS
    (
    SELECT 1
    FROM sales.dbo.orders o 
    JOIN deleted d
    ON o.customer_id = d.customer_id
    )
BEGIN
    RAISERROR('Cannot delete customer(s) with existing orders', 16,1)
    ROLLBACK TRANSACTION;
    RETURN;
END;

    DELETE c
    FROM sales.dbo.customers c
    JOIN deleted d
    ON c.customer_id = d.customer_id

END;


DELETE FROM sales.dbo.customers trg_preventDelete WHERE customer_id = 1;

-- Build a trigger that logs changes to sales.orders into an audit table.
DELIMITER $$

CREATE TRIGGER trg_prevent_insufficient_stock
BEFORE INSERT ON order_items
FOR EACH ROW
BEGIN
    DECLARE available_stock INT;

    -- Get current stock for the product being ordered
    SELECT quantity_in_stock
    INTO available_stock
    FROM products
    WHERE product_id = NEW.product_id;

    -- Check if requested quantity exceeds available stock
    IF NEW.quantity > available_stock THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient stock to fulfill order item';
    END IF;
END$$

DELIMITER ;


-- Calculate Net Sale for an Order Item
use sales;

CREATE FUNCTION fn_NetSale
(
@quantity INT,
@list_price DECIMAL(10,2),
@discount DECIMAL(10,2)
)
RETURNS DECIMAL (18,2)
AS 
BEGIN
    RETURN(@quantity * @list_price) - @discount;
END;


-- Write a function that returns the full name of a customer given customer_id.

CREATE FUNCTION fn_CustFullName (@customer_id INT)
RETURNS NVARCHAR (255)
AS 
BEGIN
    DECLARE @Fullname NVARCHAR(255);

    SELECT @Fullname = first_name + ' ' + last_name
    FROM sales.dbo.customers
    WHERE customer_id = @customer_id
    RETURN @Fullname;
END;

-- Create a function that returns the number of orders placed by a given customer.

CREATE FUNCTION Fn_OrderCount (@CustomerID INT)
RETURNS INT
AS
BEGIN
    DECLARE @Count INT;

    SELECT @Count = COUNT(*)
    FROM sales.dbo.orders
    WHERE customer_id = @CustomerID;
    RETURN @Count;
END;

-- Write a function that returns the average order total for a given customer.

CREATE FUNCTION Fn_AvgOrderValue (@CustomerID INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Avg DECIMAL(10,2);

    SELECT @Avg = AVG(order_total)
    FROM (
        SELECT SUM((oi.quantity * oi.list_price) - oi.discount) AS order_total
        FROM sales.dbo.orders o
        INNER JOIN sales.dbo.order_items oi ON o.order_id = oi.order_id
        WHERE o.customer_id = @CustomerID
        GROUP BY o.order_id
    ) AS totals;

    RETURN @Avg;
END;


-- Build a function that returns total stock for a product across all stores.
use production;

CREATE FUNCTION fn_TotalStock (@product_id INT)
RETURNS INT
AS 
BEGIN
    DECLARE @totalStock INT
    SELECT @totalStock = SUM(quantity)
    FROM production.dbo.stocks
    WHERE @product_id = product_id

    RETURN @totalStock;
END;

-- Create a function that returns total revenue generated by a given product.
CREATE FUNCTION fn_Revenue (@product_id INT)
RETURNS DECIMAL (10,2)
AS 
BEGIN
    DECLARE @Revenue DECIMAL (10,2)

    SELECT @Revenue = SUM((quantity * list_price) - discount)
    FROM sales.dbo.order_items
    WHERE @product_id = product_id

    RETURN @Revenue;
END;

-- Write a function that returns the last order date for a given customer.
use sales;

ALTER FUNCTION fn_LastOrderDate (@customer_id INT)
RETURNS DATE
AS
BEGIN
    DECLARE @lastDate DATE;
    
    SELECT @lastDate =  MAX(order_date)
    FROM sales.dbo.orders
    WHERE @customer_id = customer_id

RETURN @lastDate;
END;

SELECT dbo.fn_LastOrderDate (1) AS lastDate;

-- Another way
DECLARE @lastDate DATE
SET @lastDate = dbo.fn_LastOrderDate(1)
PRINT @lastDate;
 

 -- Create a function that returns the total number of distinct products purchased by a customer.

CREATE FUNCTION Fn_AIDistinctProducts (@CustomerID INT)
RETURNS INT
AS
BEGIN
    DECLARE @ProductCount INT;

    SELECT @ProductCount = COUNT(DISTINCT oi.product_id)
    FROM sales.dbo.orders o
    INNER JOIN sales.dbo.order_items oi ON o.order_id = oi.order_id
    WHERE o.customer_id = @CustomerID;

    RETURN @ProductCount;
END;

SELECT dbo.Fn_AIDistinctProducts (1) AS productCount;

-- Build a function that calculates the average discount applied across all orders for a given customer.
CREATE FUNCTION fn_avgDisc (@customer_id INT)
RETURNS DECIMAL (10,2)
AS
BEGIN
    DECLARE @AverageDiscount DECIMAL(10,2)

    SELECT @AverageDiscount = AVG(oi.discount)
    FROM sales.dbo.order_items oi
    JOIN sales.dbo.orders o
    ON oi.order_id = o.order_id

    RETURN @AverageDiscount;
END;

SELECT dbo.fn_avgDisc (1) AS AverageDiscount

-- Write a function that returns the most recent store where a customer placed an order.
CREATE FUNCTION fn_LastStore (@customer_id INT)
RETURNS NVARCHAR (255)
AS
BEGIN
    DECLARE @StoreName NVARCHAR(100)
    SELECT TOP 1 @StoreName = s.store_name
    FROM sales.dbo.stores s
    JOIN sales.dbo.orders o
    ON s.store_id = o.store_id
    ORDER BY o.order_date DESC

    RETURN @StoreName;
END;

SELECT dbo.fn_LastStore (1) AS StoreName

DECLARE @StoreName NVARCHAR(100)
SET @StoreName = dbo.fn_LastStore(1) 
PRINT @StoreName

--

