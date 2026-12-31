-- Signed payment amounts include reversals. Only exact feed repeats are safe to drop.
CREATE VIEW receipts AS SELECT DISTINCT * FROM raw_receipts;
CREATE VIEW orphans AS SELECT r.* FROM receipts r LEFT JOIN invoices i USING(invoice) WHERE i.invoice IS NULL;
CREATE VIEW applied AS SELECT invoice,sum(amount) paid,count(*) AS postings FROM receipts
WHERE posted<='2026-11-30' GROUP BY invoice;
-- Preserve invoices with no payment and avoid repeating revenue on split settlements.
CREATE VIEW ledger AS
WITH x AS (SELECT i.*,segment,coalesce(paid,0) paid,billed-coalesce(paid,0) balance,
 CAST(julianday('2026-11-30')-julianday(due) AS INTEGER) age FROM invoices i
 JOIN customers USING(customer) LEFT JOIN applied USING(invoice) WHERE issued<='2026-11-30')
SELECT *,CASE WHEN balance<=0 THEN 'Settled' WHEN age<=0 THEN 'Current'
 WHEN age<=30 THEN '1–30' WHEN age<=60 THEN '31–60' WHEN age<=90 THEN '61–90' ELSE '91+' END bucket FROM x;
CREATE VIEW accounts AS
WITH a AS (SELECT segment,customer,sum(billed) sales,sum(billed-cost) contribution,
 sum(balance) outstanding,sum(CASE WHEN age>0 THEN balance ELSE 0 END) overdue,
 sum(CASE WHEN age>60 THEN balance ELSE 0 END) severe
 FROM ledger GROUP BY segment,customer)
SELECT *,dense_rank() OVER(PARTITION BY segment ORDER BY overdue DESC) AS segment_rank,
 ntile(4) OVER(ORDER BY sales DESC,customer) sales_quartile FROM a;
CREATE VIEW growth AS WITH m AS (SELECT substr(issued,1,7) month,segment,sum(billed) revenue,sum(billed-cost) contribution
 FROM ledger GROUP BY 1,2)
SELECT *,lag(revenue) OVER(PARTITION BY segment ORDER BY month) prior_revenue,
 sum(revenue) OVER(PARTITION BY segment ORDER BY month ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) trailing_sales FROM m;
-- Only compare invoices that have had a full 30 days after the due date.
CREATE VIEW vintages AS
WITH paid30 AS (SELECT invoice,sum(amount) paid FROM receipts JOIN invoices USING(invoice)
 WHERE posted<=date(due,'+30 days') GROUP BY invoice)
SELECT substr(issued,1,7) cohort,segment,count(*) eligible,sum(billed) face,
 sum(coalesce(paid30.paid,0)) by_day30 FROM ledger LEFT JOIN paid30 USING(invoice)
 WHERE date(due,'+30 days')<='2026-11-30' GROUP BY 1,2;
