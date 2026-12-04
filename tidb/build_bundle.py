"""sql/*.sql → tidb/01_setup_all.sql (TiDB SQL Editor에 한 번에 붙여넣는 파일)
    python tidb/build_bundle.py
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
S = ROOT / "sql"


def body(name):
    t = (S / name).read_text(encoding="utf-8")
    return re.sub(r"^SET SQL_SAFE_UPDATES.*$\n?", "", t, flags=re.M)   # TiDB에서 필요 없음


pref_types = (S / "03_pref_conditions.sql").read_text(encoding="utf-8").split("-- ===== 2.")[0]
pref_types = pref_types.split("-- 이름으로 번호 찾아 두기")[0]
parts = [("01_schema.sql", "표 13개"), ("04_categories.sql", "카드사·혜택 카테고리"),
         (None, "적금 우대조건 유형 (03_pref_conditions.sql 앞부분)"),
         ("06_card_images.sql", "카드 이미지 출처 컬럼"), ("07_finlife_fields.sql", "적금 API 추가 컬럼"),
         ("09_card_sources.sql", "카드 출처 컬럼, 공과금 제외 표시"), ("02_views.sql", "계산 VIEW 4개 (09 다음)"),
         ("10_cards_official.sql", "카드 (공식 출처)")]
out = ["-- =====================================================================",
       "-- TiDB Cloud SQL Editor에 통째로 붙여넣고 Run (Ctrl+Shift+Enter: 전체 실행)",
       "-- 순서: 표 → 기준 데이터 → 컬럼 추가 → VIEW → 카드",
       "-- 적금은 이 다음에 내 컴퓨터에서 scripts/load_finlife.py를 TiDB로 돌려서 넣고,",
       "-- 그다음 sql/03b_pref_conditions_portable.sql을 SQL Editor에서 실행한다.",
       "-- 자동 생성: tidb/build_bundle.py",
       "-- =====================================================================", ""]
for f, label in parts:
    out.append(f"\n-- #################### {label} ({f or '03 일부'}) ####################\n")
    out.append(body(f) if f else pref_types)
out.append("""
-- #################### 확인 ####################
SELECT 'cards' AS table_name, COUNT(*) AS row_count FROM finance_db.cards
UNION ALL SELECT 'card_benefits', COUNT(*) FROM finance_db.card_benefits
UNION ALL SELECT 'benefit_categories', COUNT(*) FROM finance_db.benefit_categories
UNION ALL SELECT 'fin_companies', COUNT(*) FROM finance_db.fin_companies;
""")
(ROOT / "tidb" / "01_setup_all.sql").write_text("\n".join(out), encoding="utf-8")
print("tidb/01_setup_all.sql")
