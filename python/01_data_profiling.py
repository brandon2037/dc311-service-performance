# -*- coding: utf-8 -*-
"""
01_data_profiling.py

This file is to look at the raw DC 311 2025 service request data before doing any cleaning. I checked the shape, data types,
missing values, duplicates, order statuses, dates and how services are categorized. Nothing is saved here, the
observations are written as comments and helps me decide what happens in 02_data_cleaning.py.

@author: brand
"""
import pandas as pd
from pathlib import Path


# This is to locate the project folder since the csv resides in a different subfolder.
project_directory = Path(__file__).resolve().parent.parent

# Path of the csv file
csv_path = project_directory / "data" / "raw" / "All_Service_Requests_-_2025.csv"

# Reading the csv file into a Dataframe
df = pd.read_csv(csv_path)
# %%

# Dimension Check
print(df.shape)
# %%
# Column Names
print(df.columns.tolist())
# %%
# Data types
df.info()

""" Immediate Observation:
    SERVICETYPECODEDESCRIPTION has 417735 non-null count
    INSPECTIONFLAG, INSPECTIONDATE, INSPECTORNAME, STATUS_CODE, CREATED, EDITED has 0 non-null count
    DETAILS has 775 non-null count """
# %%

# Missing values in each column
print(df.isna().sum().sort_values(ascending=False))

""" Several columns contain solely NaN values and aren't applicable to the current analysis. These could possibly be excluded during 
data preparation once we know they have no required information. DETAILS could be an issue but the SERVICETYPECODEDESCRIPTION (22865) could also be 
an issue since that directly helps with categorizing different services. SERVICEDUEDATE is also one to look at since that tells us whether
a service is overdue. Priority is another possible one since one of the additional questions is comparing priority and non-priority requests.
"""

# %%

# Duplicated rows
print(df.duplicated().sum())

# %%

# Unique rows
print(df["SERVICEREQUESTID"].nunique() == df.shape[0])

# %% 
# Count in each service order status
print(df["SERVICEORDERSTATUS"].value_counts(dropna=False))


resolution_status = pd.crosstab(df["SERVICEORDERSTATUS"],df["RESOLUTIONDATE"].isna())
print(resolution_status)

"""
The majority of the orders status are closed. Interestingly, there are closed (duplicate) and open (duplicate) values worth looking more into. 
Additionally, there is a closed (transferred) value. Looking at the crosstab table output we notice the NaN values concentrate with 
In-Progress/Open status in SERVICEORDERSTATUS.  
"""

resolution_missing = df[df["RESOLUTIONDATE"].isna()]
print(resolution_missing["SERVICEORDERSTATUS"].value_counts(dropna=False))

""" Looking at the value counts of order status where a resolution is missing, fortunately none are when the status is closed. All of them are 
primarily counted in Open/In-Progress. This makes sense given a service can't be closed if it's still open/in-progress. We also notice In-Progress 
has two different values, one with and without the hypen. Unsure about Canceled(duplicate)"""

# %%
# Date validation
date_columns = ["ADDDATE", "RESOLUTIONDATE", "SERVICEDUEDATE"]

for time in date_columns:
    df[time] = pd.to_datetime(df[time], errors="coerce")

# Check if there are add dates that are ahead of due dates
invalid_dates = (df["SERVICEDUEDATE"] < df["ADDDATE"])
invalid_dates2 = (df["RESOLUTIONDATE"] < df["ADDDATE"])
print("Due dates before add date: ", invalid_dates.sum())
print("Resolution dates before add date: ", invalid_dates2.sum())

# Convert to EST from UTC
for time in date_columns:
    df[time] = df[time].dt.tz_convert("America/New_York")

# %%

print(df[["ADDDATE","RESOLUTIONDATE", "SERVICEDUEDATE"]].agg(["min","max"]))
""" Service due date goes up to December 12th, 2027!"""

""" Noticed ADDDATE and SERVICEORDERDATE had exact values so I checked if it was true for all rows and it was since the output below was a empty dataframe."""
print(df.loc[df["ADDDATE"] != df["SERVICEORDERDATE"], ["ADDDATE","SERVICEORDERDATE"]])


# %%
expected_days = (df["SERVICEDUEDATE"] - df["ADDDATE"]).dt.total_seconds() / 86400
print(expected_days.describe())
# mean is 28.92, std is 83.47
# Noticed that mean is significantly above the median (7), so it's possible we're dealing with a right-skewed data.
expected_days_by_service = (expected_days).groupby(df["SERVICECODEDESCRIPTION"]).mean().sort_values(ascending=False)
print(expected_days_by_service)

# Create column for Closed Requests for how long it took to close (days)
df["days_took"] = (df["RESOLUTIONDATE"] - df["ADDDATE"]).dt.total_seconds() / 86400
print(df["days_took"].describe())


# %%

# How does DC311 categorize service requests?
service_columns = ["SERVICECODE", "SERVICECODEDESCRIPTION","SERVICETYPECODEDESCRIPTION"]
print(df[service_columns].drop_duplicates().head(25).to_string(index=False))

print(df[service_columns].nunique(dropna=True))

"""
SERVICECODE                   120
SERVICECODEDESCRIPTION        124
SERVICETYPECODEDESCRIPTION     23
dtype: int64
"""

code_mapping = (
    df.groupby("SERVICECODE")["SERVICECODEDESCRIPTION"].nunique())
print(code_mapping.value_counts())

print(df["SERVICETYPECODEDESCRIPTION"].value_counts(dropna=False).head(25))

#%%
# Identifying service codes with multiple descriptions
multi_desc = code_mapping[code_mapping > 1]

print(multi_desc)

print(df.loc[df["SERVICECODE"].isin(multi_desc.index),["SERVICECODE","SERVICECODEDESCRIPTION"]].drop_duplicates().sort_values("SERVICECODE").to_string(index=False))
# %%

missing_types = df[df["SERVICETYPECODEDESCRIPTION"].isna()]
print(missing_types["SERVICECODEDESCRIPTION"].value_counts().head(25))

group_mapping = (df.groupby("SERVICECODE")["SERVICETYPECODEDESCRIPTION"].nunique(dropna=True))
print(group_mapping.value_counts())

# %%

# Ward Check
print("# of NaN values: ", df["WARD"].isna().sum())
print(df.loc[df["WARD"].isna(),:])
# %%

# Overdue Flag (ad-hoc) to see if overdue definition (resolutionduedate - due date) works
set_value = df["RESOLUTIONDATE"].max()
has_due_date = df[df["SERVICEDUEDATE"].notna()].copy()
has_due_date["OVERDUE"] = has_due_date["RESOLUTIONDATE"].fillna(set_value) > has_due_date["SERVICEDUEDATE"]
print("Overall OVERDUE rate: ", has_due_date["OVERDUE"].mean())

#%%

# Sensitivity Check: does removing duplicate/transferred/canceled requests change the overdue rate?
excluded = has_due_date["SERVICEORDERSTATUS"].str.contains("Duplicate|Transferred|Canceled")
print(has_due_date["OVERDUE"].mean(), has_due_date.loc[~excluded, "OVERDUE"].mean())

