# 🛒 E-Commerce Customer Churn Predictor

Predicting which customers will stop buying — and why — using RFM analysis, MSSQL, and XGBoost.

---

## Problem Statement

Can we predict which e-commerce customers are about to churn before they leave?

A customer is defined as **churned** if they have not placed an order in over 365 days. Using purchase history, shipping experience, review behavior, and product preferences, the model classifies each customer as active or churned and identifies the key business drivers behind churn.

---

## Dataset

**Source:** [Olist Brazilian E-Commerce Dataset — Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)

Real transaction data from Brazil's largest marketplace (2016–2018), stored and queried in **Microsoft SQL Server**.

- 99,441 raw orders across 8 relational tables
- 93,357 unique customers after feature engineering
- 70.8% active / 29.2% churned after applying 365-day threshold

---

## Feature Engineering (MSSQL)

All features were built using SQL — CTEs, window functions, and multi-table joins across 7 tables — before being pulled into Python via `pyodbc`.

| Feature | Description | SQL Technique |
|---|---|---|
| `recency` | Days since last order | `DATEDIFF` + `MAX` |
| `frequency` | Total unique orders placed | `COUNT(DISTINCT order_id)` |
| `monetary` | Total payment value | `SUM` + JOIN payments |
| `avg_review_score` | Average review score | `AVG` + JOIN reviews |
| `delivery_delay` | Avg days between estimated vs actual delivery | `DATEDIFF` on two date columns |
| `top_category` | Most purchased product category | `ROW_NUMBER() OVER PARTITION BY` |
| `avg_freight` | Average shipping cost per order | `AVG(freight_value)` |

> All features computed on `WHERE order_status = 'delivered'` only.
> `customer_unique_id` used throughout — one real customer can have multiple `customer_id` values in Olist's system.

---

## Churn Label


180 days was tested first but labeled 70% of customers as churned — too aggressive. 365 days produced a realistic split. Recency was dropped from model features to prevent data leakage.



## Results

| Model | Accuracy | Churn Precision | Churn Recall | Churn F1 |
|---|---|---|---|---|
| Logistic Regression (Baseline) | 55% | 0.35 | 0.59 | 0.44 |
| **XGBoost (Final)** | **70%** | **0.49** | **0.66** | **0.56** |

XGBoost correctly identifies **66% of churned customers** — meaning out of every 100 customers about to leave, 66 can be flagged for retention campaigns before they churn.

---

## Key Insight — Feature Importance

![Feature Importance](outputs/feature_importance.png)

The strongest churn predictor is **avg_freight (0.26)** — customers who pay high shipping costs are most likely to churn. This outweighs purchase frequency, total spend, delivery delays, and even review scores.

**Business recommendation:** The biggest driver of churn is not product quality or delivery speed — it is shipping cost. Subsidizing freight for high-risk customers is the highest-ROI retention intervention this model suggests.

---

## Tech Stack

- **MSSQL** — data storage, CTEs, window functions, multi-table joins
- **Python** — pandas, numpy, scikit-learn, XGBoost, matplotlib, seaborn
- **pyodbc** — Python to MSSQL connection
- **joblib** — model serialization

