USE dc311;
SELECT COUNT(*) FROM service_requests;

SELECT serviceorderstatus, COUNT(*) as n, SUM(resolutiondate IS NULL) AS no_resolution_date FROM service_requests GROUP BY serviceorderstatus;

SELECT SUM(actual_days < 0) as neg_days, SUM(resolutiondate < adddate) as resolved_before_add, MIN(adddate) as first_record_request, MAX(adddate) as last_record_request FROM service_requests;

SELECT COUNT(*) as count_serv_requests, COUNT(actual_days) as count_act_days, COUNT(planned_days) as count_planned_days, COUNT(has_resolution_date) as count_res_date, 
COUNT(special_status) as count_spec_status, COUNT(overdue) as count_overdue, COUNT(service_label) as count_serv_label FROM service_requests;

SELECT * FROM service_requests WHERE planned_days IS NULL; # Servicerequestid 25-00389570 has no due date but has a resolution date.
SELECT * FROM service_requests WHERE overdue IS NULL; # Aligns with the same request id

-- Check for blank texts (alternative for NULL):
-- Should see 10 null wards, 2663 streetaddress, 99 zipcodes, 22803 service descriptions, and 93 organization acronym
SELECT SUM(ward = '') as blank_ward, SUM(streetaddress = '') as blank_address, SUM(zipcode = '') as blank_zip, SUM(servicetypecodedescription = '') as blank_service_type,
       SUM(organizationacronym = '') as blank_org, SUM(ward IS NULL) as null_ward
FROM service_requests;

-- Check for time misalignment between Python and SQL
SELECT COUNT(*) AS mismatched_days
FROM service_requests
WHERE resolutiondate IS NOT NULL
  AND ABS(actual_days - TIMESTAMPDIFF(SECOND, adddate, resolutiondate) / 86400) > 0.01; -- Notice 19233 dates are mismatched between Python and SQL

SELECT ROUND((actual_days - TIMESTAMPDIFF(SECOND, adddate, resolutiondate) / 86400) * 24, 2) AS diff_hours,
       COUNT(*) AS n
FROM service_requests
WHERE resolutiondate IS NOT NULL
  AND ABS(actual_days - TIMESTAMPDIFF(SECOND, adddate, resolutiondate) / 86400) > 0.01
GROUP BY diff_hours
ORDER BY n DESC;
-- All the time mismatches fall between -1 and +1 hour, meaning the difference is due to daylight saving time where -1 is when the request spanned 
-- across the March DST change +1 is for the November DST change. 