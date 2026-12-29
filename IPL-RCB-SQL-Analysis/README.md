# IPL / RCB Performance Analysis (MySQL)

A data analytics capstone by **Basit Kamal**, completed as part of training at Newton School. This project evaluates Royal Challengers Bangalore (RCB) using historical IPL match and player records from 2013 to 2016 and presents evidence-based recommendations for a historical 2017 auction case.

## Business objectives

- Evaluate RCB season-over-season performance and identify gaps in batting and bowling.
- Compare player performance by strike rate, economy, wickets, consistency and venue suitability.
- Analyze toss decisions, venue patterns and home-ground performance.
- Translate the analysis into player-selection and team-strategy recommendations.

## Dataset and tools

The project presentation describes 255 matches, 60,223 deliveries and 469 players across the supplied relational dataset. The source match records cover 2013–2016.

**Tools:** MySQL 8.0+, SQL joins, Common Table Expressions (CTEs), aggregation, CASE statements, subqueries, window functions (LAG and DENSE_RANK), data quality checks and KPI reporting.

## Selected findings

| Metric | Finding from the project |
| --- | --- |
| 2016 RCB scoring rate | 9.61 runs per over |
| 2016 opposition scoring rate | 8.83 runs per over |
| RCB home win rate (decided matches) | 59.26% |
| RCB win rate at other venues (decided matches) | 45.45% |
| RCB 2015 vs. 2016 | Runs increased from 2,311 to 2,977, while wickets declined from 103 to 98 |

The analysis supports a balanced squad strategy: retain reliable batting, strengthen bowling and evaluate all-rounders based on role fit. Observed toss and venue relationships are descriptive associations, not causal claims.

## Repository contents

- [ipl_rcb_analysis.sql](ipl_rcb_analysis.sql) — original MySQL queries and comments.

## Running the queries

The original SQL was written for the course's MySQL database named `ipl`. The source database and its schema/data export are **not included** in this repository package. To reproduce results, load the authorized course dataset into an isolated MySQL 8.0+ training database and run the queries individually. Review the script before running it: it includes table-creation/drop and update examples. Do not execute those statements against a production database.

Historical figures in this README come from the supplied project analysis and presentation; the database was not rerun for this portfolio packaging.
