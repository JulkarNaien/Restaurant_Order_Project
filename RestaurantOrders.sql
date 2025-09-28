------------------------------------------------------------
--                 DATA PREPARATION
------------------------------------------------------------

-- Preview the dataset
SELECT * 
FROM dbo.restaurant_orders;

-- Check for NULL values
SELECT * 
FROM dbo.restaurant_orders
WHERE Order_ID IS NULL
   OR Customer_Name IS NULL
   OR Food_Item IS NULL
   OR Category IS NULL 
   OR Quantity IS NULL 
   OR Price IS NULL 
   OR Payment_Method IS NULL
   OR Order_Time IS NULL;

-- Check for zero values in Quantity or Price
SELECT * 
FROM dbo.restaurant_orders
WHERE Quantity = 0
   OR Price = 0;


------------------------------------------------------------
--                 DATA ANALYSIS
------------------------------------------------------------

-------------------
-- BASIC CHECKS
-------------------
-- 1. How many orders did we get in total?
SELECT COUNT(*) AS Total_Orders
FROM dbo.restaurant_orders;

-- 2. What’s our total revenue so far?
SELECT ROUND(SUM(Quantity * Price), 2) AS Total_Revenue
FROM dbo.restaurant_orders;

-- 3. How many unique customers have ordered from us?
SELECT COUNT(DISTINCT Customer_Name) AS Unique_Customers
FROM dbo.restaurant_orders;

-- 4. Which food item do we sell the most?
SELECT TOP 1
       Food_Item,
       SUM(Quantity) AS Total_Sold
FROM dbo.restaurant_orders
GROUP BY Food_Item
ORDER BY Total_Sold DESC;

-- 5. What’s the most popular category overall?
SELECT TOP 1
       Category,
       SUM(Quantity) AS Total_Sold
FROM dbo.restaurant_orders
GROUP BY Category
ORDER BY Total_Sold DESC;

-- 6. Which payment method do customers use the most?
SELECT TOP 1
       Payment_Method,
       COUNT(Payment_Method) AS PM_Used
FROM dbo.restaurant_orders
GROUP BY Payment_Method
ORDER BY PM_Used DESC;

-- 7. At what time of day do we get the highest orders? (Morning, Afternoon, Evening, Night)
SELECT TOP 1
       CASE 
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 5 AND 11 THEN 'Morning'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 18 AND 20 THEN 'Evening'
            ELSE 'Night'
       END AS TimeOfDay,
       COUNT(Order_ID) AS Total_Sold
FROM dbo.restaurant_orders
GROUP BY CASE 
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 5 AND 11 THEN 'Morning'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 18 AND 20 THEN 'Evening'
            ELSE 'Night'
         END
ORDER BY Total_Sold DESC;

-- 8. Who is our top customer by total spending?
SELECT TOP 1
       Customer_Name,
       ROUND(SUM(Quantity * Price), 2) AS Total_Spending
FROM dbo.restaurant_orders
GROUP BY Customer_Name
ORDER BY Total_Spending DESC;


------------------------------------------------------------
-- BUSINESS INSIGHTS
------------------------------------------------------------

-- 9. What’s our average order value?
SELECT ROUND(AVG(Quantity * Price), 2) AS Average_Order_Value
FROM dbo.restaurant_orders;

-- 10. What’s the average quantity per order?
SELECT ROUND(AVG(Quantity), 2) AS Average_Quantity
FROM dbo.restaurant_orders;

-- 11. How many of our customers come back and order more than once?
SELECT COUNT(*) AS Repeat_Customers
FROM (
        SELECT Customer_Name, COUNT(*) AS Total_Orders
        FROM dbo.restaurant_orders
        GROUP BY Customer_Name
        HAVING COUNT(*) > 1
     ) t;

-- 12. Which food item brings in the highest revenue?
SELECT TOP 1
       Food_Item,
       ROUND(SUM(Quantity * Price), 2) AS Revenue
FROM dbo.restaurant_orders
GROUP BY Food_Item
ORDER BY Revenue DESC;

-- 13. How are sales split between cash, card, and online payments?
SELECT Payment_Method,
       ROUND(SUM(Quantity * Price), 2) AS Sales
FROM dbo.restaurant_orders
GROUP BY Payment_Method
ORDER BY Sales DESC;

-- 14. On which day of the week do we get the most sales?
SELECT TOP 1 
       DATENAME(WEEKDAY, Order_Time) AS Weekday,
       ROUND(SUM(Quantity * Price), 2) AS Revenue
FROM dbo.restaurant_orders
GROUP BY DATENAME(WEEKDAY, Order_Time)
ORDER BY Revenue DESC;

-- 15. During which hour do we see peak sales?
SELECT TOP 1
       DATEPART(HOUR, Order_Time) AS Hour,
       ROUND(SUM(Quantity * Price), 2) AS Sales
FROM dbo.restaurant_orders
GROUP BY DATEPART(HOUR, Order_Time)
ORDER BY Sales DESC;

-- 16. Among our regular customers, which category do they prefer the most?
SELECT TOP 1
       Category,
       COUNT(Category) AS CategoryOrders
FROM (
        SELECT *,
               COUNT(Customer_Name) OVER(PARTITION BY Customer_Name) AS RepeatCustomer
        FROM dbo.restaurant_orders
     ) t
WHERE RepeatCustomer > 1
GROUP BY Category
ORDER BY CategoryOrders DESC;

-- 17. Which order had the highest bill value?
SELECT TOP 1
       Order_ID,
       ROUND(SUM(Quantity * Price), 2) AS Revenue
FROM dbo.restaurant_orders
GROUP BY Order_ID
ORDER BY Revenue DESC;


------------------------------------------------------------
-- STRATEGIC INSIGHTS
------------------------------------------------------------

-- 18. What percentage of revenue comes from our top 10 customers?
WITH CustomerRevenue AS (
     SELECT Customer_Name,
            SUM(Quantity * Price) AS Revenue
     FROM dbo.restaurant_orders
     GROUP BY Customer_Name
)
SELECT ROUND(SUM(Revenue) / (SELECT SUM(Quantity * Price) FROM dbo.restaurant_orders) * 100, 2) AS Percentage
FROM (
        SELECT TOP 10 Customer_Name, Revenue
        FROM CustomerRevenue
        ORDER BY Revenue DESC
     ) t;

-- 19. Do we know which food items are usually ordered together?
SELECT a.Food_Item AS Item1, 
       b.Food_Item AS Item2, 
       COUNT(*) AS Times_Ordered_Together
FROM dbo.restaurant_orders a
JOIN dbo.restaurant_orders b
     ON a.Order_ID = b.Order_ID 
    AND a.Food_Item < b.Food_Item
GROUP BY a.Food_Item, b.Food_Item
ORDER BY Times_Ordered_Together DESC;

-- 20. Who are our frequent visitors but low spenders?
WITH CustomerStats AS (
     SELECT Customer_Name,
            COUNT(DISTINCT Order_ID) AS Order_Count,
            SUM(Quantity * Price) AS Total_Spent
     FROM dbo.restaurant_orders
     GROUP BY Customer_Name
)
SELECT Customer_Name, Order_Count, Total_Spent
FROM CustomerStats
WHERE Order_Count > 3
  AND Total_Spent < (SELECT AVG(Total_Spent) FROM CustomerStats)
ORDER BY Order_Count DESC;

-- 21. Who are our top loyal high-value customers?
WITH CustomerStats AS (
     SELECT Customer_Name,
            COUNT(DISTINCT Order_ID) AS Order_Count,
            SUM(Quantity * Price) AS Total_Spent
     FROM dbo.restaurant_orders
     GROUP BY Customer_Name
)
SELECT Customer_Name, Order_Count, Total_Spent
FROM CustomerStats
WHERE Order_Count > 1
  AND Total_Spent > (SELECT AVG(Total_Spent) FROM CustomerStats)
ORDER BY Total_Spent DESC;

-- 22. How has our revenue been trending week by week or month by month?
-- Weekly trend
SELECT DATEPART(YEAR, Order_Time) AS Year, 
       DATEPART(WEEK, Order_Time) AS Week,
       SUM(Quantity * Price) AS Weekly_Revenue
FROM dbo.restaurant_orders
GROUP BY DATEPART(YEAR, Order_Time), DATEPART(WEEK, Order_Time)
ORDER BY Year, Week;

-- Monthly trend
SELECT DATEPART(YEAR, Order_Time) AS Year, 
       DATEPART(MONTH, Order_Time) AS Month,
       SUM(Quantity * Price) AS Monthly_Revenue
FROM dbo.restaurant_orders
GROUP BY DATEPART(YEAR, Order_Time), DATEPART(MONTH, Order_Time)
ORDER BY Year, Month;

-- 23. Do customers prefer different food categories at different times of day?
SELECT CASE 
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 6 AND 11 THEN 'Morning'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 18 AND 20 THEN 'Evening'
            ELSE 'Night'
       END AS TimeOfDay,
       Category,
       SUM(Quantity) AS Total_Ordered
FROM dbo.restaurant_orders
GROUP BY CASE 
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 6 AND 11 THEN 'Morning'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN DATEPART(HOUR, Order_Time) BETWEEN 18 AND 20 THEN 'Evening'
            ELSE 'Night'
         END,
         Category
ORDER BY TimeOfDay, Total_Ordered DESC;

-- 24. Do high-spending customers prefer a specific payment method?
WITH CustomerSpending AS (
     SELECT Customer_Name, 
            SUM(Quantity * Price) AS Total_Spent,
            MAX(Payment_Method) AS Preferred_Payment
     FROM dbo.restaurant_orders
     GROUP BY Customer_Name
)
SELECT Preferred_Payment, 
       COUNT(*) AS High_Spender_Count
FROM CustomerSpending
WHERE Total_Spent > (SELECT AVG(Total_Spent) FROM CustomerSpending)
GROUP BY Preferred_Payment
ORDER BY High_Spender_Count DESC;

-- 25. Can we classify customers into groups (low, medium, high spenders)?
WITH CustomerSpending AS (
     SELECT Customer_Name, 
            SUM(Quantity * Price) AS Total_Spent
     FROM dbo.restaurant_orders
     GROUP BY Customer_Name
)
SELECT Customer_Name,
       Total_Spent,
       CASE 
            WHEN Total_Spent < 5 THEN 'Low Spender'
            WHEN Total_Spent BETWEEN 6 AND 40 THEN 'Medium Spender'
            ELSE 'High Spender'
       END AS Customer_Segment
FROM CustomerSpending
ORDER BY Total_Spent DESC;