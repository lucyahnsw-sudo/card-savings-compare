"""
내금리 MVP 서버 (Flask + MySQL finance_db)

실행 (내 컴퓨터)
    pip install -r requirements.txt
    python app/server.py
    → 브라우저에서 http://localhost:5000

실행 (배포)
    gunicorn --chdir app -b 0.0.0.0:$PORT -w 2 server:app
    debug는 FLASK_DEBUG=1일 때만 켜진다. 서버에서는 절대 켜지 않는다.

DB 접속 정보는 저장소 루트의 .env에서 읽는다 (MYSQL_HOST, MYSQL_USER, MYSQL_PASSWORD).

로그인 없이 계산하는 방법
    요청마다 트랜잭션을 열고 users / user_spending / user_conditions에 게스트 1명을 넣은 뒤
    VIEW(v_card_benefit, v_my_rate)로 계산하고, 끝나면 ROLLBACK 한다.
    같은 트랜잭션 안에서는 방금 넣은 행이 VIEW에 보이고, ROLLBACK 하면 DB에는 아무것도 남지 않는다.
"""
import logging
import os
import time
import uuid
from contextlib import contextmanager
from pathlib import Path

import pymysql
from flask import Flask, abort, jsonify, request, send_from_directory
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address
from werkzeug.middleware.proxy_fix import ProxyFix

ROOT = Path(__file__).resolve().parent.parent
STATIC = Path(__file__).resolve().parent / "static"


def load_env(path=ROOT / ".env"):
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if line and not line.startswith("#") and "=" in line:
                key, value = line.split("=", 1)
                os.environ.setdefault(key.strip(), value.strip().strip('"').strip("'"))


load_env()
DB = dict(host=os.environ.get("MYSQL_HOST", "localhost"),
          user=os.environ.get("MYSQL_USER", "root"),
          password=os.environ.get("MYSQL_PASSWORD", ""),
          database=os.environ.get("MYSQL_DATABASE", "finance_db"),
          charset="utf8mb4",
          cursorclass=pymysql.cursors.DictCursor,
          connect_timeout=5)
# Cloud Run + Cloud SQL은 소켓으로 붙는다: MYSQL_UNIX_SOCKET=/cloudsql/프로젝트:리전:인스턴스
if os.environ.get("MYSQL_UNIX_SOCKET"):
    DB["unix_socket"] = os.environ["MYSQL_UNIX_SOCKET"]
# TiDB Cloud는 포트 4000에 TLS 접속이 필수다: MYSQL_PORT=4000, MYSQL_SSL=1
if os.environ.get("MYSQL_PORT"):
    DB["port"] = int(os.environ["MYSQL_PORT"])
if os.environ.get("MYSQL_SSL") == "1":
    import certifi  # requests와 함께 설치되어 있다
    DB["ssl"] = {"ca": os.environ.get("MYSQL_SSL_CA") or certifi.where()}

# 화면에서 직접 고르지 않는 조건 유형
HIDDEN_TYPES = ("급여이체", "카드실적", "기타")
LOW_SPEND_SHARE = 0.5      # 실적을 채우는 카드가 절반이 안 되면 '지출이 적을 때' 화면
PER_CARD_LIMIT = 2         # 결과 목록에서 같은 카드는 최대 2번까지

# 입력값 상한: 이보다 크면 잘못 넣은 값으로 본다 (INT 범위도 넘지 않게)
MAX_SPEND = 100_000_000      # 소비처 한 곳 월 1억 원
MAX_SAVING = 100_000_000     # 적금 월 1억 원
MAX_CONDITIONS = 20

app = Flask(__name__, static_folder=None)
app.config["MAX_CONTENT_LENGTH"] = 16 * 1024          # 요청 본문 16KB까지
# Cloud Run 같은 프록시 뒤에서 실제 접속 IP를 읽기 위해
app.wsgi_app = ProxyFix(app.wsgi_app, x_for=1, x_proto=1)
log = logging.getLogger("naegeumri")

# 같은 IP에서 계산 요청을 너무 자주 보내면 막는다.
# 기본 저장소는 메모리라서 서버(인스턴스)마다 따로 센다. 여러 대로 늘리면 RATELIMIT_STORAGE_URI에 Redis 주소를 넣는다.
limiter = Limiter(get_remote_address, app=app,
                  storage_uri=os.environ.get("RATELIMIT_STORAGE_URI", "memory://"),
                  default_limits=[])


@contextmanager
def connect():
    conn = pymysql.connect(**DB)
    try:
        yield conn
    finally:
        conn.close()


def num(v):
    """DECIMAL → float, None은 그대로"""
    return None if v is None else float(v)


# ---------------------------------------------------------------- 화면용 기준 데이터
@app.get("/api/meta")
def meta():
    with connect() as conn, conn.cursor() as cur:
        cur.execute("SELECT category_id AS id, name FROM benefit_categories "
                    "WHERE name <> '국내전체' ORDER BY category_id")
        categories = cur.fetchall()

        # 적금을 파는 은행만
        cur.execute("""
            SELECT DISTINCT f.company_id AS id, f.name
            FROM fin_companies f
            JOIN deposit_products dp ON dp.company_id = f.company_id AND dp.is_active
            WHERE f.company_type = '은행'
            ORDER BY f.name""")
        banks = cur.fetchall()

        cur.execute(f"""
            SELECT type_id AS id, name FROM pref_condition_types
            WHERE name NOT IN ({','.join(['%s'] * len(HIDDEN_TYPES))})
            ORDER BY type_id""", HIDDEN_TYPES)
        conditions = cur.fetchall()

        cur.execute("""
            SELECT o.save_term AS term, COUNT(DISTINCT o.product_id) AS products
            FROM rate_options o
            JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active
            WHERE o.rsrv_type = '정액'
            GROUP BY o.save_term ORDER BY o.save_term""")
        terms = cur.fetchall()

        # 금리 기준일: 수집 스크립트가 마지막으로 받은 날
        cur.execute("SELECT MAX(collected_on) AS d FROM rate_history")
        as_of = cur.fetchone()["d"]

    return jsonify(categories=categories, banks=banks, conditions=conditions, terms=terms,
                   rates_as_of=as_of.isoformat() if as_of else None)


_valid = {"at": 0, "ids": None}


def valid_ids():
    """화면에 보여주는 id 목록 (10분 캐시). 이 목록에 없는 id는 입력 오류로 돌려보낸다."""
    if _valid["ids"] and time.time() - _valid["at"] < 600:
        return _valid["ids"]
    with connect() as conn, conn.cursor() as cur:
        cur.execute("SELECT category_id AS id FROM benefit_categories WHERE name <> '국내전체'")
        categories = {r["id"] for r in cur.fetchall()}
        cur.execute("SELECT DISTINCT dp.company_id AS id FROM deposit_products dp WHERE dp.is_active")
        banks = {r["id"] for r in cur.fetchall()}
        cur.execute(f"SELECT type_id AS id FROM pref_condition_types "
                    f"WHERE name NOT IN ({','.join(['%s'] * len(HIDDEN_TYPES))})", HIDDEN_TYPES)
        conditions = {r["id"] for r in cur.fetchall()}
        cur.execute("""SELECT DISTINCT o.save_term AS id FROM rate_options o
                       JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active
                       WHERE o.rsrv_type = '정액'""")
        terms = {r["id"] for r in cur.fetchall()}
    _valid.update(at=time.time(), ids=dict(categories=categories, banks=banks,
                                            conditions=conditions, terms=terms))
    return _valid["ids"]


# ---------------------------------------------------------------- 입력 검사
class InputError(Exception):
    pass


def to_int(v, what):
    """숫자나 숫자 문자열만 정수로 바꾼다. True, 1.5, 'abc' 같은 값은 입력 오류."""
    if isinstance(v, bool):
        raise InputError(f"{what} 값이 올바르지 않아요")
    if isinstance(v, int):
        return v
    if isinstance(v, str) and v.strip().isdigit():
        return int(v.strip())
    if isinstance(v, float) and v.is_integer():
        return int(v)
    raise InputError(f"{what} 값이 올바르지 않아요")


def read_input(body):
    if not isinstance(body, dict):
        raise InputError("요청 형식이 올바르지 않아요")
    ids = valid_ids()

    raw_spending = body.get("spending") or {}
    if not isinstance(raw_spending, dict) or len(raw_spending) > len(ids["categories"]):
        raise InputError("지출 입력 형식이 올바르지 않아요")
    spending = {}
    for k, v in raw_spending.items():
        cat = to_int(k, "소비처")
        if cat not in ids["categories"]:
            raise InputError("없는 소비처예요")
        amount = to_int(v or 0, "지출 금액")
        if not 0 <= amount <= MAX_SPEND:
            raise InputError("지출 금액은 0원부터 1억 원까지 넣을 수 있어요")
        if amount:
            spending[cat] = amount
    if not spending:
        raise InputError("지출을 한 곳 이상 입력해 주세요")

    saving = to_int(body.get("monthly_saving") or 0, "납입액")
    if saving < 10000:
        raise InputError("매달 1만 원 이상 입력해 주세요")
    if saving > MAX_SAVING:
        raise InputError("납입액은 1억 원까지 넣을 수 있어요")

    term = to_int(body.get("term") or 0, "저축 기간")
    if term not in ids["terms"]:
        raise InputError("저축 기간을 골라 주세요")

    bank = body.get("salary_bank_id")
    bank = to_int(bank, "월급 통장") if bank else None
    if bank is not None and bank not in ids["banks"]:
        raise InputError("없는 은행이에요")

    raw_conditions = body.get("conditions") or []
    if not isinstance(raw_conditions, list) or len(raw_conditions) > MAX_CONDITIONS:
        raise InputError("우대조건 입력 형식이 올바르지 않아요")
    conditions = {to_int(x, "우대조건") for x in raw_conditions}
    if not conditions <= ids["conditions"]:
        raise InputError("없는 우대조건이에요")
    return dict(spending=spending, saving=saving, term=term, bank=bank, conditions=sorted(conditions))


def insert_guest(cur, inp):
    """게스트 회원 1명과 지출·조건을 넣고 user_id를 돌려준다 (호출한 쪽에서 ROLLBACK)"""
    cur.execute("INSERT INTO users (email, nickname, monthly_saving) VALUES (%s, '게스트', %s)",
                (f"guest-{uuid.uuid4().hex}@guest.local", inp["saving"]))
    user_id = cur.lastrowid

    cur.executemany("INSERT INTO user_spending (user_id, category_id, monthly_amount) VALUES (%s, %s, %s)",
                    [(user_id, c, a) for c, a in inp["spending"].items()])

    rows = []
    if inp["bank"]:
        cur.execute("SELECT type_id FROM pref_condition_types WHERE name = '급여이체'")
        rows.append((user_id, cur.fetchone()["type_id"], inp["bank"]))
    # 나머지 조건은 '어느 은행이든 가능'으로 저장 (company_id NULL)
    rows += [(user_id, t, None) for t in inp["conditions"]]
    if rows:
        cur.executemany("INSERT INTO user_conditions (user_id, type_id, company_id) VALUES (%s, %s, %s)", rows)
    return user_id


# ---------------------------------------------------------------- 결과 목록
RANK_SQL = """
SELECT c.card_id, c.card_name, c.card_type, c.annual_fee, c.min_spending,
       cc.name AS card_company, {image_col} AS image_url,
       o.option_id, o.save_term, o.intr_rate_type, o.base_rate, o.max_rate,
       dp.product_id, dp.product_name, dp.max_limit, dp.join_member, bank.name AS bank,
       r.my_rate, cb.card_benefit,
       LEAST(%(saving)s, IFNULL(dp.max_limit, %(saving)s)) AS applied_saving,
       LEAST(%(saving)s, IFNULL(dp.max_limit, %(saving)s))
         * r.my_rate * o.save_term * (o.save_term + 1) / 2 * 0.846 / 1200 AS interest  -- 나눗셈을 맨 뒤에 둬야 소수점이 잘리지 않는다
FROM v_my_rate r
JOIN cards c             ON c.card_id = r.card_id
JOIN fin_companies cc    ON cc.company_id = c.company_id
JOIN rate_options o      ON o.option_id = r.option_id
JOIN deposit_products dp ON dp.product_id = o.product_id
JOIN fin_companies bank  ON bank.company_id = dp.company_id
JOIN v_card_benefit cb   ON cb.user_id = r.user_id AND cb.card_id = r.card_id
WHERE r.user_id = %(user_id)s
  AND o.save_term = %(term)s
  AND o.rsrv_type = '정액'
  AND NOT dp.pref_review_needed   -- 은행이 우대조건을 바꿨는데 아직 다시 정리 안 한 상품은 뺀다
"""


_image_col = None


def image_col(cur):
    """sql/06_card_images.sql을 실행했으면 c.image_url, 아니면 NULL"""
    global _image_col
    if _image_col is None:
        cur.execute("SELECT COUNT(*) AS n FROM information_schema.columns "
                    "WHERE table_schema = DATABASE() AND table_name = 'cards' AND column_name = 'image_url'")
        _image_col = "c.image_url" if cur.fetchone()["n"] else "NULL"
    return _image_col


def shape_combo(row, term):
    fee_month = row["annual_fee"] / 12
    interest = float(row["interest"])
    card_benefit = float(row["card_benefit"])
    return dict(
        card_id=row["card_id"], card_name=row["card_name"], card_company=row["card_company"],
        card_type=row["card_type"], image_url=row.get("image_url"), annual_fee=row["annual_fee"], min_spending=row["min_spending"],
        option_id=row["option_id"], product_id=row["product_id"], product_name=row["product_name"],
        bank=row["bank"], term=row["save_term"],
        max_limit=row["max_limit"], applied_saving=int(row["applied_saving"]),
        join_member=row["join_member"], intr_rate_type=row["intr_rate_type"],
        base_rate=num(row["base_rate"]), max_rate=num(row["max_rate"]), my_rate=num(row["my_rate"]),
        card_benefit=round(card_benefit), fee_month=round(fee_month),
        interest=round(interest), interest_month=round(interest / term),
        monthly_gain=round(card_benefit - fee_month + interest / term),
    )


@app.post("/api/calc")
@limiter.limit(os.environ.get("CALC_RATE_LIMIT", "20 per minute"))
def calc():
    try:
        inp = read_input(request.get_json(force=True, silent=True))
    except InputError as e:
        return jsonify(error=str(e)), 400

    with connect() as conn:
        try:
            with conn.cursor() as cur:
                conn.begin()
                user_id = insert_guest(cur, inp)
                total = sum(inp["spending"].values())

                cur.execute(RANK_SQL.replace("{image_col}", image_col(cur)), dict(user_id=user_id, term=inp["term"], saving=inp["saving"]))
                rows = [shape_combo(r, inp["term"]) for r in cur.fetchall()]

                # 실적을 채우는 카드 비율
                cur.execute("SELECT COUNT(*) AS n, SUM(min_spending <= %s) AS ok FROM cards WHERE is_active", (total,))
                share = cur.fetchone()
                share = float(share["ok"] or 0) / share["n"] if share["n"] else 0

                # 실적 조건 없는 카드 (지출이 적을 때 화면)
                cur.execute("""
                    SELECT c.card_id, c.card_name, c.annual_fee, cb.card_benefit
                    FROM v_card_benefit cb JOIN cards c ON c.card_id = cb.card_id
                    WHERE cb.user_id = %s AND c.min_spending = 0""", (user_id,))
                no_min_cards = sorted(
                    [dict(card_id=r["card_id"], card_name=r["card_name"],
                          card_benefit=round(float(r["card_benefit"])),
                          fee_month=round(r["annual_fee"] / 12),
                          net=round(float(r["card_benefit"]) - r["annual_fee"] / 12)) for r in cur.fetchall()],
                    key=lambda x: -x["net"])
                # 연회비가 혜택보다 큰 카드는 '지출이 적을 때' 추천에서 뺀다
                no_min_cards = [x for x in no_min_cards if x["net"] > 0]

                # 실적 조건을 채우려면 더 써야 하는 금액: 지금 못 채운 카드 중 가장 낮은 기준
                cur.execute("SELECT MIN(min_spending) AS m FROM cards WHERE is_active AND min_spending > %s", (total,))
                next_min = cur.fetchone()["m"]

                # 다른 기간 (맞는 조합이 없을 때 안내용)
                cur.execute("""
                    SELECT DISTINCT o.save_term FROM rate_options o
                    JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active
                    WHERE o.rsrv_type = '정액' ORDER BY o.save_term""")
                other_terms = [r["save_term"] for r in cur.fetchall() if r["save_term"] != inp["term"]]
        finally:
            conn.rollback()   # 게스트 데이터는 남기지 않는다

    rows.sort(key=lambda x: -x["monthly_gain"])
    combos, seen_pair, per_card = [], set(), {}
    for r in rows:
        pair = (r["card_id"], r["product_id"])
        if pair in seen_pair or per_card.get(r["card_id"], 0) >= PER_CARD_LIMIT:
            continue
        seen_pair.add(pair)
        per_card[r["card_id"]] = per_card.get(r["card_id"], 0) + 1
        combos.append(r)
        if len(combos) == 20:
            break

    status = "ok"
    if not combos:
        status = "no_result"
    elif share < LOW_SPEND_SHARE:
        status = "low_spend"

    return jsonify(status=status, total_spending=total, card_share=round(share, 2),
                   input=dict(term=inp["term"], monthly_saving=inp["saving"]),
                   combos=combos, no_min_cards=no_min_cards[:5],
                   other_terms=other_terms,
                   needed_spending=(next_min - total) if next_min else 0)


# ---------------------------------------------------------------- 조합 상세
@app.post("/api/detail")
@limiter.limit(os.environ.get("CALC_RATE_LIMIT", "20 per minute"))
def detail():
    body = request.get_json(force=True, silent=True)
    try:
        inp = read_input(body)
        card_id = to_int(body.get("card_id"), "카드")
        option_id = to_int(body.get("option_id"), "적금")
    except InputError as e:
        return jsonify(error=str(e)), 400

    with connect() as conn:
        try:
            with conn.cursor() as cur:
                conn.begin()
                user_id = insert_guest(cur, inp)
                total = sum(inp["spending"].values())

                cur.execute(RANK_SQL.replace("{image_col}", image_col(cur)) + " AND r.card_id = %(card_id)s AND r.option_id = %(option_id)s",
                            dict(user_id=user_id, term=inp["term"], saving=inp["saving"],
                                 card_id=card_id, option_id=option_id))
                row = cur.fetchone()
                if not row:
                    return jsonify(error="조합을 찾지 못했어요"), 404
                combo = shape_combo(row, inp["term"])
                cur.execute("SELECT base_spending FROM v_user_total WHERE user_id = %s", (user_id,))
                base_total = int(cur.fetchone()["base_spending"])

                # 카드 혜택: 카테고리별
                cur.execute("""
                    SELECT bc.name AS category, b.rate, b.monthly_limit, b.description,
                           CASE WHEN bc.name = '국내전체' THEN %(base_total)s ELSE IFNULL(s.monthly_amount, 0) END AS spend
                    FROM card_benefits b
                    JOIN benefit_categories bc ON bc.category_id = b.category_id
                    LEFT JOIN user_spending s ON s.category_id = b.category_id AND s.user_id = %(user_id)s
                    WHERE b.card_id = %(card_id)s
                    ORDER BY spend DESC, b.benefit_id""", dict(base_total=base_total, user_id=user_id, card_id=card_id))
                met_min = total >= row["min_spending"]
                rows_b = cur.fetchall()
                # 다른 카테고리 혜택률은 '국내전체' 기본률을 뺀 값으로 저장돼 있다(겹침 방지).
                # 화면에는 카드사가 안내하는 실제 혜택률(저장값 + 기본률)을 보여준다.
                base = next((float(b["rate"]) for b in rows_b if b["category"] == "국내전체"), 0.0)
                benefits = []
                for b in rows_b:
                    raw = b["spend"] * float(b["rate"]) / 100
                    amount = min(raw, b["monthly_limit"]) if b["monthly_limit"] is not None else raw
                    shown = float(b["rate"]) if b["category"] == "국내전체" else float(b["rate"]) + base
                    benefits.append(dict(category=b["category"], rate=round(shown, 2), stored_rate=num(b["rate"]),
                                         base_included=b["category"] != "국내전체" and base > 0,
                                         spend=int(b["spend"]),
                                         limit=b["monthly_limit"], description=b["description"],
                                         amount=round(amount) if met_min else 0))

                # 적금 우대조건: 하나씩 충족 여부
                cur.execute("""
                    SELECT ty.name AS type, pc.bonus_rate, pc.description, pc.required_amount,
                           card_co.name AS card_company,
                           CASE
                             WHEN ty.name = '카드실적' THEN
                               (pc.card_company_id = c.company_id AND %(total)s >= IFNULL(pc.required_amount, 0))
                             ELSE EXISTS (SELECT 1 FROM user_conditions uc
                                          WHERE uc.user_id = %(user_id)s AND uc.type_id = pc.type_id
                                            AND (uc.company_id = dp.company_id OR uc.company_id IS NULL))
                           END AS met
                    FROM product_pref_conditions pc
                    JOIN pref_condition_types ty ON ty.type_id = pc.type_id
                    JOIN deposit_products dp     ON dp.product_id = pc.product_id
                    JOIN cards c                 ON c.card_id = %(card_id)s
                    LEFT JOIN fin_companies card_co ON card_co.company_id = pc.card_company_id
                    WHERE pc.product_id = %(product_id)s
                    ORDER BY met DESC, pc.bonus_rate DESC, pc.pc_id""",
                            dict(total=total, user_id=user_id, card_id=card_id, product_id=row["product_id"]))
                conditions = [dict(type=c["type"], bonus_rate=num(c["bonus_rate"]), description=c["description"],
                                   required_amount=c["required_amount"], card_company=c["card_company"],
                                   met=bool(c["met"])) for c in cur.fetchall()]
        finally:
            conn.rollback()

    return jsonify(combo=combo, total_spending=total, met_min_spending=met_min,
                   base_rate=base, benefits=benefits, conditions=conditions)


# ---------------------------------------------------------------- 오류 응답
# 화면에는 짧은 문구만 보내고, 자세한 내용(SQL, 표 이름)은 서버 로그에만 남긴다
@app.errorhandler(pymysql.MySQLError)
def db_error(e):
    log.exception("DB 오류")
    return jsonify(error="잠시 후 다시 시도해 주세요"), 503


@app.errorhandler(413)
def too_large(e):
    return jsonify(error="요청이 너무 커요"), 413


@app.errorhandler(429)
def too_many(e):
    return jsonify(error="요청이 많아요. 1분 뒤에 다시 해 주세요"), 429


@app.errorhandler(500)
def server_error(e):
    log.exception("서버 오류")
    return jsonify(error="잠시 후 다시 시도해 주세요"), 500


@app.get("/healthz")
def healthz():
    return "ok"


# ---------------------------------------------------------------- 정적 파일
STATIC_FILES = {"app.js", "style.css", "card-images.js"}


@app.get("/")
def index():
    return send_from_directory(STATIC, "index.html")


@app.get("/<path:name>")
def static_files(name):
    if name not in STATIC_FILES:
        abort(404)
    return send_from_directory(STATIC, name)


if __name__ == "__main__":
    # 기본은 내 컴퓨터에서만 열림. 같은 와이파이 휴대폰으로 보려면 HOST=0.0.0.0
    app.run(host=os.environ.get("HOST", "127.0.0.1"), port=int(os.environ.get("PORT", 5000)),
            debug=os.environ.get("FLASK_DEBUG") == "1")
