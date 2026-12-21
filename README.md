# savendena-hospital-analytics
End-to-end Healthcare Operations, Billing &amp; Pharmacy Analytics project for Savendena Hospital using Excel (Power Query), MySQL, and Power BI.
# Savendena Hospital — Healthcare Operations, Billing & Pharmacy Analytics

An end-to-end data analytics project built for **Savendena Hospital** using **Excel (Power Query)**, **MySQL**, and **Power BI**. The dashboard provides actionable insights into hospital revenue, insurance claim settlements, TPA performance, department-wise OPD/IPD mix, and pharmacy inventory expiry losses.

---

## Project Architecture & Tools
* **Data Cleaning & Validation:** Excel & Power Query (left outer join validation, null handling, formatting)
* **Database Management:** MySQL (`savendena_hospital_db` — relational modeling across visits, billing, pharmacy sales, and inventory tables)
* **Visualization & Reporting:** Power BI Desktop (custom DAX measures, interactive slicers, conditional formatting, 2-page executive dashboard)

---

## Dashboard Pages & Key Insights

### 1. Executive Overview (Revenue, Claims & Departments)
* **Revenue Snapshot:** Total Net Revenue of **₹83M** across ~**2K** visits, with **₹17M** (~20.5%) at-risk revenue and **₹3M** in discounts.
* **Claim Status Breakdown:** **51.62% (₹43M)** claims are Paid, **28.42% (₹23M)** are Approved (pending settlement), and **11.61% (₹10M)** remain Pending—meaning nearly half of the revenue is still in the settlement pipeline.
* **TPA Provider Bottleneck:** Ayushman/Govt shows the highest denial rate (**7.0%**), whereas HDFC Ergo and Star Health have lower denial rates (~**2.1%**) but comparatively longer settlement timelines.
* **Department & OPD/IPD Mix:** Cardiology (~**₹15M**) and Orthopedics (~**₹15M**) lead revenue generation. Across departments, OPD revenue is roughly double the IPD revenue.

### 2. Pharmacy & Inventory Analytics
* **Inventory & Expiry Exposure:** Total Inventory Cost stands at **₹6M**, while **Total Expiry Loss** has reached **₹59.38 Lakh (~₹5.94M)**—highlighting a major gap in stock rotation.
* **Category-Wise Concentration:** **Antibiotic (~₹1.5M)** and **Chronic (~₹1.3M)** categories hold the highest share of locked inventory capital.
* **Actionable Expiry Watchlist:** Conditional formatting highlights **Expired** (red) and **Expiring Soon** (yellow) batches, flagging high-value losses such as *Amoxicillin 625mg* for immediate clearance.
* **Steady Demand:** Patient visits remain fairly consistent across all 6 departments (~**310–350** visits each), enabling predictable pharmacy forecasting.

---

## Recommendations
1. **Tighten TPA Pre-Authorization:** Introduce stricter documentation checks for high-denial TPAs (**7.0%**) and fast-track **Approved (₹23M)** and **Pending (₹10M)** claims to improve cash flow.
2. **Enforce FEFO (First-Expired, First-Out):** Shift from basic stocking to strict FEFO rotation in the pharmacy and trigger clearance alerts for *Expiring Soon* batches to minimize expiry losses.

---

## Repository Contents
* `Savendena_Hospital_Dashboard.pbix` — Interactive 2-page Power BI report
* `*.sql` — MySQL database schema & analysis queries
* `*.csv` — Cleaned hospital dataset files
* Dashboard screenshots (`Executive Overview` & `Pharmacy & Inventory`)
