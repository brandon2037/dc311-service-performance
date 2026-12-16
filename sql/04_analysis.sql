-- Main Questions --
-- 1. Which services have the greatest delays or overdue backlogs?
-- 2. Which service receives the most requests?
-- 3. Which agencies resolve requests fastest/slowest?
-- 4. What percentage of total requests are overdue and which service is the main component of them?
-- 5. Do resolution times or overdue rates differ by Ward? 
-- 6. How does request volume change by month?

-- 1. Which services have the greatest delays or overdue backlogs?
-- Open requests already past due, by service
SELECT service_label, organization_label, COUNT(*) AS open_past_due FROM service_requests WHERE has_resolution_date = 0 AND overdue = 1
GROUP BY service_label, organization_label ORDER BY open_past_due DESC LIMIT 10;
-- 536 open past due requests from Sidewalk Repair and Bee Treatment and Inspection (DOH)

-- Severity: how late are late closed requests?
SELECT service_label, COUNT(*) AS late_closed_ct, ROUND(AVG(actual_days - planned_days),1) AS avg_days_late
FROM service_requests WHERE has_resolution_date = 1 AND overdue = 1
GROUP BY service_label HAVING late_closed_ct >= 100 ORDER BY avg_days_late DESC LIMIT 10;

-- Sensitivity: does excluding duplicate/transferred/canceled change the rate?
SELECT ROUND(AVG(overdue)*100,2) AS overdue_pct_all, ROUND(AVG(CASE WHEN special_status = 0 THEN overdue END)*100,2) AS overdue_pct_excl_special FROM service_requests;
-- 11.93% overdue percent with the inclusion of duplicate/transferred/canceled requests and 12.02% when they are excluded.

-- 2. Which service receives the most requests?
SELECT organization_label, service_label, COUNT(*) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY organization_label, service_label ORDER BY service_count DESC;
-- The largest share of requests come from Bulk Collection (15.3%), and top 4 include exclusively the DPW (Department of Public Works)

SELECT service_label, COUNT(service_label) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY service_label ORDER BY service_count DESC;

WITH service_count as (SELECT service_label, COUNT(service_label) as service_count, ROUND(COUNT(*) * 100 / SUM(COUNT(*)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY service_label ORDER BY service_count DESC LIMIT 15)
SELECT SUM(prop_rate) as cum_rate FROM service_count;
-- First 10: 64.98%
-- First 15: 73.86% (+8.88% absolute)
-- First 20: 80.3% (6.44% absolute)

-- 2a. Share of Organization Requests
SELECT organization_label, COUNT(organization_label) as org_label_count, ROUND(COUNT(organization_label) * 100 / SUM(COUNT(organization_label)) OVER(), 2) as prop_rate FROM service_requests GROUP BY organization_label
	ORDER BY prop_rate DESC;
-- DPW: 74.13%, DDOT: 13.97%, OUC 4.46%, DOH 3.91%, DMV 1.41%

-- 3. Which agencies resolve requests fastest/slowest?
SELECT organization_label, ROUND(AVG(actual_days),2) as actual_days, COUNT(organization_label) as org_label_count FROM service_requests GROUP BY organization_label ORDER BY actual_days DESC; 
-- DMOI has null value, worth investigating. Additionally, DC Water, OUC, Serve DC have 0 values, which means service requests are immediately closed. In terms of the standard for what constitutes "fastest", a 0 value doesn't
-- suggest the organization is "fastest."
-- FEMS (106.62 days) has the largest actual days taken from adddate to resolution date. Followed by DGS (82.7 days) and ORM (42.4 days).

WITH ranked AS (SELECT organization_label, actual_days, ROW_NUMBER() OVER (PARTITION BY organization_label ORDER BY actual_days) AS rn,
COUNT(actual_days) OVER (PARTITION BY organization_label) AS ct FROM service_requests WHERE actual_days IS NOT NULL)
SELECT organization_label, ROUND(AVG(actual_days),2) AS median_days
FROM ranked WHERE rn IN (FLOOR((ct+1)/2), CEIL((ct+1)/2))
GROUP BY organization_label ORDER BY median_days DESC;

SELECT organization_label, COUNT(*) AS requests, SUM(overdue) AS overdue_ct, ROUND(AVG(overdue)*100,1) AS overdue_pct, SUM(has_resolution_date = 0 AND overdue = 1) AS open_past_due
FROM service_requests GROUP BY organization_label ORDER BY open_past_due DESC;

-- 4. What percentage of total requests are overdue and which service is the main component of them?
SELECT SUM(overdue) as tot_overdue, COUNT(servicerequestid) as tot_request, ROUND(AVG(overdue) * 100, 2) as total_overdue_pct FROM service_requests;

SELECT service_label, COUNT(*) AS requests_ct, SUM(overdue) AS overdue_ct, ROUND(AVG(overdue)*100,2) AS overdue_rate_pct, ROUND(SUM(overdue)*100/SUM(SUM(overdue)) OVER (), 2) AS tot_overdue_pct
FROM service_requests GROUP BY service_label ORDER BY overdue_ct DESC; 
-- The Trash Collection - Missed (21.84%) and Recycling Collection - Missed (17.03%) represent the two biggest overdue service requests.

SELECT service_label, COUNT(service_label) as ct_serv_label, AVG(overdue) as avg_overdue FROM service_requests GROUP BY service_label ORDER BY avg_overdue DESC LIMIT 10;
-- Notice that most of the top overdue rates is from low count services (low volume, not reliable). 

SELECT organization_label, service_label, COUNT(service_label) as ct_serv_label, AVG(overdue) as avg_overdue FROM service_requests GROUP BY organization_label, service_label 
HAVING ct_serv_label >= 100 ORDER BY avg_overdue DESC;
-- After filtering out low count services, we notice DC Spray Parks, Bee Treatment and inspection, and DC Dog Park Maintenance (DGS) are the top 3 requests with highest overdue rates. 

-- 5. Do resolution times or overdue rates differ by Ward? 
SELECT has_resolution_date, COUNT(has_resolution_date) as res_count
FROM service_requests
GROUP BY has_resolution_date;

SELECT ward, COUNT(*) AS closed_ct, ROUND(AVG(overdue)*100,1) AS overdue_pct, ROUND(AVG(actual_days),1) AS avg_days
FROM service_requests WHERE has_resolution_date = 1 AND ward != ''
GROUP BY ward ORDER BY overdue_pct DESC;
-- Ward 3 has the highest overdue rates, alongside Ward 1. Ward 8 has the lowest overdue rates. 

WITH res_times as (SELECT * FROM service_requests WHERE has_resolution_date = 1 AND ward != ''),
ward_avg as (SELECT organization_label, service_label, Ward, COUNT(Ward) as ward_ct, AVG(overdue) as overdue_ag, ROW_NUMBER() OVER(PARTITION BY Ward ORDER BY AVG(overdue) DESC) as rn 
FROM res_times GROUP BY organization_label, service_label, Ward HAVING ward_ct >= 100)
SELECT organization_label, service_label, Ward, ward_ct, overdue_ag FROM ward_avg WHERE rn <= 5 ORDER BY Ward, overdue_ag DESC;
-- For Ward 1 - 7, the service with the highest overdue rate is Lost/Stolen Compost Bin from the DPW. 

SELECT organization_label, COUNT(*) AS blank_ward_ct
FROM service_requests WHERE ward = '' GROUP BY organization_label ORDER BY blank_ward_ct DESC;
-- The blank wards coem from the DDOT (7) and DPW (3) organization. 

-- 6. How does request volume change by month?
SELECT DATE_FORMAT(adddate, '%Y-%m') AS serv_month, COUNT(*) AS requests, ROUND(COUNT(*) / COUNT(DISTINCT DATE(adddate)), 0) AS requests_per_day
FROM service_requests GROUP BY serv_month ORDER BY serv_month;
-- Highest requests per day are concentrated in July (1454). The lowest pct_total is in December and more broadly the last two months of 2025 (November: 955 and December: 849).  

-- Top 5 in each month:
WITH monthly_cts as (SELECT organization_label, service_label, MONTHNAME(adddate) as month_name, COUNT(adddate) as total_ct FROM service_requests 
WHERE MONTH(adddate) IN (6,7,8) GROUP BY organization_label, service_label, month_name),
pct_services_month as (SELECT organization_label, service_label, month_name, total_ct, 
ROUND(total_ct * 100 / SUM(total_ct) OVER (PARTITION BY month_name), 2) as pct_rel_month, ROW_NUMBER() OVER (PARTITION BY month_name ORDER BY total_ct DESC) as rn FROM monthly_cts)
SELECT * FROM pct_services_month WHERE pct_rel_month > 1 AND rn <= 5 ORDER BY month_name DESC;
-- * Change serv_month to a more readible Monthly column character (i.e., June, July, August)

-- Noticed all overdue Neighborhood Clean-Up requests closed in November, 2026 (end of collection)
SELECT DATE_FORMAT(resolutiondate, '%Y-%m') as closed_month, COUNT(*) as late_closed
FROM service_requests
WHERE service_label = 'Neighborhood Clean-Up' AND has_resolution_date = 1 AND overdue = 1
GROUP BY closed_month ORDER BY closed_month;