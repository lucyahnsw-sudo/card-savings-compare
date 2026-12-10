"""
sql/03_pref_conditions.sql(내 로컬 DB의 product_id 번호를 그대로 씀)
→ sql/03b_pref_conditions_portable.sql(은행 이름 + 상품 이름으로 찾음)

TiDB처럼 적금을 새로 받아 넣은 DB에서는 product_id 번호가 달라지므로 03b를 쓴다.
    python scripts/make_portable_pref.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
src = (ROOT / "sql" / "03_pref_conditions.sql").read_text(encoding="utf-8")

# 주석 "-- [1] 우리은행 우리SUPER주거래적금" → 번호: (은행 키워드, 상품 이름)
BANK_KEY = {"우리은행": "우리", "광주은행": "광주", "제주은행": "제주", "경남은행": "경남",
            "KB국민은행": "국민", "신한은행": "신한", "농협은행": "농협", "수협은행": "수협"}
products = {}
for num, bank, rest in re.findall(r"^-- \[(\d+)\] (\S+) (.+)$", src, flags=re.M):
    if bank not in BANK_KEY:
        continue
    name = re.split(r" \(| —", rest)[0].strip()
    products[int(num)] = (BANK_KEY[bank], name)

# 같은 이름의 상품(정액·자유적립식)은 한 번의 INSERT ... SELECT로 둘 다 들어가므로 뒤쪽 번호는 건너뛴다
seen, skip = {}, set()
for num, key in sorted(products.items()):
    if key in seen.values():
        skip.add(num)
    seen[num] = key

head = src.split("-- ===== 2.")[0]
body = src.split("INSERT INTO product_pref_conditions", 1)[1]
rows = re.findall(r"^\((\d+),\s*(@\w+),\s*([\d.]+),\s*(@\w+|NULL),\s*(\d+|NULL),\s*('(?:[^']|'')*')\)", body, flags=re.M)

out = [head.rstrip(), "",
       "-- 자동 생성: scripts/make_portable_pref.py (03_pref_conditions.sql의 product_id 번호 대신 상품 이름으로 찾음)",
       "-- 상품 이름은 공백을 빼고 비교한다. 이름이 같은 상품(정액/자유적립식)은 둘 다 조건이 붙는다.", ""]
names = sorted({products[n] for n in products if n not in skip})
out.append("-- ===== 2. 다시 실행할 때를 위해 이 상품들의 기존 조건 삭제 =====")
out.append("DELETE pc FROM product_pref_conditions pc JOIN deposit_products dp ON dp.product_id = pc.product_id\n"
           "JOIN fin_companies f ON f.company_id = dp.company_id WHERE " +
           "\n   OR ".join(f"(f.name LIKE '%{b}%' AND REPLACE(dp.product_name, ' ', '') = '{n.replace(' ', '')}')"
                         for b, n in names) + ";")
out.append("")
out.append("-- ===== 3. 우대조건 넣기 =====")
for num, typ, bonus, card, req, desc in rows:
    num = int(num)
    if num in skip or num not in products:
        continue
    b, n = products[num]
    out.append("INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)\n"
               f"SELECT dp.product_id, {typ}, {bonus}, {card}, {req}, {desc}\n"
               "FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id\n"
               f"WHERE f.name LIKE '%{b}%' AND REPLACE(dp.product_name, ' ', '') = '{n.replace(' ', '')}';")
out += ["", "-- ===== 4. 확인: 조건이 하나도 안 붙은 상품이 있으면 이름이 API와 다른 것 =====",
        "SELECT x.bank, x.name, COUNT(pc.pc_id) AS conditions FROM ("]
out.append("\n  UNION ALL ".join(f"SELECT '{b}' AS bank, '{n}' AS name" for b, n in names))
out += [") x LEFT JOIN fin_companies f ON f.name LIKE CONCAT('%', x.bank, '%')",
        "LEFT JOIN deposit_products dp ON dp.company_id = f.company_id AND REPLACE(dp.product_name, ' ', '') = REPLACE(x.name, ' ', '')",
        "LEFT JOIN product_pref_conditions pc ON pc.product_id = dp.product_id",
        "GROUP BY x.bank, x.name ORDER BY conditions;"]
(ROOT / "sql" / "03b_pref_conditions_portable.sql").write_text("\n".join(out) + "\n", encoding="utf-8")
print(f"상품 {len(names)}개, 조건 {sum(1 for r in rows if int(r[0]) not in skip)}줄 (건너뛴 번호 {sorted(skip)})")
