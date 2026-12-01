# Games Revenue Dashboard

## Overview
This project analyses the revenue dynamics of a games portfolio in a single interactive dashboard. It helps (fictional) product managers track how monthly revenue changes and understand the main factors behind those changes.

The data was prepared with PostgreSQL in DBeaver. It was stored in two tables (payments and paid users), so it had to be joined and transformed into one user-level dataset before visualisation in Tableau Public.

## Objective
The goal is to build one dataset and one dashboard that show:

* monthly revenue (MRR), the number of paying users and average revenue per paying user (ARPPU)
* the factors behind monthly changes in revenue and in the number of paying users: new users, returning users, expansion, contraction and churn
* retention metrics: churn rate, revenue churn rate, customer lifetime (LT)
* customer lifetime value (LTV)

The observation period covers March–December 2022 (383 paying users, 1,392 paid user-months, $63.1K revenue).

## SQL Approach
The query works at user level (one row per user, game and paid month) and consists of three CTEs and a final select:

* `monthly_revenue` — total revenue per user, game and calendar month
* `user_monthly_data` — joins user attributes (language, device, age) and uses window functions (`LAG`, `LEAD`) to find the previous and next paid month and the previous revenue
* `user_metrics` — classifies each payment with `CASE` expressions: new, reactivated, churned, expansion and contraction
* Final SELECT — returns the dimensions and the additive metrics (revenue, new, reactivated, churned, expansion, contraction)

Business rules and data quality decisions:

* a user is new in their first paid month and reactivated when paying again after a gap
* a user is churned if they paid in a month but not in the next calendar month; the churn is assigned to the following month (`churn_month`)
* churn is counted only if the next month lies within the data range of the game, so the last month of data does not create false churn
* a user who leaves and returns can be counted as churned more than once
* reactivation is tracked separately so that the changes in revenue and in paying users reconcile every month
* `LEFT JOIN` is used for user attributes, so no payments are lost
* ratio metrics are calculated in Tableau, because they must stay correct when filters are applied

Validation: total revenue in the dataset matches the source table, and the monthly change in MRR equals new + reactivation + expansion + contraction − churned revenue.

## Tableau Dashboard
The SQL output was exported to CSV and used as the data source in Tableau Public.

[View the dashboard on Tableau Public →](https://public.tableau.com/views/Games_Revenue_Metrics/GamesRevenueDashboard?:language=en-GB&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)

Dashboard components:

* **KPI cards** — Total MRR, Paid Users, ARPPU, Churn Rate, Revenue Churn Rate, LT, LTV
* **MRR & Paid Users** — monthly revenue with the number of paying users
* **ARPPU Trend** — average monthly revenue per paying user
* **Revenue Change Factors** — stacked bars of new, returning, expansion, contraction and churned revenue with a net change line
* **Paid Users Change Factors** — the same logic for the number of paying users
* **Churn Rate vs Revenue Churn Rate** — monthly trend of both rates
* **New Paid Users & New MRR** — acquisition of new paying users and their revenue
* **Expansion vs Contraction MRR** — changes in payments of existing users
* **Filters** — date (payment month), user language and user age
* **Key insights and recommendations** — short text summary

Calculated fields: MRR, Paid Users (`COUNTD`), ARPPU, ARPPU Monthly, Churn Rate, Revenue Churn Rate, LT, LTV, Churned Revenue (neg), Churned Users (neg), Net Revenue Change, Net Paid Users Change (table calculations with `LOOKUP` shift churn to the correct month).

## Key Insights
* **Growth has stalled.** Monthly revenue peaked at $9.3K in October and has been flat since.
* **Growth came from more users, not higher spend.** Paying users rose from 43 to 189, but average monthly revenue per paying user stayed at about $45.
* **Churn is high and rising.** On average, 29% of users leave each month, and it reached 34–36% in November and December.
* **Returning users matter.** 152 users came back after a break, bringing 9% of total revenue.

## Recommendations
* **Keep users longer.** 1 in 5 users pays only once, so improve the first month with onboarding and welcome offers.
* **Find out why churn jumped** in November and December, and run win-back campaigns.
* **Analyse age groups in more detail.** Value and churn differ noticeably between them.

## Assumptions and Limitations
* All payments were treated as subscription (recurring) revenue, so MRR equals total revenue in a calendar month. The data has no field that distinguishes recurring from one-off payments.
* There was no data on advertising spend or customer acquisition cost (CAC), so LTV could not be compared with acquisition costs (for example LTV/CAC or payback period). LTV is therefore used only to compare segments and periods.
* LT is estimated as `1 / churn rate` and LTV as `ARPPU (monthly) × LT`. Users who return after a break are counted as churned each time they leave, so LT and LTV are conservative (LTV of $158 is slightly below the all-time revenue per user of $165).
* In the first month of data all users appear as new, and churn cannot be measured for the last month, so both months should be read with care.
* One game generates 99.5% of revenue, so game-level comparisons are not informative. Small segments (for example English-speaking users, 8 users) are too small for conclusions.

## Tools

* PostgreSQL
* DBeaver
* Tableau Public

## Files

* `games_revenue_metrics.sql` — SQL query used to prepare the user-level dataset
* `games_revenue_metrics.csv` — exported dataset used in Tableau

## Skills demonstrated
SQL (CTEs, joins, window functions, `CASE` expressions, aggregation) · PostgreSQL · DBeaver · Tableau (calculated fields, table calculations, dual-axis charts, filters, dashboard design) · Subscription analytics (MRR, ARPPU, churn, LT, LTV, revenue bridge)
