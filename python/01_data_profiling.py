# -*- coding: utf-8 -*-
"""
Created on Thu Nov 19 16:57:43 2026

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

""" Immediate Obsevation:
    SERVICETYPECODEDESCRIPTION has 417735 non-null count
    INSPECTIONFLAG, INSPECTIONDATE, INSPECTORNAME, STATUS_CODE, CREATED, EDITED has 0 non-null count
    DETAILS has 775 non-null count """
# %%

# Missing values in each column
print(df.isna().sum().sort_values(ascending=False))

# %%

# Duplicated rows
print(df.duplicated().sum())

