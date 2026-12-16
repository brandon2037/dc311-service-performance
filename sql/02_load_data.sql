USE dc311;
TRUNCATE TABLE service_requests;

LOAD DATA LOCAL INFILE "C:/python_study/dc_311_project/data/processed/dc311_cleaned.csv"
INTO TABLE service_requests
FIELDS TERMINATED BY ","
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY ''
LINES TERMINATED BY "\r\n"
IGNORE 1 LINES
(servicerequestid, streetaddress, zipcode, servicecode,
 servicecodedescription, servicetypecodedescription, organizationacronym,
 @adddate, @resolutiondate, @serviceduedate, serviceorderstatus, priority,
 @ward, @latitude, @longitude, @actual_days, @planned_days, @has_res,
 @special, @overdue, organization_label, service_label)
SET adddate = NULLIF(@adddate, ''),
    resolutiondate = NULLIF(@resolutiondate, ''),
    serviceduedate = NULLIF(@serviceduedate, ''),
    ward = NULLIF(@ward = ''),
    latitude = NULLIF(@latitude, ''),
    longitude = NULLIF(@longitude, ''),
    actual_days = NULLIF(@actual_days, ''),
    planned_days = NULLIF(@planned_days, ''),
    has_resolution_date = NULLIF(@has_res, ''),
    special_status = NULLIF(@special, ''),
    overdue = NULLIF(@overdue, '');
