"""앱의 결과 계산(server.ts RANK_SQL + 연회비 ÷ 12)을 로컬 DB에서 그대로 돌려 입력값별 1위 조합을 비교한다.

사용: python scripts/simulate_combos.py '{"spending":{"교통":80000},"saving":300000,"term":12,"bank":null,"conds":[]}' 5
"""
import json, os, subprocess, sys

SOCK = os.environ.get("MYSQL_SOCKET", "/tmp/mdb/sock")  # 로컬 MariaDB 소켓

RANK_SQL = """
SELECT c.card_name, cc.name, c.annual_fee, c.min_spending, dp.product_name, bank.name, o.save_term,
       o.base_rate, o.max_rate, r.my_rate, cb.card_benefit,
       LEAST({saving}, IFNULL(dp.max_limit, {saving})) * r.my_rate * o.save_term * (o.save_term + 1) / 2 * 0.846 / 1200
FROM v_my_rate r
JOIN cards c ON c.card_id = r.card_id
JOIN fin_companies cc ON cc.company_id = c.company_id
JOIN rate_options o ON o.option_id = r.option_id
JOIN deposit_products dp ON dp.product_id = o.product_id
JOIN fin_companies bank ON bank.company_id = dp.company_id
JOIN v_card_benefit cb ON cb.user_id = r.user_id AND cb.card_id = r.card_id
WHERE r.user_id = @u AND o.save_term = {term} AND o.rsrv_type = '정액' AND NOT dp.pref_review_needed;
"""


def run(spending, saving, term, bank, conds):
    sql = ["START TRANSACTION;",
           f"INSERT INTO users (email, nickname, monthly_saving) VALUES (CONCAT('sim-', UUID()), 'sim', {saving});",
           "SET @u = LAST_INSERT_ID();"]
    for cat, amt in spending.items():
        sql.append(f"INSERT INTO user_spending VALUES (@u, (SELECT category_id FROM benefit_categories WHERE name='{cat}'), {amt});")
    if bank:
        sql.append(f"INSERT INTO user_conditions (user_id, type_id, company_id) VALUES (@u, 1, (SELECT company_id FROM fin_companies WHERE name='{bank}'));")
    for t in conds:
        sql.append(f"INSERT INTO user_conditions (user_id, type_id, company_id) VALUES (@u, (SELECT type_id FROM pref_condition_types WHERE name='{t}'), NULL);")
    sql.append(RANK_SQL.format(saving=saving, term=term))
    sql.append("ROLLBACK;")
    out = subprocess.run(["mysql", "-S", SOCK, "-uroot", "--default-character-set=utf8mb4", "-N", "-B", "finance_db"],
                         input="\n".join(sql), capture_output=True, text=True, check=True).stdout
    rows = []
    for line in out.strip().splitlines():
        f = line.split("\t")
        card, cardco, fee, minsp, prod, bankn, t, base, mx, my, ben, intr = f
        fee, ben, intr = int(fee), float(ben), float(intr)
        rows.append(dict(card=card, cardco=cardco, fee=fee, min=int(minsp), product=prod, bank=bankn,
                         base=float(base), max=float(mx), my=float(my), benefit=ben,
                         interest=round(intr), gain=round(ben - fee / 12 + intr / int(t))))
    rows.sort(key=lambda r: -r["gain"])
    return rows


if __name__ == "__main__":
    args = json.loads(sys.argv[1])
    rows = run(**args)
    for r in rows[: int(sys.argv[2]) if len(sys.argv) > 2 else 5]:
        print(json.dumps(r, ensure_ascii=False))
