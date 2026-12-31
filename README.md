# SQL Receivables Analytics | Yash Chaudhari

Which customers should collections call first?

[Open the interactive demo](https://yashchaudhari.netlify.app/cases/03_sql) or download and extract the ZIP and open **index.html** in a browser.

Independent AI-assisted case study using synthetic data.

## 60-second walkthrough

1. Review overdue invoices as of 30 November 2026.
2. Compare C007 by overdue balance and ageing.
3. Inspect analysis.sql to see how payments are grouped before joining to invoices.

## Reproduce the checks

Run the following from the repository root with Node.js 18+ and Python 3.11.

```sh
python build.py
node test_views.js
```

## Receivables | Commercial decision note
**30 November 2026.** ₹18.32 crore is outstanding, including ₹11.75 crore overdue and ₹5.00 crore more than 60 days late. The top five customers account for 34.28% of overdue exposure. Start with account C007 by overdue balance. Change the ranking to over 60 days and compare the priority list. Verify disputes, payment allocations and agreed terms before outreach.

**Reconciliation.** A direct join to cleaned posting detail gives ₹87.38 crore of apparent sales. Correct invoice sales are ₹61.41 crore. This ₹25.98 crore difference is a join error in the simulation, not recovered money. Remove 45 repeated rows, quarantine the unmatched posting, keep signed reversals and aggregate postings to one row per invoice before left joining. Future payments are excluded. The source includes later settlements so cutoff logic can be tested.

**Data contract.** customers maps 90 customer keys to segments. invoices holds 4,800 unique bills, issue and due dates, billed rupees and direct cost. raw_receipts has a posting key, invoice key, posting date and signed rupees. Issue date proxies for sales timing. No credit notes, write-offs, overpayments or tax adjustments are modelled. Open balance equals invoice less applied cash. Age is the cutoff minus due date. Invoices due on the cutoff remain current.

**Methods.** LAG compares adjacent monthly sales. Three-row rolling sales rely on complete month coverage. DENSE_RANK ranks overdue balances within each segment. NTILE assigns customer-count quartiles globally. The cohort metric uses only invoices whose due date plus 30 days has passed. Do not compare immature cohorts without checking term composition. Review all eight exercises in interview_queries.sql.
