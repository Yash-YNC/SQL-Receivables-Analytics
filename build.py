"""Run with Python 3.10+ and SQLite 3.35+. No third-party packages."""
from pathlib import Path
from datetime import date,timedelta
import json,csv,sqlite3,random,shutil
root=Path(__file__).resolve().parent
def start(name,seed):
 global p,db,rand,checks
 p=root
 (p/'data').mkdir(exist_ok=True);(p/'results').mkdir(exist_ok=True)
 db=sqlite3.connect(':memory:');db.row_factory=sqlite3.Row;rand=random.Random(seed);checks=[]
def save(path,keys,rows):
 with path.open('w',newline='',encoding='utf-8') as f:
  w=csv.writer(f);w.writerow(keys);w.writerows(rows)
def table(name,fields,rows):
 save(p/'data'/(name+'.csv'),[c.split()[0] for c in fields.split(',')],rows)
 db.execute(f'CREATE TABLE {name}({fields})')
 db.executemany('INSERT INTO '+name+' VALUES('+','.join('?'*len(rows[0]))+')',rows)
def run():
 db.executescript((p/'analysis.sql').read_text(encoding='utf8'))
def q(sql):return [dict(row) for row in db.execute(sql)]
def val(sql):return db.execute('select '+sql).fetchone()[0]
def test(label,x):
 if not x:raise ValueError(label)
 checks.append('PASS  '+label)
def finish(data,views):
 for name in views.split():
  rows=q('select * from '+name);save(p/'results'/(name+'.csv'),list(rows[0]),[list(x.values()) for x in rows])
 test('SQLite integrity',val('integrity_check from pragma_integrity_check')=='ok')
 db.commit()
 path=p/'analysis.sqlite'
 if path.exists():path.unlink()
 out=sqlite3.connect(path);db.backup(out);out.close();db.close()
 (p/'checks.txt').write_text('\n'.join(checks)+'\n',encoding='utf8')
 html=(root/'shell.html').read_text(encoding='utf8').replace('%%BODY%%',(p/'view.js').read_text(encoding='utf8')).replace('%%DATA%%',json.dumps(data,separators=(',',':'))).replace('%%TITLE%%','03_SQL')
 (p/'index.html').write_text(html,encoding='utf8')
 print(p,len(checks),len(html))
start('03_SQL',331)
cust=[(f'C{i:03}',('Retail','Industrial','Export')[i%3]) for i in range(1,91)]
table('customers','customer TEXT PRIMARY KEY,segment TEXT',cust)
inv=[];rc=[]
def pay(i,d,v):rc.append((len(rc)+1,i,d.isoformat(),v))
for i in range(1,4801):
 c=rand.choices(range(90),[6 if k<8 else 1 for k in range(90)])[0];cid,s=cust[c]
 d=date(2026,4,1)+timedelta(days=rand.randrange(244));due=d+timedelta(days=[15,30,45][(c+1)%3])
 bill=rand.randint(15000,240000);inv.append((i,cid,d.isoformat(),due.isoformat(),bill,round(bill*rand.uniform(.59,.96))))
 lag=rand.choice([0,5,12,18,35,60,95])+(50 if c in [1,4,6] else 0)
 settle=due+timedelta(days=lag)
 if rand.random()<.09:continue
 if rand.random()<.59:
  pay(i,d+timedelta(days=6),bill//3);bill-=bill//3
 pay(i,settle,bill)
 if i%43==0:pay(i,settle+timedelta(days=1),-bill);pay(i,settle+timedelta(days=14),bill)
table('invoices','invoice INTEGER PRIMARY KEY,customer TEXT,issued TEXT,due TEXT,billed INTEGER,cost INTEGER',inv)
table('raw_receipts','posting INTEGER,invoice INTEGER,posted TEXT,amount INTEGER',rc+rc[:45]+[(99999,99999,'2026-10-01',5000)]);run()
test('45 duplicate postings and one unmatched receipt isolated',val('count(*) from receipts')==len(rc)+1 and val('count(*) from orphans')==1)
test('Posting IDs unique after exact deduplication',val('count(*)-count(distinct posting) from receipts')==0)
test('Ledger preserves 4800 unique invoices',val('count(distinct invoice) from ledger')==val('count(*) from ledger')==4800)
test('No negative balances',val('min(balance) from ledger')>=0)
test('Cash cut-off ties to independent receipt sum',val('sum(paid) from ledger')==sum(a for _,_,d,a in rc if d<='2026-11-30'))
test('Customer totals equal invoice source',val('sum(sales) from accounts')==sum(x[4] for x in inv))
test('No immature invoice in cohort denominator',val('sum(eligible) from vintages')==sum(x[3]<='2026-10-31' for x in inv))
test('Complete monthly series per segment',val('count(*) from growth')==24)
finish(dict(a=q('select * from accounts'),l=q('select invoice,customer,due,balance,age,bucket from ledger where balance>0'),m=q('select * from growth order by month'),v=q('select * from vintages order by cohort'),bad=val("sum(billed) from invoices left join receipts on invoices.invoice=receipts.invoice and posted<='2026-11-30'")), 'accounts growth vintages ledger orphans')
