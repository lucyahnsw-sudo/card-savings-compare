-- =====================================================================
-- 실제 적금 13개의 우대조건 원문을 한 줄씩 쪼개서 product_pref_conditions에 넣기
-- 원문: 금융상품한눈에 API pref_text (2026-10-16 수집)
-- product_id는 내 finance_db 번호 그대로 사용
-- 여러 번 실행해도 되도록 이 상품들의 조건을 먼저 지우고 다시 넣음
-- =====================================================================
USE finance_db;

-- ===== 1. 필요한 조건 유형 · 카드사 준비 (이미 있으면 건너뜀) =====
INSERT IGNORE INTO pref_condition_types (name) VALUES
('급여이체'), ('카드실적'), ('자동이체'), ('첫거래'), ('비대면가입'), ('마케팅동의'),
('청약보유'),   -- 주택청약 · 펀드 보유
('기타');       -- 관광지 인증, 목표금액 달성처럼 유형으로 묶기 어려운 조건

INSERT IGNORE INTO fin_companies (name, company_type, group_name) VALUES
('신한카드',   '카드사', '신한'),
('KB국민카드', '카드사', 'KB'),
('우리카드',   '카드사', '우리');

-- 이름으로 번호 찾아 두기 (번호를 외우지 않아도 되게)
SET @salary   = (SELECT type_id FROM pref_condition_types WHERE name = '급여이체');
SET @card     = (SELECT type_id FROM pref_condition_types WHERE name = '카드실적');
SET @autopay  = (SELECT type_id FROM pref_condition_types WHERE name = '자동이체');
SET @first    = (SELECT type_id FROM pref_condition_types WHERE name = '첫거래');
SET @online   = (SELECT type_id FROM pref_condition_types WHERE name = '비대면가입');
SET @mkt      = (SELECT type_id FROM pref_condition_types WHERE name = '마케팅동의');
SET @sub      = (SELECT type_id FROM pref_condition_types WHERE name = '청약보유');
SET @etc      = (SELECT type_id FROM pref_condition_types WHERE name = '기타');

-- 카드실적 조건이 가리킬 카드사
-- 지방은행 · 농협 · 수협 · 케이뱅크는 은행이 직접 카드를 발급하므로 은행 자신을 가리킴
SET @shinhan_card = (SELECT company_id FROM fin_companies WHERE name = '신한카드');
SET @kb_card      = (SELECT company_id FROM fin_companies WHERE name = 'KB국민카드');
SET @woori_card   = (SELECT company_id FROM fin_companies WHERE name = '우리카드');
SET @kyongnam     = (SELECT company_id FROM fin_companies WHERE name = '경남은행');
SET @gwangju      = (SELECT company_id FROM fin_companies WHERE name = '광주은행');
SET @nh           = (SELECT company_id FROM fin_companies WHERE name = '농협은행주식회사');
SET @suhyup       = (SELECT company_id FROM fin_companies WHERE name = '수협은행');
SET @jeju         = (SELECT company_id FROM fin_companies WHERE name = '제주은행');

-- 자동 생성: scripts/make_portable_pref.py (03_pref_conditions.sql의 product_id 번호 대신 상품 이름으로 찾음)
-- 상품 이름은 공백을 빼고 비교한다. 이름이 같은 상품(정액/자유적립식)은 둘 다 조건이 붙는다.

-- ===== 2. 다시 실행할 때를 위해 이 상품들의 기존 조건 삭제 =====
DELETE pc FROM product_pref_conditions pc JOIN deposit_products dp ON dp.product_id = pc.product_id
JOIN fin_companies f ON f.company_id = dp.company_id WHERE (f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '오면우대!하면우대!정기적금')
   OR (f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금')
   OR (f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '여행스케치_남도투어적금')
   OR (f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '해피라이프_여행스케치적금V')
   OR (f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금')
   OR (f.name LIKE '%농협%' AND REPLACE(dp.product_name, ' ', '') = 'NH직장인월복리적금')
   OR (f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금')
   OR (f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh해양플라스틱Zero!적금')
   OR (f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금')
   OR (f.name LIKE '%우리%' AND REPLACE(dp.product_name, ' ', '') = '우리SUPER주거래적금')
   OR (f.name LIKE '%제주%' AND REPLACE(dp.product_name, ' ', '') = 'MZ플랜적금');

-- ===== 3. 우대조건 넣기 =====
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @salary, 0.70, NULL, NULL, '급여/연금 이체 (계약기간 1/2 이상)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%우리%' AND REPLACE(dp.product_name, ' ', '') = '우리SUPER주거래적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @autopay, 0.30, NULL, NULL, '공과금 자동이체 출금'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%우리%' AND REPLACE(dp.product_name, ' ', '') = '우리SUPER주거래적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.30, @woori_card, 100000, '우리카드 신용/체크 결제 10만원 이상'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%우리%' AND REPLACE(dp.product_name, ' ', '') = '우리SUPER주거래적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.10, NULL, NULL, '마케팅 동의(전화·SMS) 만기까지 유지'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%우리%' AND REPLACE(dp.product_name, ' ', '') = '우리SUPER주거래적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.50, NULL, NULL, '여행스케치외화적금V 동일자 가입'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '해피라이프_여행스케치적금V';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.20, NULL, NULL, '해지원금 500만원 이상 (최고)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '해피라이프_여행스케치적금V';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.30, @gwangju, 250000, '카드 사용실적 300만원 이상 → 월 25만원 환산'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '해피라이프_여행스케치적금V';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.20, NULL, NULL, '개인(신용)정보 동의'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '해피라이프_여행스케치적금V';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 1.50, NULL, NULL, '전라남도 관광지 방문 인증 (최고)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '여행스케치_남도투어적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.30, @gwangju, 250000, '카드 사용실적 300만원 이상 → 월 25만원 환산'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '여행스케치_남도투어적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.10, NULL, NULL, '개인(신용)정보 동의'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%광주%' AND REPLACE(dp.product_name, ' ', '') = '여행스케치_남도투어적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.50, NULL, NULL, '매월 1회 이상 지속 납입 (1년제)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%제주%' AND REPLACE(dp.product_name, ' ', '') = 'MZ플랜적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.50, NULL, NULL, '목표 금액 달성'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%제주%' AND REPLACE(dp.product_name, ' ', '') = 'MZ플랜적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.50, @jeju, 100000, '신용·체크카드 합산 월 10만원 이상'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%제주%' AND REPLACE(dp.product_name, ' ', '') = 'MZ플랜적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.50, NULL, NULL, '청년이니까응원합니다 이벤트'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%제주%' AND REPLACE(dp.product_name, ' ', '') = 'MZ플랜적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @first, 0.20, NULL, NULL, '신규일 6개월 전까지 당행 적금 미보유'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.20, NULL, NULL, '월부금 50만원 이상'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @autopay, 0.20, NULL, NULL, '이 예금 자동이체 납입'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.20, @kyongnam, 100000, '익월 말까지 카드 최초 발급 + 10만원 이상 이용'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.20, NULL, NULL, '가입 전 마케팅 동의'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '행복DREAM적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @first, 3.00, NULL, NULL, '[신규고객] 적금 가입 시'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '오면우대!하면우대!정기적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.10, NULL, NULL, '[신규고객] 가입 전 마케팅 동의'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '오면우대!하면우대!정기적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 2.00, @kyongnam, 100000, '[신규고객] 3개월간 10만원 이상 경남은행 카드 결제'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%경남%' AND REPLACE(dp.product_name, ' ', '') = '오면우대!하면우대!정기적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @salary, 0.10, NULL, NULL, '급여이체'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.10, @kb_card, 0, '카드결제계좌 지정'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @autopay, 0.10, NULL, NULL, '자동이체 저축'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @first, 0.10, NULL, NULL, '첫 거래'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @sub, 0.10, NULL, NULL, '주택청약종합저축'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.10, NULL, NULL, '아파트관리비 이체 / KB스타뱅킹 이체 / 장기거래 / 소중한 날 중'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%국민%' AND REPLACE(dp.product_name, ' ', '') = 'KB내맘대로적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @salary, 0.60, NULL, NULL, '소득이체'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.30, @shinhan_card, 0, '카드이용 (기준금액은 상품설명서 확인)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.60, NULL, NULL, '오픈뱅킹'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @sub, 0.30, NULL, NULL, '청약보유'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @mkt, 0.10, NULL, NULL, '마케팅 동의'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%신한%' AND REPLACE(dp.product_name, ' ', '') = '신한알.쏠적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @salary, 0.30, NULL, NULL, '가입기간 중 3개월 이상 급여이체'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%농협%' AND REPLACE(dp.product_name, ' ', '') = 'NH직장인월복리적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @sub, 0.20, NULL, NULL, '주택청약종합저축 또는 펀드 가입'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%농협%' AND REPLACE(dp.product_name, ' ', '') = 'NH직장인월복리적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.20, @nh, 85000, 'NH채움카드 결제실적 100만원 이상 → 월 약 8.5만원 환산'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%농협%' AND REPLACE(dp.product_name, ' ', '') = 'NH직장인월복리적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @online, 0.10, NULL, NULL, '인터넷(스마트)뱅킹 또는 올원뱅크로 가입'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%농협%' AND REPLACE(dp.product_name, ' ', '') = 'NH직장인월복리적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.10, NULL, NULL, '해양플라스틱감축서약 (신규 시)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh해양플라스틱Zero!적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.20, NULL, NULL, '봉사활동 또는 상품홍보 (만기 시)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh해양플라스틱Zero!적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @first, 0.20, NULL, NULL, '입출금통장 최초 신규 (만기 시)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh해양플라스틱Zero!적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @autopay, 0.20, NULL, NULL, '자동이체 출금실적: 수협카드/펀드 (만기 시)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh해양플라스틱Zero!적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @first, 0.30, NULL, NULL, '첫거래고객'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @card, 0.30, @suhyup, 0, '카드거래 (최대, 기준은 상품설명서 확인)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.10, NULL, NULL, '복수거래'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @etc, 0.20, NULL, NULL, '요구불거래 (최대)'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @online, 0.10, NULL, NULL, '인터넷뱅킹고객'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';
INSERT INTO product_pref_conditions (product_id, type_id, bonus_rate, card_company_id, required_amount, description)
SELECT dp.product_id, @autopay, 0.10, NULL, NULL, '자동이체실적'
FROM deposit_products dp JOIN fin_companies f ON f.company_id = dp.company_id
WHERE f.name LIKE '%수협%' AND REPLACE(dp.product_name, ' ', '') = 'Sh월복리자유적금';

-- ===== 4. 확인: 조건이 하나도 안 붙은 상품이 있으면 이름이 API와 다른 것 =====
SELECT x.bank, x.name, COUNT(pc.pc_id) AS conditions FROM (
SELECT '경남' AS bank, '오면우대! 하면우대! 정기적금' AS name
  UNION ALL SELECT '경남' AS bank, '행복 DREAM 적금' AS name
  UNION ALL SELECT '광주' AS bank, '여행스케치_남도투어적금' AS name
  UNION ALL SELECT '광주' AS bank, '해피라이프_여행스케치적금V' AS name
  UNION ALL SELECT '국민' AS bank, 'KB내맘대로적금' AS name
  UNION ALL SELECT '농협' AS bank, 'NH직장인월복리적금' AS name
  UNION ALL SELECT '수협' AS bank, 'Sh월복리자유적금' AS name
  UNION ALL SELECT '수협' AS bank, 'Sh해양플라스틱Zero!적금' AS name
  UNION ALL SELECT '신한' AS bank, '신한 알.쏠 적금' AS name
  UNION ALL SELECT '우리' AS bank, '우리SUPER주거래적금' AS name
  UNION ALL SELECT '제주' AS bank, 'MZ 플랜적금' AS name
) x LEFT JOIN fin_companies f ON f.name LIKE CONCAT('%', x.bank, '%')
LEFT JOIN deposit_products dp ON dp.company_id = f.company_id AND REPLACE(dp.product_name, ' ', '') = REPLACE(x.name, ' ', '')
LEFT JOIN product_pref_conditions pc ON pc.product_id = dp.product_id
GROUP BY x.bank, x.name ORDER BY conditions;
