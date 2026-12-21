CREATE DATABASE savendena_hospital_db;
USE savendena_hospital_db;
select* from Billing;
select* from Visits;
alter table Visits 
drop column Column10,
drop column Column11,
drop column Column12,
drop column Column13,
drop column Column14; 
select* from Pharmacy_inventory;
select* from Pharmacy_Sales;
select 'visits' as table_name, count(*) as row_count from visits
union all
select 'billing', count(*) from billing
union all
select 'pharmacy_inventory', count(*) from pharmacy_inventory
union all
select 'pharmacy_sales', count(*) from pharmacy_sales;

-- 1. Revenue Cycle Leakage & TPA Claim Settlement Delays (Billing + Visits)
-- A significant portion of hospital revenue is tied up in Pending and Denied insurance claims,
-- slowing down cash flow and working capital.

-- 1.1 Total Net Revenue vs Claim Status (Paid, Pending, Denied)
select Claim_Status,count(*) as Total_Claims,round(sum(Net_Bill_INR),2) as Total_Amount_INR,
round(sum(Net_Bill_INR)*100.00/sum(sum(Net_Bill_INR)) over(),2) as Pct_of_rev
from Billing
group by Claim_Status
order by Total_Amount_INR desc;

/*Almost 20% of Total Revenue is At Risk: Out of total net billing (₹8.27 Cr across 2,010 visits),
19.96% (₹1.65 Cr) is currently unrealized.
Pending vs. Denied Split:
Pending (Blocked Cash Flow): ₹95.96 Lakh (11.61%) across 224 claims is awaiting settlement.
Denied (Direct Bad-Debt Risk): ₹69.06 Lakh (8.35%) across 178 claims has been rejected.
Healthy Core Collection: The remaining 80.04% is realized—51.62% (₹4.27 Cr) 
via direct self-pay (Paid, 1,014 visits) 
and 28.42% (₹2.35 Cr) via Approved insurance/Ayushman claims (594 claims).*/

-- 1.2: TPA Provider-wise Denial Rate & Average Settlement Days
select TPA_Provider,count(*) as Total_Claims,
round(sum(case when Claim_Status="Denied" then 1 else 0 end),2) as Denied_Claims,
round(sum(case when Claim_Status="Pending" then 1 else 0 end),2) as Pending_Claims,
round(sum(case when Claim_Status = 'Denied' then 1 else 0 end) * 100.0 / count(*), 2) AS Denial_Rate_Pct,
round(avg(case when Claim_Status="Approved" then Days_to_Settle end),2) as Avg_Settlement_Days
from Billing
where TPA_Provider<> "None"
group by TPA_Provider
order by Denial_Rate_Pct desc, Avg_Settlement_Days desc;
/*
TPA Provider Performance (1.2)
Highest Denial Rates: ICICI Lombard (24.81%, 33 denied of 133) and 
Care Health (23.42%, 26 denied of 111) 
reject nearly 1 in 4 claims—substantially higher than Star Health (15.15%),
HDFC Ergo (15.91%), and Ayushman Gov (15.98%).
Largest Volume Bottleneck: 
Ayushman Gov handles nearly half of all insured claims (488 total) 
and accounts for the highest absolute number of Pending (108) and Denied (78) claims, 
along with the longest average settlement time (26.32 days).
Settlement Delays Across All TPAs: 
Average turnaround time sits tightly between 22.75 days (Care Health) and 26.32 days (Ayushman Gov), 
tying up working capital for nearly a full month on every approved claim.*/

-- 1.3: OPD vs IPD Avg Bill Value & Avg Settlement Time (Insurance/Ayushman only)
select v.Admission_Type,count(*) as claim_count,round(avg(b.Net_Bill_INR), 2) as Avg_Bill_INR,
round(avg(case when b.Claim_Status = 'Approved' then b.Days_to_Settle end), 1) as Avg_Days_To_Settle,
round(sum(case when b.Claim_Status in ('Pending', 'Denied') then b.Net_Bill_INR else 0 end), 2) as At_Risk_Amount_INR
from billing b
join visits v on b.Visit_ID = v.Visit_ID
where b.TPA_Provider <> 'None'
group by v.Admission_Type;
/*
OPD Drives Bulk of At-Risk Cash: 
Although IPD has a slightly higher average bill (₹41,159 vs. ₹39,705 for OPD), 
OPD claims (683) carry over double the at-risk revenue—₹1.11 Cr compared to ₹54.05 Lakh in IPD (313 claims).
No Major Speed Gap Between IPD and OPD: 
Contrary to common assumptions, average settlement time is virtually identical 
for both—26.0 days for OPD and 24.9 days for IPD—indicating that delays are systemic to the billing/TPA process 
rather than driven solely by inpatient bill size.
*/

-- 2. Pharmacy Dead-Stock & Expiry Losses (Over-stocking & expiry tracking)

-- 2.1: Total Expiry Loss vs Total Inventory Purchase Cost
select count(*) as total_batches,round(sum(Stock_Qty * Unit_Cost_INR), 2) as total_inventory_cost_inr,
round(sum(Expiry_Loss_INR), 2) as total_expiry_loss_inr,
round(sum(Expiry_Loss_INR) * 100.0 / nullif(sum(Stock_Qty * Unit_Cost_INR), 0), 2) as expiry_loss_pct
from pharmacy_inventory;
/*
Critical Inventory Write-Off: 
Out of ₹62.21 Lakh (₹6,221,240) in total pharmacy inventory purchase cost across 100 batches, 
₹59.38 Lakh (₹5,938,370) is already lost to expiry.
95.45% Loss Rate: 
Nearly the entire stock value (95.45%) has expired, 
indicating a severe breakdown in procurement sizing, 
shelf-life monitoring, and stock rotation rather than isolated batch waste
*/
-- 2.2: Medicine Category-wise Expiry Loss (Pareto / 80-20 Check)
select Category,count(*) as total_batches,round(sum(Expiry_Loss_INR), 2) as Category_Expiry_Loss_INR,
round(sum(Expiry_Loss_INR) * 100.0 / nullif(sum(sum(Expiry_Loss_INR)) over (), 0), 2) as Pct_Of_Total_Loss
from pharmacy_inventory
group by Category
order by category_expiry_loss_inr desc;
/*
Systemic, Evenly Spread Losses (No Pareto Concentration): Contrary to the 80/20 rule, expiry losses are spread almost evenly across all five medicine categories, ranging between 17.26% and 21.86% of total loss:
Chronic: ₹12.98 Lakh (21.86%) across 18 batches
General: ₹12.71 Lakh (21.40%) across 21 batches
Antibiotic: ₹12.49 Lakh (21.03%) across 18 batches
Gastric: ₹10.95 Lakh (18.44%) across 23 batches
Painkiller: ₹10.25 Lakh (17.26%) across 20 batches
Root Cause Signal: 
Because the top 3 categories combined drive 64.29% and even the lowest category drives 17.26%,
the problem is a hospital-wide inventory policy failure, not just one over-ordered drug class*/

-- 2.3: Stock Status Breakdown (Expired vs Expiring Soon vs Safe)
select Status,count(*) as Batch_Count,Sum(Stock_Qty) as Total_Units,
Round(sum(Stock_Qty * Unit_Cost_INR), 2) as Stock_Value_INR,
Round(sum(Expiry_Loss_INR), 2) as Expiry_Loss_INR
from pharmacy_inventory
group by Status
order by stock_value_inr desc;
/*
Expired Stock: 
95 out of 100 batches (26,772 units) are already Expired, accounting for the full ₹59.38 Lakh loss.
Active (Safe) Stock: 
Only 3 batches (563 units) worth ₹1.47 Lakh (₹146,700) are currently active and safe to dispense.
Expiring Soon: 
2 batches (372 units) worth ₹1.36 Lakh (₹136,170) are nearing expiry and require immediate clearance 
to avoid adding to the write-off.*/

-- 3. Pharmacy Conversion & Revenue Leakage (In-house vs. outside purchases)

-- 3.1: Overall In-House Pharmacy Conversion Rate
select coalesce(ps.Bought_From_Hospital, 'No Sale Recorded') as Purchase_status,
count(distinct v.Visit_ID) as Visit_Count,
round(count(distinct v.Visit_ID) * 100.0 / (select count(*) from visits), 2) as Pct_Of_Visits
from visits v
left join pharmacy_sales ps on v.Visit_ID = ps.Visit_ID
group by Purchase_status;
/*
Only ~52% In-House Capture: 
Out of 2,010 total visits, 1,040 visits (51.74%) resulted in at least one in-house pharmacy purchase (Yes).
Significant External Leakage & Unrecorded Sales:
No (External Purchase): 
514 visits (25.57%) explicitly did not buy from the hospital pharmacy.
No Sale Recorded: 
727 visits (36.17%) had no matching pharmacy sale record at all.
Note on Overlap: 
The percentages sum to slightly over 100% (113.48%) because a single visit can have multiple medicine entries
some purchased in-house (Yes) and others outside (No).
*/

-- 3.2: Department-wise Pharmacy Leakage Rate
select v.Department,count(distinct v.Visit_ID) as total_visits,
count(distinct case when ps.Bought_From_Hospital = 'Yes' then v.Visit_ID end) as in_house_buyers,
round(count(distinct case when ps.Bought_From_Hospital = 'Yes' then v.Visit_ID end) * 100.0 / count(distinct v.Visit_ID), 2) as conversion_rate_pct
from visits v
left join pharmacy_sales ps on v.Visit_ID = ps.Visit_ID
group by v.Department
order by conversion_rate_pct asc;
/*
Highest Leakage Departments: 
Cardiology (47.77%, 171 of 358 visits) and Gynecology (48.97%, 166 of 339 visits) have the lowest in-house 
conversion rates—more than half of their patients do not buy medicines from the hospital pharmacy.
Mid-Tier: 
Pediatrics (50.32%), General Medicine (51.68%), and Orthopedics (54.44%) hover around or slightly above 
the hospital average.
Top Performer: 
Emergency (57.49%, 188 of 327 visits) leads in conversion, 
likely because acute patients require immediate medication on-site.
*/
-- 3.3: Doctor-wise Pharmacy Leakage Rate
select v.Doctor_Name,v.Department,count(distinct v.Visit_ID) as Total_Visits,
count(distinct case when ps.Bought_From_Hospital = 'Yes' then v.Visit_ID end) as In_House_Buyers,
round(count(distinct case when ps.Bought_From_Hospital = 'Yes' then v.Visit_ID end) * 100.0 / count(distinct v.Visit_ID), 2) as Conversion_Rate_Pct
from visits v
left join pharmacy_sales ps on v.Visit_ID = ps.Visit_ID
group by v.Doctor_Name, v.Department
order by conversion_rate_pct asc;
/*
Concentrated Low-Conversion Doctors: 
The lowest conversion rates (40%–44.9%) are heavily concentrated in Pediatrics, Gynecology, and Cardiology:
Dr. R. K. Sharma appears three times in the bottom 10—Pediatrics (40.00%, 18 of 45), 
Gynecology (40.98%, 25 of 61), and General Medicine (44.90%, 22 of 49).
Dr. Rajesh Malhotra accounts for two low-converting spots—Gynecology (42.03%, 29 of 69) and 
Cardiology (43.24%, 32 of 74).
Dr. Amit Hooda also shows low conversion in Cardiology (42.37%) and Pediatrics (44.23%), 
followed by Dr. Vivek Rao (43.24% in Gynecology, 43.40% in General Medicine) and 
Dr. Nitin Mehta (44.64% in Gynecology).*/

-- 4. Department Workload, Revenue Contribution & Discounting

-- 4.1: Department & Admission Type Revenue, Avg Bill & Avg LOS
select v.Department,v.Admission_Type,count(*) as Total_Visits,
round(sum(b.Net_Bill_INR), 2) as Total_Net_Revenue_INR,
round(avg(b.Net_Bill_INR), 2) as Avg_Bill_INR,round(avg(v.LOS_Days), 1) as Avg_Los_Days
from visits v
join billing b ON v.Visit_ID = b.Visit_ID
group by v.Department, v.Admission_Type
order by Total_Net_Revenue_inr desc;
/*
OPD Drives Over Two-Thirds of Total Revenue: 
Out of ₹8.27 Cr net revenue across 2,010 visits, OPD accounts for ₹5.77 Cr (1,413 visits) 
compared to ₹2.50 Cr (597 visits) for IPD—nearly 2.3x higher in total revenue.
Top Revenue Departments (OPD): 
Orthopedics (₹1.00 Cr, 240 visits) and Emergency (₹99.24 Lakh, 246 visits) lead OPD billing, 
followed closely by Gynecology (₹96.67 Lakh), Cardiology (₹96.57 Lakh), General Medicine (₹93.99 Lakh), 
and Pediatrics (₹90.17 Lakh).
Top Revenue Departments (IPD): 
Cardiology (₹48.72 Lakh, 114 visits) and Orthopedics (₹44.90 Lakh, 109 visits) lead inpatient revenue, 
while Emergency IPD is the lowest (₹30.93 Lakh, 81 visits).
Consistent Billing & Length of Stay: 
Average bill value is remarkably flat across both OPD (₹39,579–₹42,150) and IPD (₹38,181–₹43,314), and
IPD average Length of Stay (LOS) sits tightly between 5.1 days (Pediatrics) and 5.7 days (General Medicine).
*/
-- 4.2: Discount Leakage by Payment Mode
select Payment_Mode,count(*) as Bill_Count,
round(sum(Gross_Bill_INR), 2) AS Total_Gross_INR,
round(sum(Discount_INR), 2) AS Total_Discount_INR,
round(sum(Discount_INR) * 100.0 / nullif(sum(Gross_Bill_INR), 0), 2) AS Discount_Pct
from billing
group by Payment_Mode
order by Discount_Pct desc;
/*
₹31.05 Lakh Total Discount Given: 
Across ₹8.58 Cr in gross billing, ₹31,05,400 (3.62%) was given away in discounts.
Highest Discount Rate in Ayushman Bharat: 
Ayushman Bharat carries the highest discount percentage at 4.12% (₹8.28 Lakh on ₹2.01 Cr gross) 
across 488 bills—higher than Cash (3.66%, ₹7.69 Lakh), UPI/Card (3.53%, ₹8.21 Lakh), and 
TPA Insurance (3.21%, ₹6.88 Lakh).
*/
-- 4.3: Top 5 Doctors by Net Revenue & Patient Volume
select v.Doctor_Name,count(*) as Total_Visits,
round(sum(b.Net_Bill_INR), 2) as Total_Net_Revenue_INR,
round(avg(b.Net_Bill_INR), 2) as avg_bill_inr
from visits v
join billing b on v.Visit_ID = b.Visit_ID
group by v.Doctor_Name
order by total_net_revenue_inr desc
limit 5;
/*
Balanced Workload Across All 6 Doctors: Patient volume and revenue are well-distributed without heavy single-doctor dependency:
Dr. Nitin Mehta: ₹1.49 Cr (356 visits | ₹41,765 avg bill)
Dr. Amit Hooda: ₹1.43 Cr (351 visits | ₹40,666 avg bill)
Dr. Rajesh Malhotra: ₹1.36 Cr (339 visits | ₹40,235 avg bill)
Dr. Neha Gupta: ₹1.36 Cr (328 visits | ₹41,544 avg bill)
Dr. R. K. Sharma: ₹1.34 Cr (323 visits | ₹41,521 avg bill)
Dr. Vivek Rao: ₹1.29 Cr (313 visits | ₹41,072 avg bill)
*/

/* Actionable Insights
POINT__1
₹1.65 Cr Revenue At Risk: 
19.96% of total net billing (₹8.27 Cr) is unrealized (₹95.96 Lakh Pending, ₹69.06 Lakh Denied). 
ICICI Lombard (24.81%) and Care Health (23.42%) have the highest denial rates, 
while Ayushman Gov holds the most pending claims (108) with the slowest turnaround (26.32 days). 
Fix: 
Enforce strict pre-authorization checklists for high-denial TPAs and 
set up a dedicated Ayushman follow-up desk.
POINT__2
₹59.38 Lakh Pharmacy Expiry Loss: 
95.45% of total inventory cost (₹62.21 Lakh across 100 batches) is already expired, 
spread evenly across all 5 categories (17.26%–21.86%), with ₹1.36 Lakh more expiring soon. 
Fix: 
Shift to smaller, demand-based ordering, enforce FEFO (First Expired, First Out) dispensing, and 
clear out the 2 expiring-soon batches immediately.
POINT__3
48.26% Pharmacy Leakage: 
Only 51.74% (1,040 of 2,010 visits) bought medicines in-house. 
Leakage is highest in Cardiology (47.77% conversion) and Gynecology (48.97%), notably with 
Dr. R. K. Sharma and Dr. Rajesh Malhotra. Fix: Stock fast-moving packs for these departments and 
route prescriptions digitally straight to the in-house pharmacy.
₹31.05 Lakh Discount Leakage: 
Discounts eat up 3.62% of gross billing, peaking in Ayushman Bharat (4.12%) and Cash (3.66%). 
Fix: 
Put a hard cap (e.g., max 2%–3%) requiring management approval for any higher discount.
OPD Drives Core Revenue: 
OPD generates ₹5.77 Cr (2.3x IPD's ₹2.50 Cr), led by Orthopedics and Emergency, 
while also carrying ₹1.11 Cr of the at-risk insurance claims. 
Fix: 
Prioritize billing verification on OPD insurance claims before submission and protect capacity 
in Orthopedics and Emergency clinics.



