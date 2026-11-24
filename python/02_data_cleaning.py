# -*- coding: utf-8 -*-
"""
Created on Fri Nov 20 23:21:24 2026

@author: brand
"""

import pandas as pd
from pathlib import Path
# %%
pd.set_option('display.max_rows', None)
# %%
project_directory = Path(__file__).resolve().parent.parent
csv_path = project_directory / "data" / "raw" / "All_Service_Requests_-_2025.csv"
df = pd.read_csv(csv_path, low_memory=False)

dc311 = df.copy()
# %%
""" Removing columns that have a) empty values across rows and b) columns that don't serve a purpose for the current project"""
dc311 = dc311.dropna(axis=1, how="all").drop(columns=["X","Y","CITY","STATE","SERVICEORDERDATE","SERVICECALLCOUNT","GLOBALID","OBJECTID",
                                                      "XCOORD","YCOORD","DETAILS","MARADDRESSREPOSITORYID"])

date_columns = ["ADDDATE", "RESOLUTIONDATE", "SERVICEDUEDATE"]

# Coverting UTC timestamps to American/New_York EST
for time in date_columns:
    missing_before = dc311[time].isna().sum()
    dc311[time] = pd.to_datetime(dc311[time], errors="coerce", utc = True).dt.tz_convert("America/New_York")
    print(time, "missing before/after:", missing_before, dc311[time].isna().sum())
    
# %%
# There are two unique values in SERVICEORDERSTATUS that should be one: In-Progress and In Progress
dc311["SERVICEORDERSTATUS"]=dc311["SERVICEORDERSTATUS"].replace("In Progress", "In-Progress")
assert "In Progress" not in dc311["SERVICEORDERSTATUS"].unique()

# %%
 
dc311["actual_days"] = (dc311["RESOLUTIONDATE"] - dc311["ADDDATE"]).dt.total_seconds() / 86400
dc311["planned_days"] = (dc311["SERVICEDUEDATE"] - dc311["ADDDATE"]).dt.total_seconds() / 86400

# %%

# Setting up Flag Columns
# 1. T/F if request has resolution date
dc311["has_resolution_date"] = dc311["RESOLUTIONDATE"].notna()

# 2. T/F if request is duplicate/transferred/canceled
dc311["special_status"] = dc311["SERVICEORDERSTATUS"].str.contains("Duplicate|Transferred|Canceled")

# %%

set_value = dc311["RESOLUTIONDATE"].max()
end_date = dc311["RESOLUTIONDATE"].fillna(set_value)
dc311["OVERDUE"] = (end_date > dc311["SERVICEDUEDATE"]).astype("boolean")
dc311.loc[dc311["SERVICEDUEDATE"].isna(), "OVERDUE"] = pd.NA

# %%
""" Looking into the values in SERVICECODEDESCRIPTION, there are values that are Test or Sample SR that aren't associated
with an actual service, so they are removed """

test_samp_desc = dc311.loc[dc311["SERVICECODEDESCRIPTION"].isin(["Test", "Sample SR"]),["SERVICECODEDESCRIPTION",
                                                                                           "SERVICETYPECODEDESCRIPTION","ORGANIZATIONACRONYM"]]
print(test_samp_desc)

dc311 = dc311.drop(test_samp_desc.index)
print("Number of rows with Test or Sample SR in Code Description: ", len(test_samp_desc))
# %%
# Check Organization Acronym
""" Noticed each missing value in ORGANIZATIONACRONYM is associated with a SERVICECODEDESCRIPTION "OCTFME - Down Cable Wires". To avoid these rows
dropping out of group counts, I will replace the NaN in ORGANIZATIONACRONYM with "Unknown". """

print(dc311.loc[dc311["ORGANIZATIONACRONYM"].isna(),["SERVICECODEDESCRIPTION","SERVICETYPECODEDESCRIPTION"]])
dc311["organization_label"] = dc311["ORGANIZATIONACRONYM"].fillna("Unknown")
assert dc311["organization_label"].notna().all()
# %%

# Check if each Service Code has a Unique Service Code Description
desc_per_code = dc311.groupby("SERVICECODE")["SERVICECODEDESCRIPTION"].nunique()

# Service Codes with multiple descriptions
multi_desc_code = desc_per_code[desc_per_code > 1].index
print(len(multi_desc_code))
print(dc311.loc[dc311["SERVICECODE"].isin(multi_desc_code), ["SERVICECODE", "SERVICECODEDESCRIPTION"]].value_counts().sort_index())
# Resolving issue by using the most frequent description for each service code
dc311["SERVICECODEDESCRIPTION"] = dc311["SERVICECODEDESCRIPTION"].str.replace(r"\s+", " ", regex=True).str.strip()
label_per_code = dc311.groupby("SERVICECODE")["SERVICECODEDESCRIPTION"].agg(lambda sc: sc.mode()[0])
dc311["service_label"] = dc311["SERVICECODE"].map(label_per_code)

assert dc311.groupby("SERVICECODE")["service_label"].nunique().max() == 1
# %%
# Current Assertions to check if output is expected
assert len(dc311) == len(df) - len(test_samp_desc)
assert dc311["SERVICEREQUESTID"].is_unique
assert dc311.loc[dc311["SERVICEORDERSTATUS"].str.startswith("Closed"),"RESOLUTIONDATE"].notna().all()
# Every request has a time
assert dc311["ADDDATE"].notna().all()

# every request duration is positive
assert not (dc311["actual_days"].dropna() < 0).any()
assert not (dc311["planned_days"].dropna() < 0).any()
# %%
# Export cleaned file to SQL
output_dir = project_directory / "data" / "processed"
output_dir.mkdir(parents=True, exist_ok=True)

sql_export = dc311.copy()

# Dates: Eastern local time, no time zone
for col in date_columns:
    sql_export[col] = sql_export[col].dt.tz_localize(None)

# True/False to 1/0 for SQL ease
bool_cols = ["has_resolution_date", "special_status", "OVERDUE"]
sql_export[bool_cols] = sql_export[bool_cols].astype("Int64")

sql_export["ZIPCODE"] = sql_export["ZIPCODE"].astype("Int64").astype("string")
sql_export.columns = sql_export.columns.str.lower()

output_path = output_dir / "dc311_cleaned.csv"
sql_export.to_csv(output_path, index=False, date_format="%Y-%m-%d %H:%M:%S")