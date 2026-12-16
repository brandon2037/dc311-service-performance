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

-- Post BI: Severity using the median instead (days late are very skewed) and services with 50+ late closures. This is the
-- version used in the dashboard, see the Neighborhood Clean-Up check at the end of the file for why.
WITH late AS (SELECT service_label, actual_days - planned_days AS days_late,
                     ROW_NUMBER() OVER (PARTITION BY service_label ORDER BY actual_days - planned_days) AS rn,
                     COUNT(*) OVER (PARTITION BY service_label) AS ct FROM service_requests 
                     WHERE has_resolution_date = 1 AND overdue = 1)
SELECT service_label, MAX(ct) AS late_closed_ct, ROUND(AVG(days_late)) AS median_days_late FROM late
WHERE ct >= 50 AND rn IN (FLOOR((ct+1)/2), CEIL((ct+1)/2))
GROUP BY service_label ORDER BY median_days_late DESC LIMIT 10;
-- Notice Public Space Litter Can Removal (351 median days late) and Public Space Litter Can Repair (270 days late) are the most
-- severe. Additionally, the Litter Can Removal barely passes the threshold of 50<=.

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
SELECT organization_label, COUNT(organization_label) as org_label_count, ROUND(COUNT(organization_label) * 100 / SUM(COUNT(organization_label)) OVER(), 2) as prop_rate 
FROM service_requests GROUP BY organization_label ORDER BY prop_rate DESC;
-- DPW: 74.13%, DDOT: 13.97%, OUC 4.46%, DOH 3.91%, DMV 1.41%

-- 3. Which agencies resolve requests fastest/slowest?
SELECT organization_label, ROUND(AVG(actual_days),2) as actual_days, COUNT(organization_label) as org_label_count 
FROM service_requests GROUP BY organization_label ORDER BY actual_days DESC; 
-- DMOI has null value, worth investigating. Additionally, DC Water, OUC, Serve DC have 0 values, which means service requests are immediately closed. In terms of the standard for what constitutes "fastest", a 0 value doesn't
-- suggest the organization is "fastest."
-- FEMS (106.62 days) has the largest actual days taken from adddate to resolution date. Followed by DGS (82.7 days) and ORM (42.4 days).

-- Median days to close by agency (since SQL has no median function, I just took the middle rows after ranking through sorting)
WITH ranked AS (SELECT organization_label, actual_days, ROW_NUMBER() OVER (PARTITION BY organization_label ORDER BY actual_days) AS rn,
COUNT(actual_days) OVER (PARTITION BY organization_label) AS ct FROM service_requests WHERE actual_days IS NOT NULL)
SELECT organization_label, ROUND(AVG(actual_days),2) AS median_days
FROM ranked WHERE rn IN (FLOOR((ct+1)/2), CEIL((ct+1)/2))
GROUP BY organization_label ORDER BY median_days DESC;
-- Averages are pulled by a few long requests so median avoids this influence. For example, DDOT averages 32.8 days
-- to close but its median is 1.2 days. 

SELECT organization_label, COUNT(*) AS requests, SUM(overdue) AS overdue_ct, ROUND(AVG(overdue)*100,1) AS overdue_pct, SUM(has_resolution_date = 0 AND overdue = 1) AS open_past_due
FROM service_requests GROUP BY organization_label ORDER BY open_past_due DESC;
-- DDOT has the most open past due requests (1314), followed by DOH (538) and DPW (491), respectively.

-- 4. What percentage of total requests are overdue and which service is the main component of them?
SELECT SUM(overdue) as tot_overdue, COUNT(servicerequestid) as tot_request, ROUND(AVG(overdue) * 100, 2) as total_overdue_pct 
FROM service_requests;

SELECT service_label, COUNT(*) AS requests_ct, SUM(overdue) AS overdue_ct, ROUND(AVG(overdue)*100,2) AS overdue_rate_pct, 
ROUND(SUM(overdue)*100/SUM(SUM(overdue)) OVER (), 2) AS tot_overdue_pct
FROM service_requests GROUP BY service_label ORDER BY overdue_ct DESC; 
-- The Trash Collection - Missed (21.84%) and Recycling Collection - Missed (17.03%) represent the two biggest overdue service requests.

SELECT service_label, COUNT(service_label) as ct_serv_label, AVG(overdue) as avg_overdue 
FROM service_requests GROUP BY service_label ORDER BY avg_overdue DESC LIMIT 10;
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
ward_avg as (SELECT organization_label, service_label, ward, COUNT(ward) as ward_ct, AVG(overdue) as overdue_ag, 
ROW_NUMBER() OVER(PARTITION BY Ward ORDER BY AVG(overdue) DESC) as rn 
FROM res_times GROUP BY organization_label, service_label, Ward HAVING ward_ct >= 100)
SELECT organization_label, service_label, Ward, ward_ct, overdue_ag FROM ward_avg WHERE rn <= 5 ORDER BY Ward, overdue_ag DESC;
-- For Ward 1 - 7, the service with the highest overdue rate is Lost/Stolen Compost Bin from the DPW. 

SELECT organization_label, COUNT(*) AS blank_ward_ct
FROM service_requests WHERE ward = '' GROUP BY organization_label ORDER BY blank_ward_ct DESC;
-- The blank wards come from the DDOT (7) and DPW (3) organization. 

-- 6. How does request volume change by month?

-- Requests per day rather than monthly totals since the total days in each month varies (especially Feburary)
SELECT MONTH(adddate) as month_num, MONTHNAME(adddate) as month_name, COUNT(*) as requests,
       ROUND(COUNT(*) / COUNT(DISTINCT DATE(adddate))) as requests_per_day, 
       ROUND(AVG(overdue)*100,1) as overdue_pct
FROM service_requests GROUP BY month_num, month_name ORDER BY month_num;
-- Highest requests per day are concentrated in July (1454). 
-- The lowest pct_total is in December and more broadly the last two months of 2025 (November: 955 and December: 849).  
-- Overdue rate is heavily concentrated in January and points to a seasonal trend. 
-- There's an additional increase in the end of the year (Oct-Dec).

-- Top 5 in each summer month (Jun-Aug):
WITH monthly_cts as (SELECT organization_label, service_label, MONTH(adddate) as month_num, MONTHNAME(adddate) as month_name,
MONTHNAME(adddate) as month_name, COUNT(adddate) as total_ct FROM service_requests 
WHERE MONTH(adddate) IN (6,7,8) GROUP BY organization_label, service_label, month_num, month_name),
pct_services_month as (SELECT organization_label, service_label, month_num, month_name, total_ct, 
ROUND(total_ct * 100 / SUM(total_ct) OVER (PARTITION BY month_name), 2) as pct_rel_month, 
ROW_NUMBER() OVER (PARTITION BY month_name ORDER BY total_ct DESC) as rn FROM monthly_cts)
SELECT organizational_label, service_label, month_name, total_ct, pct_rel_month, rn FROM pct_services_month 
WHERE pct_rel_month > 1 AND rn <= 5 ORDER BY month_name DESC;

-- Checks: 
-- Check 1: Noticed all overdue Neighborhood Clean-Up requests closed in November, 2026 (end of collection),
-- which could be due to a batch clean up of old requests.
SELECT DATE_FORMAT(resolutiondate, '%Y-%m') as closed_month, COUNT(*) as late_closed, 
ROUND(AVG(actual_days - planned_days)) as avg_days_late
FROM service_requests
WHERE service_label = 'Neighborhood Clean-Up' AND has_resolution_date = 1 AND overdue = 1
GROUP BY closed_month ORDER BY closed_month;
-- Only 5 late requests, which all closed in Nov 2026. The 532 average depends on only 5 requests so it's not
-- a reliable measure to provide. As a result, severity uses median and 50 +< count request condition instead.alter

-- Check 2: January overdue spike
-- Is the 33% Jan spike because of the increase in requests that month?
SELECT MONTH(adddate) as month_num, MONTHNAME(adddate) as month_name,
       ROUND(COUNT(*) / COUNT(DISTINCT DATE(adddate))) as requests_per_day, ROUND(AVG(overdue)*100) as overdue_pct,
       ROUND(SUM(CASE WHEN service_label IN ('Trash Collection - Missed', 'Recycling Collection - Missed',
                                             'Bulk Collection', 'Scheduled Yard Waste') THEN overdue ELSE 0 END)
             * 100 / SUM(overdue)) as sanitation_share_of_overdue,
       ROUND(AVG(CASE WHEN service_label NOT IN ('Trash Collection - Missed', 'Recycling Collection - Missed',
                                                 'Bulk Collection', 'Scheduled Yard Waste') THEN overdue END)*100) as other_overdue_pct
FROM service_requests GROUP BY month_num, month_name ORDER BY month_num;

SELECT service_label, COUNT(*) as requests, SUM(overdue) as overdue_ct, ROUND(AVG(overdue)*100) as overdue_pct
FROM service_requests WHERE MONTH(adddate) = 1 GROUP BY service_label ORDER BY overdue_ct DESC LIMIT 10;
-- Jan's volume was normal on a per day request basis, so the spike isn't due to a demand increase.
-- Sanitation made up 71% of Jan's overdue requests.
-- Missed trash (79%), missed recycling (82%), and X-mas tree removal (78%) were mostly overdue in January. 
-- February also had a high overdue percent from other non-sanitation service requests, so it's not just sanitation
-- but other services as well. 

-- Check 3: Sensitivity, does excluding duplicate/transferred/canceled requests change the rate?
SELECT ROUND(AVG(overdue)*100,2) as overdue_pct_all, ROUND(AVG(CASE WHEN special_status = 0 THEN overdue END)*100,2) as overdue_pct_removal
FROM service_requests;
-- With all requests included, the overdue percent is 11.93%. When duplicate/transferred/canceled requests are
-- excluded, it only changes to 12.02%. Due to the negligible change, the requests are kept.