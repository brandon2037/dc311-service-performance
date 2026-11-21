# -*- coding: utf-8 -*-
"""
Created on Fri Nov 20 23:21:24 2026

@author: brand
"""

import pandas as pd
from pathlib import Path

project_directory = Path(__file__).resolve().parent.parent
csv_path = project_directory / "data" / "raw" / "All_Service_Requests_-_2025.csv"
df = pd.read_csv(csv_path, low_memory=False)

dc311 = df.copy()
# %%
""" Removing columns that have a) empty values across rows and b) columns that don't serve a purpose for the current project"""
dc311 = dc311.dropna(axis=1, how="all").drop(columns=["X","Y","CITY","STATE","SERVICEORDERDATE","SERVICECALLCOUNT","GLOBALID","OBJECTID"])

date_columns = ["ADDDATE", "RESOLUTIONDATE", "SERVICEDUEDATE"]

# Setting time to EST
for time in date_columns:
    missing_before = dc311[time].isna().sum()
    dc311[time] = pd.to_datetime(dc311[time], errors="coerce").dt.tz_convert("America/New_York")
    print(time, "missing before/after:", missing_before, dc311[time].isna().sum())
    
# %%
# There are two unique values in SERVICEORDERSTATUS that should be one: In-Progress and In Progress
dc311["SERVICEORDERSTATUS"]=dc311["SERVICEORDERSTATUS"].replace("In Progress", "In-Progress")
assert "In Progress" not in dc311["SERVICEORDERSTATUS"].unique()

# %%
 
df["actual_days"] = (df["RESOLUTIONDATE"] - df["ADDDATE"]).dt.total_seconds() / 86400
df["planned_days"] = (df["SERVICEDUEDATE"] - df["ADDDATE"]).dt.total_seconds() / 86400

# %%

# Setting up Flag Columns
# 1. T/F if request has resolution date
dc311["is_closed"] = dc311["RESOLUTIONDATE"].notna()

# 2. T/F if request is duplicate/transferred/canceled
dc311["excluded_status"] = dc311["SERVICEORDERSTATUS"].str.contains("Duplicate|Transferred|Canceled")

# %%

set_value = dc311["RESOLUTIONDATE"].max()
end_date = dc311["RESOLUTIONDATE"].fillna(set_value)
dc311["OVERDUE"] = (end_date > dc311["SERVICEDUEDATE"]).astype("boolean")
dc311.loc[dc311["SERVICEDUEDATE"].isna(), "OVERDUE"] = pd.NA

# %%
# Current Assertions to check if output is expected
assert len(dc311) == len(df)
assert dc311["SERVICEREQUESTID"].is_unique
assert dc311.loc[dc311["SERVICEORDERSTATUS"].str.startswith("Closed"),"RESOLUTIONDATE"].notna().all()