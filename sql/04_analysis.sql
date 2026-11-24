-- Main Questions --
-- 1. Which service receives the most requests?
-- 2. Which agencies resolve requests fastest/slowest?
-- 3. What percentage of total requests are overdue and which service is the main component of them?
-- 4. Do resolution times or overdue rates differ by Ward? 
-- 5. How does request volume change by month?

-- 1. Which service receives the most requests?
SELECT organization_label, service_label, COUNT(*) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY organization_label, service_label ORDER BY service_count DESC;
-- The majority of requests come from Bulk Collection, and top 4 include exclusively the DPW (Department of Public Works)

SELECT service_label, COUNT(service_label) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY service_label ORDER BY service_count DESC;

WITH service_count as (SELECT service_label, COUNT(service_label) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY service_label ORDER BY service_count DESC LIMIT 10)
SELECT SUM(prop_rate) as cum_rate FROM service_count;
-- First 10: 64.98%
-- First 15: 73.86% (+8.88% absolute)
-- First 20: 80.3% (6.44% absolute)

-- 1a. Share of Organization Requests
SELECT organization_label, COUNT(organization_label) as org_label_count, ROUND(COUNT(organization_label) * 100 / SUM(COUNT(organization_label)) OVER(), 2) as prop_rate FROM service_requests GROUP BY organization_label
	ORDER BY prop_rate DESC;
-- DPW: 74.13%, DDOT: 13.97%, OUC 4.46%, DOH 3.91%, DMV 1.41%

-- 2. Which agencies resolve requests fastest/slowest?
SELECT organization_label, ROUND(AVG(actual_days),2) as actual_days, COUNT(organization_label) as org_label_count FROM service_requests GROUP BY organization_label ORDER BY actual_days DESC; 
-- DMOI has null value, worth investigating
-- FEMS (106.62 days) has the largest actual days taken from adddate to resolution date. Followed by DGS (82.7 days) and ORM (42.4 days).

SELECT organization_label, COUNT(organization_label) as org_label_count, ROUND(AVG(actual_days - planned_days),2) as diff_bt_actual_and_planned FROM service_requests GROUP BY organization_label ORDER BY diff_bt_actual_and_planned DESC;
-- FEMS, n = 126, has the largest difference between the days it takes to complete a closed request and the planned days it states. 
-- Interestingly, all other organizations, on average, are good at finishing requests before planned day. 

SELECT organization_label, service_label, COUNT(organization_label) as org_label_count, ROUND(AVG(actual_days - planned_days),2) as diff_bt_actual_and_planned FROM service_requests 
GROUP BY organization_label, service_label ORDER BY diff_bt_actual_and_planned DESC;
-- Top 3 highest difference for services is Neighborhood Clean-Up, Public Space Litter Can Removal, and Bee Treatment and Inspection (DOH). 

-- 3. What percentage of total requests are overdue and which service is the main component of them?
SELECT service_label, COUNT(service_label) as ct_serv_label, AVG(overdue) as avg_overdue FROM service_requests GROUP BY service_label ORDER BY avg_overdue DESC;
-- Notice the majority of the top overdue rates is from low count services.

SELECT organization_label, service_label, COUNT(service_label) as ct_serv_label, AVG(overdue) as avg_overdue FROM service_requests GROUP BY organization_label, service_label HAVING ct_serv_label > 100 ORDER BY avg_overdue DESC;
-- After filtering out low count services, we notice DC Spray Parks, Bee Treatment and inspection, and DC Dog Park Maintenance (DGS) are the top 3 requests with highest overdue rates. 

-- 4. Do resolution times or overdue rates differ by Ward? 
SELECT has_resolution_date, COUNT(has_resolution_date) as res_count
FROM service_requests
GROUP BY has_resolution_date;

WITH res_times as (SELECT * FROM service_requests WHERE has_resolution_date = 1)
SELECT Ward, COUNT(Ward) as ward_ct, AVG(overdue) as overdue_ag FROM res_times GROUP BY Ward ORDER BY overdue_ag DESC;
-- Ward 3 has the highest overdue rates, alongside Ward 1. Ward 8 has the lowest overdue rates. 
-- *FOLLOW UP: Investigate Services within each Ward for Overdue rates

SELECT * FROM service_requests WHERE ward = '';
-- Majority of empty wards come from DPW and DDOT.

-- 5. How does request volume change by month?
SELECT DATE_FORMAT(adddate, '%Y-%m') AS serv_month, COUNT(adddate) AS total_count, ROUND(COUNT(adddate) * 100 / SUM(COUNT(adddate)) OVER (), 2) as pct_total
FROM service_requests
GROUP BY serv_month
ORDER BY serv_month;
-- Highest pct_total are concentrated in June-August (Highest in July). The lowest pct_total is in December and more broadly the last two months of 2025.  
-- *FOLLOW UP: LOOK AT SERVICE REQUESTS IN JUNE-AUGUST
