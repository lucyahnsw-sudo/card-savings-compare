"""
금융상품한눈에 화면(finlife.fss.or.kr 적금 비교)에서 2026-11-27에 옮겨 적은 은행 정액적립 적금 금리로
tidb/03_savings_snapshot.sql을 만든다.

API 키(FINLIFE_API_KEY)를 아직 못 받았을 때 배포 화면이 비지 않게 하려는 임시 데이터다.
키가 생기면 scripts/load_finlife.py를 돌리면 같은 상품(은행 코드 + 상품 코드)을 덮어쓴다.

    python scripts/make_snapshot_sql.py
"""
import csv, pathlib, re

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC = ROOT / "docs" / "savings_snapshot_20261127.tsv"
OUT = ROOT / "tidb" / "03_savings_snapshot.sql"
COLLECTED = "2026-11-27"
SKIP = {"KDB 기업정기적금"}        # 이름상 기업 대상 상품이라 개인 비교에서 뺌

def q(s): return "'" + str(s).replace("\\", "\\\\").replace("'", "''") + "'"

rows = [r for r in csv.DictReader(open(SRC, encoding="utf-8"), delimiter="\t") if r["product"] not in SKIP]
# 비교 화면은 상품명 뒤에 "(정액적립식)"을 붙여 보여준다. API 상품명과 맞추려고 뗀다
for r in rows: r["product"] = re.sub(r"\s*\(정액적립식\)$", "", r["product"])
lines = [
    "-- 은행 정액적립 적금 금리 (금융상품한눈에 화면, " + COLLECTED + " 기준, 가입대상 제한없음)",
    "-- API 키가 생기면 scripts/load_finlife.py가 같은 상품을 덮어쓴다. 01_setup_all.sql 다음, 03b 전에 실행",
    "USE finance_db;", "",
]
banks = {}
for r in rows: banks[r["fin_co_no"]] = r["company"]
for no, name in banks.items():
    lines.append(f"INSERT INTO fin_companies (fin_co_no, name, company_type) VALUES ({q(no)}, {q(name)}, '은행') "
                 f"ON DUPLICATE KEY UPDATE name = VALUES(name);")
lines.append("")
prods = {}
for r in rows: prods[(r["fin_co_no"], r["fin_prdt_cd"])] = r["product"]
for (no, cd), name in prods.items():
    lines.append("INSERT INTO deposit_products (company_id, fin_prdt_cd, product_name, product_type, is_active, last_seen_on, dcls_month) "
                 f"SELECT company_id, {q(cd)}, {q(name)}, '적금', TRUE, {q(COLLECTED)}, '202611' FROM fin_companies WHERE fin_co_no = {q(no)} "
                 "ON DUPLICATE KEY UPDATE product_name = VALUES(product_name), is_active = TRUE, last_seen_on = VALUES(last_seen_on);")
lines.append("")
for r in rows:
    sel = (f"SELECT dp.product_id FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id "
           f"WHERE f.fin_co_no = {q(r['fin_co_no'])} AND dp.fin_prdt_cd = {q(r['fin_prdt_cd'])}")
    lines.append("INSERT INTO rate_options (product_id, save_term, rsrv_type, intr_rate_type, base_rate, max_rate) "
                 f"SELECT product_id, {int(r['term'])}, '정액', '단리', {r['base']}, {r['max']} FROM ({sel}) p "
                 "ON DUPLICATE KEY UPDATE base_rate = VALUES(base_rate), max_rate = VALUES(max_rate);")
lines.append("")
lines.append("INSERT INTO rate_history (option_id, collected_on, base_rate, max_rate) "
             f"SELECT o.option_id, {q(COLLECTED)}, o.base_rate, o.max_rate FROM rate_options o "
             "JOIN deposit_products dp ON dp.product_id = o.product_id "
             f"WHERE dp.last_seen_on = {q(COLLECTED)} "
             "ON DUPLICATE KEY UPDATE base_rate = VALUES(base_rate), max_rate = VALUES(max_rate);")
lines.append("")
lines.append("SELECT COUNT(DISTINCT dp.product_id) AS products, COUNT(*) AS options FROM rate_options o "
             "JOIN deposit_products dp ON dp.product_id = o.product_id WHERE dp.is_active;")
OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
print(f"{OUT.relative_to(ROOT)}: 은행 {len(banks)}곳, 상품 {len(prods)}개, 금리 {len(rows)}줄")
