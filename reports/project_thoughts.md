\# DC 311 Project Analysis



\## Primary Question



\*Which service categories experience the greatest delays or overdue backlogs?\*



\### Additional Questions



1. What are the most frequent type of requests? Does it change monthly or seasonally?
2. How long do recorded closures take on average?
3. Does the type of requests, and its eventual outcome, depend on the request's Ward?
4. Do we see similar results across different years? \*Currently working on 2025 data but possible future work on using other annual data.\*





\# Data Profiling



Fortunately, we have unique rows due to request IDs having no duplicates nor NaN values. There were a couple empty columns, some missing resolution dates and broader service classifications. These resolution dates, upon further investigation, showed that they primarily came from open, in-progress, and canceled duplicate records. Looking at expected completion windows per service type showed wide variation with Tree Planting expected window being 710 days. Looking more closely at service codes, only 4 had multiple descriptions, while 23 had no non-missing broader classification.

