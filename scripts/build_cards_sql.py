"""
docs/cards_official.csv + docs/card_benefits_official.csv → sql/10_cards_official.sql

CSV가 원본이다. 값을 고칠 때는 CSV를 고치고 이 스크립트를 다시 돌린다.
    python scripts/build_cards_sql.py

입력 기준 (CSV judgment 칸에 카드마다 적어 둠)
    - 출처는 카드사 공식 페이지·상품설명서만. 비교 사이트 값은 쓰지 않는다.
    - 실적 구간이 여러 개면 가장 낮은 구간의 한도
    - 여러 업종이 나눠 쓰는 통합 한도는 넣은 카테고리 수로 나눈다 (합이 원래 한도를 넘지 않게)
    - 카테고리의 일부에만 주는 혜택(편의점만, 택시만, 스타벅스만, KB Pay만)은 뺀다
    - 시간대·요일·건당 조건이 붙은 혜택, 원 단위 할인, 바우처는 뺀다
    - '국내전체'가 있는 카드는 다른 카테고리를 (해당 적립률 − 국내전체 적립률)로 넣는다.
      VIEW가 국내전체를 총지출 전체에 더하기 때문에 그대로 넣으면 겹쳐서 계산된다.
    - 포인트·하나머니는 1점 = 1원
"""
import csv
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATEGORIES = {"교통", "통신", "커피", "쇼핑", "해외결제", "국내전체", "배달", "디지털구독", "간편결제",
              "마트/편의점", "공과금", "주유", "음식점", "뷰티/패션", "영화"}
COMPANIES = {"신한카드", "KB국민카드", "우리카드", "삼성카드", "현대카드", "롯데카드", "하나카드", "BC바로카드", "NH농협카드"}
# fin_companies에 들어갈 이름. 농협카드는 적금 우대조건(카드실적)과 이어지도록
# 금융상품한눈에 API가 쓰는 은행 이름을 그대로 쓴다 (04_categories.sql 주석과 같은 기준)
DB_NAME = {"NH농협카드": ("농협은행주식회사", "은행")}


def q(v):
    if v is None or v == "":
        return "NULL"
    return "'" + str(v).replace("\\", "\\\\").replace("'", "''") + "'"


def read(name):
    with open(ROOT / "docs" / name, encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def main():
    cards, benefits = read("cards_official.csv"), read("card_benefits_official.csv")
    errors, names = [], set()
    for c in cards:
        if c["card_name"] in names:
            errors.append(f"카드 이름 중복: {c['card_name']}")
        names.add(c["card_name"])
        if c["company"] not in COMPANIES:
            errors.append(f"{c['card_name']}: fin_companies에 없는 카드사 {c['company']}")
        if c["card_type"] not in ("신용", "체크"):
            errors.append(f"{c['card_name']}: card_type은 신용/체크")
        if not c["source_url"].startswith("https://"):
            errors.append(f"{c['card_name']}: 출처 주소 없음")
    seen = set()
    for b in benefits:
        key = (b["card_name"], b["category"])
        if b["card_name"] not in names:
            errors.append(f"혜택의 카드가 cards에 없음: {b['card_name']}")
        if b["category"] not in CATEGORIES:
            errors.append(f"{b['card_name']}: 없는 카테고리 {b['category']}")
        if key in seen:
            errors.append(f"{b['card_name']}: {b['category']} 두 줄 (한 줄로 합칠 것)")
        seen.add(key)
        rate = float(b["rate"])
        if not 0 < rate <= 100:
            errors.append(f"{b['card_name']} {b['category']}: 혜택률 {rate}")
        # 한도 없는 고율 혜택은 과대 계산의 주범이라 막는다
        if rate >= 5 and not b["monthly_limit"]:
            errors.append(f"{b['card_name']} {b['category']}: {rate}%인데 월 한도가 비어 있음")
        if len(b["description"]) > 200:
            errors.append(f"{b['card_name']} {b['category']}: description 200자 넘음")
    if errors:
        sys.exit("CSV 오류\n  " + "\n  ".join(errors))

    out = ["-- 자동 생성 파일: scripts/build_cards_sql.py (직접 고치지 말고 docs/*.csv를 고칠 것)",
           "-- 카드사 공식 페이지·상품설명서 기준. 출처는 cards.source_url, review_no",
           "-- 기존 카드 데이터(수업용, 카드고릴라 화면 기준)를 모두 지우고 다시 넣는다",
           "USE finance_db;", "SET SQL_SAFE_UPDATES = 0;", "",
           "DELETE FROM saved_combos;", "DELETE FROM card_benefits;", "DELETE FROM cards;", "",
           "-- 카드사가 아직 없으면 만든다 (이미 있으면 그대로)"]
    for co in sorted({c["company"] for c in cards}):
        name, kind = DB_NAME.get(co, (co, "카드사"))
        out.append(f"INSERT IGNORE INTO fin_companies (name, company_type) VALUES ({q(name)}, {q(kind)});")
    out.append("")
    for c in cards:
        out.append(
            "INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, "
            "source_url, review_no, data_checked_on, data_note)\n"
            f"SELECT company_id, {q(c['card_name'])}, {q(c['card_type'])}, {int(c['min_spending'])}, "
            f"{int(c['annual_fee'])}, TRUE, {q(c['source_url'])}, {q(c['review_no'])}, {q(c['checked_on'])}, "
            f"{q(c['note'][:300])}\nFROM fin_companies WHERE name = {q(DB_NAME.get(c['company'], (c['company'],))[0])};")
    out.append("")
    for b in benefits:
        out.append(
            "INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)\n"
            f"SELECT c.card_id, bc.category_id, {b['rate']}, {b['monthly_limit'] or 'NULL'}, {q(b['description'])}\n"
            f"FROM cards c JOIN benefit_categories bc ON bc.name = {q(b['category'])} "
            f"WHERE c.card_name = {q(b['card_name'])};")
    out += ["", "-- 확인: 카드 수, 혜택 수, 한도 없는 5% 이상 혜택(0이어야 함)",
            "SELECT COUNT(*) AS cards FROM cards;",
            "SELECT COUNT(*) AS benefits FROM card_benefits;",
            "SELECT COUNT(*) AS no_limit_high_rate FROM card_benefits WHERE monthly_limit IS NULL AND rate >= 5;"]
    path = ROOT / "sql" / "10_cards_official.sql"
    path.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"{path.relative_to(ROOT)}: 카드 {len(cards)}장, 혜택 {len(benefits)}줄")


if __name__ == "__main__":
    main()
