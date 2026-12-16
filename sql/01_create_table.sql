-- Created the dc311 database and an empty service_requests table that matches the columns in to make it easier to import the csv file.

CREATE DATABASE IF NOT EXISTS dc311;
USE dc311;

DROP TABLE IF EXISTS service_requests;

CREATE TABLE service_requests (
    servicerequestid VARCHAR(50) PRIMARY KEY,
    streetaddress TEXT,
    zipcode VARCHAR(10),
    servicecode VARCHAR(50),
    servicecodedescription TEXT,
    servicetypecodedescription TEXT,
    organizationacronym VARCHAR(50),
    adddate DATETIME,
    resolutiondate DATETIME,
    serviceduedate DATETIME,
    serviceorderstatus VARCHAR(50),
    priority VARCHAR(30),
    ward VARCHAR(20),
    latitude DOUBLE,
    longitude DOUBLE,
    actual_days DOUBLE,
    planned_days DOUBLE,
    has_resolution_date TINYINT,
    special_status TINYINT,
    overdue TINYINT NULL,
    organization_label VARCHAR(50),
    service_label TEXT
);