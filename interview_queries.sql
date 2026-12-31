-- Open analysis.sqlite and run these read-only statements. Results are in rupees.
-- 1. Why does the join inflate sales? The joined row count changes the grain.
SELECT count(*) joined_rows, count(DISTINCT i.invoice) invoice_count, sum(i.billed) inflated_sales
FROM invoices i LEFT JOIN receipts r ON i.invoice=r.invoice AND r.posted<='2026-11-30';
SELECT count(*) invoice_count,sum(billed) correct_sales,sum(paid) cash,sum(balance) open_ar,
 sum(billed)-sum(paid)-sum(balance) check_amount FROM ledger;

-- 2. Which unmatched payments should be investigated?
SELECT * FROM orphans;
-- Repeated posting IDs in the original extract.
SELECT posting,count(*) copies FROM raw_receipts GROUP BY posting HAVING count(*)>1;

-- 3. What share of overdue balances is held by the first five accounts?
WITH ranked AS (
 SELECT customer,overdue,row_number() OVER(ORDER BY overdue DESC, customer) pos,
 sum(overdue) OVER() total FROM accounts)
SELECT customer,overdue,round(100.0*sum(overdue) OVER(ORDER BY pos)/NULLIF(total,0),2) cumulative_pct
FROM ranked WHERE pos<=5 ORDER BY pos;

-- 4. Where are high sales paired with slow collections?
SELECT customer,segment,sales,overdue,severe,round(100.0*contribution/NULLIF(sales,0),2) margin_pct
FROM accounts WHERE sales_quartile=1 AND severe>0 ORDER BY severe DESC;

-- 5. Which month has the largest absolute decline in each segment?
WITH ranked AS (
 SELECT *,revenue-prior_revenue change,
 row_number() OVER(PARTITION BY segment ORDER BY revenue-prior_revenue,month) pos
 FROM growth WHERE prior_revenue IS NOT NULL)
SELECT segment,month,change FROM ranked WHERE pos=1 AND change<0;

-- 6. What fraction was collected by due date plus 30 days?
SELECT cohort,sum(eligible) observed,round(100.0*sum(by_day30)/NULLIF(sum(face),0),2) paid_pct
FROM vintages GROUP BY cohort ORDER BY cohort;

-- 7. Which customers have multiple unresolved invoices? Return detail without collapsing grain.
WITH flagged AS (
 SELECT invoice,customer,age,balance,count(*) OVER(PARTITION BY customer) unresolved
 FROM ledger WHERE balance>0 AND age>0)
SELECT * FROM flagged WHERE unresolved>=5 ORDER BY unresolved DESC,customer,age DESC;

-- 8. Test ageing boundaries. Each balance belongs to one bucket.
SELECT bucket,count(*) invoices,sum(balance) exposure FROM ledger GROUP BY bucket;
