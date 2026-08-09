
/*-------------- amazon sales data ----------*/

create database amazon_data;
use sales;

select * from amazon_data;

----- count null values------
SELECT 
    COUNT(CASE WHEN order_id IS NULL THEN 1 END) AS order_id_nulls,
    COUNT(CASE WHEN order_date IS NULL THEN 1 END) AS order_date_nulls,
    COUNT(CASE WHEN ship_date IS NULL THEN 1 END) AS ship_date_nulls,
    COUNT(CASE WHEN delivery_date IS NULL THEN 1 END) AS delivery_date_nulls,
    COUNT(CASE WHEN order_status IS NULL THEN 1 END) AS order_status_nulls,
    COUNT(CASE WHEN customer_id IS NULL THEN 1 END) AS customer_id_nulls,
    COUNT(CASE WHEN customer_name IS NULL THEN 1 END) AS customer_name_nulls,
    COUNT(CASE WHEN country IS NULL THEN 1 END) AS country_nulls,
    COUNT(CASE WHEN state IS NULL THEN 1 END) AS state_nulls,
    COUNT(CASE WHEN city IS NULL THEN 1 END) AS city_nulls,
    COUNT(CASE WHEN product_id IS NULL THEN 1 END) AS product_id_nulls,
    COUNT(CASE WHEN product_name IS NULL THEN 1 END) AS product_name_nulls,
    COUNT(CASE WHEN category IS NULL THEN 1 END) AS category_nulls,
    COUNT(CASE WHEN sub_category IS NULL THEN 1 END) AS sub_category_nulls,
    COUNT(CASE WHEN brand IS NULL THEN 1 END) AS brand_nulls,
    COUNT(CASE WHEN quantity IS NULL THEN 1 END) AS quantity_nulls,
    COUNT(CASE WHEN unit_price IS NULL THEN 1 END) AS unit_price_nulls,
    COUNT(CASE WHEN discount IS NULL THEN 1 END) AS discount_nulls,
    COUNT(CASE WHEN shipping_cost IS NULL THEN 1 END) AS shipping_cost_nulls,
    COUNT(CASE WHEN total_sales IS NULL THEN 1 END) AS total_sales_nulls,
    COUNT(CASE WHEN payment_method IS NULL THEN 1 END) AS payment_method_nulls
FROM amazon_data;
select * from amazon_data;



/*What percentage of customers are repeat customers, and how many customers have made more than one purchase?*/

WITH customer_orders AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS total_orders
    FROM amazon_data
    GROUP BY customer_id
)

SELECT
    COUNT(CASE WHEN total_orders > 1 THEN 1 END) AS repeat_customers,
    COUNT(*) AS total_customers,
    ROUND(
        COUNT(CASE WHEN total_orders > 1 THEN 1 END) * 100.0
        / COUNT(*), 2
    ) AS repeat_customer_rate
FROM customer_orders;

/*Customer Loyalty & Revenue Contribution Analysis*/

/*Which customers contribute the most revenue, and how does their purchasing frequency compare with other customers?*/
    
/* key point: Segmentation Criteria
		     High Value Customer: Revenue > 200000
             Frequent Buyer: Orders ≥ 3
             order_idorder_idLow Value Customer: Revenue ≤ 200000 and Orders < 3 */

# solution:

WITH customer_summary AS (
    SELECT
        customer_name,
        ROUND(SUM(unit_price * quantity),2) AS revenue,
        COUNT(order_id) AS orders
        
	FROM amazon_data
    GROUP BY customer_name
),

customer_segment AS (
    SELECT *,
        CASE
            WHEN revenue > 200000 THEN 'High Value Customer'
            WHEN orders >= 3 THEN 'Frequent Buyer'
            ELSE 'Low Value Customer'
        END AS customer_segment
    FROM customer_summary
)

SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(SUM(revenue),2) AS total_revenue,
    ROUND(AVG(revenue),2) AS avg_revenue
    
FROM customer_segment
GROUP BY customer_segment;




/*Payment Method Performance Analysis*/


/*Which payment methods generate the highest revenue, how frequently are they used, and what is their contribution to overall business performance?*/

/* key point :
             Most profitable payment method
			 Most preferred payment method
             Highest customer spending method
			 Contribution to overall business performance */

# solution:

SELECT 
    payment_method,
	round(SUM(unit_price * quantity),2) AS revenue,
	COUNT(order_id) AS orders,
    round(SUM(unit_price * quantity) * 1.0 / COUNT(order_id),2) AS AOV,
	RANK() OVER (ORDER BY SUM(unit_price * quantity) DESC) AS revenue_rank,
	round(SUM(unit_price * quantity) * 100.0 /
	SUM(SUM(unit_price * quantity)) OVER (),2) AS revenue_percent
FROM amazon_data
GROUP BY payment_method
ORDER BY revenue DESC;


SHOW COLUMNS FROM amazon_data;

/* Brand Performance Analysis*/


/*“Which brands generate the highest total sales, how frequently are they purchased, what is their demand based on total units sold, 
what is their contribution to total sales, and how do they rank compared to other brands?”*/

/*key point:
           Brand-wise total sales and demand analysis
           Purchase frequency per brand
           Units sold per brand (demand)
           Revenue contribution percentage of each brand
           Ranking of brands based on total sales
           Identification of top-performing brands in the dataset*/
           
# solution:
WITH brand_summary AS (
    SELECT
        brand,
		round(SUM(total_sales),2) AS total_sales,
        SUM(quantity) AS demand,
        COUNT(DISTINCT order_id) AS total_orders
    FROM amazon_data
    GROUP BY brand
)

SELECT
    brand,
    total_sales,
    demand,
    total_orders,

    DENSE_RANK() OVER (ORDER BY total_sales DESC) AS sales_rank,
     ROUND(total_sales * 100.0 / SUM(total_sales) OVER(),2) AS sales_contribution_percent

FROM brand_summary
ORDER BY total_sales desc;


/*product based analysis*/


/*Analyze product performance by evaluating total sales and demand, and categorize products into performance segments (top, medium, low) to identify key business drivers.*/

/*key point :
               If revenue_rank ≤ 10 → Top Product
			   If revenue_rank between 11 and 50 → Medium Product
               If revenue_rank > 50 → Low Product*/

#solution:
WITH product_summary AS (
    SELECT
        product_id,
        product_name,
	   round(SUM(total_sales),2)AS revenue,
       SUM(quantity) AS demand
	FROM amazon_data
    GROUP BY product_id, product_name
),
ranked AS (SELECT *,DENSE_RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
    FROM product_summary )
    
SELECT
    product_id,
    product_name,
    revenue,
    demand,
    revenue_rank,

    CASE
        WHEN revenue_rank <= 10 THEN 'Top Product'
        WHEN revenue_rank <= 50 THEN 'Medium Product'
        ELSE 'Low Product'
    END AS product_segment
    
FROM ranked
ORDER BY revenue DESC;


/*category wise analysis*/

/*Which product categories perform best across different countries, states, and cities in terms of total sales, order volume, revenue contribution, and average order value?*/

# solution:
WITH category_analysis AS (
    SELECT
        category,
        country,
        state,
        city,
        round(COUNT(order_id),2)AS total_orders,
        SUM(total_sales) AS total_sales
    FROM amazon_data
    GROUP BY category, country, state, city
)

SELECT
    category,
    country,
    state,
    city,
    total_orders,
    total_sales,

    ROUND(total_sales * 100.0 /
        SUM(total_sales) OVER (), 2
    ) AS revenue_percentage,
     ROUND(total_sales / total_orders, 2)
     AS avg_order_value

FROM category_analysis
ORDER BY total_sales DESC;

/*Delivery Performance Analysis*/


# solution:
/*Analyze delivery performance using delivery_date and order_date.Find total orders per day, average delivery time, on-time vs late deliveries, on-time percentage, 
and identify whether deliveries are higher on weekdays or weekends.*/
        
        
	SELECT 
    delivery_date,

    COUNT(order_id) AS total_orders,
    AVG(DATEDIFF(delivery_date, order_date)) AS avg_delivery_days,
	
    SUM(CASE WHEN DATEDIFF(delivery_date, order_date) <= 3 THEN 1 ELSE 0 
    END) AS on_time_orders,

    SUM(CASE WHEN DATEDIFF(delivery_date, order_date) > 3 THEN 1 ELSE 0 
    END) AS late_orders,
    
    ROUND((SUM(CASE WHEN DATEDIFF(delivery_date, order_date) <= 3 THEN 1 ELSE 0 END)  
    / COUNT(order_id)) * 100, 2) AS on_time_percentage,

    CASE 
        WHEN DAYOFWEEK(delivery_date) IN (1,7) THEN 'Weekend'
        ELSE 'Weekday'
    END AS day_type

FROM amazon_data
GROUP BY delivery_date
ORDER BY delivery_date;


/*Category Prioritization Analysis*/

/* Which product categories should be prioritized based on revenue generation, customer demand, and order volume? */

# solution:
WITH category_summary AS (
    SELECT
        category,
        ROUND(SUM(total_sales),2) AS total_revenue,
        SUM(quantity) AS total_demand,
        COUNT(DISTINCT order_id) AS total_orders
    FROM amazon_data
    GROUP BY category
)

SELECT
    category,
    total_revenue,
    total_demand,
    total_orders,

    DENSE_RANK() OVER (ORDER BY total_revenue DESC,total_demand DESC,
                 total_orders DESC) AS priority_rank,

    CASE
        WHEN DENSE_RANK() OVER (ORDER BY total_revenue DESC,total_demand DESC,
                     total_orders DESC) <= 3 THEN 'High Priority'

        WHEN DENSE_RANK() OVER (ORDER BY total_revenue DESC,total_demand DESC,
                     total_orders DESC) <= 6 THEN 'Medium Priority'
          ELSE 'Low Priority'
    END AS priority_category

FROM category_summary
ORDER BY priority_rank;



/*Revenue Trend & Growth Analysis*/

/*How has revenue changed over time, and what is the month-over-month growth trend?*/

# solution:
WITH monthly AS (
    SELECT
        MONTH(order_date) AS month,
        category,
        ROUND(SUM(total_sales),2) AS revenue
    FROM amazon_data
    GROUP BY MONTH(order_date), category
)

SELECT
    month,
    category,
    revenue,
    LAG(revenue) OVER (PARTITION BY category ORDER BY month) AS prev_revenue,
    ROUND(
        ((revenue - LAG(revenue) OVER (PARTITION BY category ORDER BY month))
            / LAG(revenue) OVER (PARTITION BY category ORDER BY month)) * 100, 2) AS mom_growth
FROM monthly;


 /*Demand & Inventory Planning Analysis*/
 

/*Which states show the highest demand for each product sub-category, and where should inventory be prioritized to avoid stock shortages?*/

# solution:
WITH demand_cte AS (
    SELECT
        state,
        sub_category,
        SUM(quantity) AS total_units_sold,
        RANK() OVER(
            PARTITION BY sub_category
            ORDER BY SUM(quantity) DESC
        ) AS demand_rank
    FROM amazon_data
    GROUP BY state, sub_category
)

SELECT *
FROM demand_cte
WHERE demand_rank <= 3;


/* Discount Effectiveness Analysis*/

/*Evaluate the effectiveness of discount strategies across product categories by analyzing their impact on revenue generation, customer demand, order frequency, 
and overall business performance.*/

# solution:
SELECT
    category,
    
    ROUND(AVG(discount),2) AS avg_discount,
    
    ROUND(SUM(total_sales),2) AS total_revenue,
    
    SUM(quantity) AS total_demand,
    
    COUNT(DISTINCT order_id) AS total_orders,
    
    ROUND(SUM(total_sales) * 100.0 / SUM(SUM(total_sales)) OVER (), 2) AS revenue_contribution_percent,
    
    DENSE_RANK() OVER (ORDER BY SUM(total_sales) DESC) AS revenue_rank

FROM amazon_data
GROUP BY category
ORDER BY total_revenue DESC;


/*Customer Revenue Contribution & Ranking Analysis*/


/*Who are the top revenue-generating customers, and how much do they contribute to the overall business revenue?*/

# solution:
SELECT
    customer_id,
    customer_name,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_units_purchased,
    ROUND(SUM(total_sales),2) AS total_revenue,

    ROUND(
        SUM(total_sales) * 100.0 /
        SUM(SUM(total_sales)) OVER (),
        2
    ) AS revenue_contribution_percent,

    DENSE_RANK() OVER (
        ORDER BY SUM(total_sales) DESC
    ) AS revenue_rank

FROM amazon_data
GROUP BY customer_id, customer_name
ORDER BY total_revenue DESC
limit 3; 


# conclusion:

  /* 1.  46.21% of customers were repeat customers.
     2.  Megan Johnson was the highest revenue-generating customer.
	 3.  Johnson and Sons was the top-performing brand.
     4.  Electronics was the highest revenue-generating category.
     5.  Arizona showed the highest product demand.
	 6.	 Lake Michael generated the highest sales revenue among all cities.
     7.  Cash on Delivery (COD) was the highest revenue-generating payment method.
     8.  Revenue was concentrated among a limited number of customers, brands, and categories.
	 9.	 High-demand states and cities require priority inventory allocation.
