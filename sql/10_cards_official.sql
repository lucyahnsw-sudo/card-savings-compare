-- 자동 생성 파일: scripts/build_cards_sql.py (직접 고치지 말고 docs/*.csv를 고칠 것)
-- 카드사 공식 페이지·상품설명서 기준. 출처는 cards.source_url, review_no
-- 기존 카드 데이터(수업용, 카드고릴라 화면 기준)를 모두 지우고 다시 넣는다
USE finance_db;
SET SQL_SAFE_UPDATES = 0;

DELETE FROM saved_combos;
DELETE FROM card_benefits;
DELETE FROM cards;

INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Mr.Life', '신용', 300000, 15000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1187937_2207.html', '여신협회 심의필 제2026-C1a-09920호 (2026.07.01)', '2026-11-27', '야간(21~09시)·주말 할인은 시간·요일 조건이라 제외'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Simple Plan+', '신용', 0, 50000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1237252_2207.html', '여신협회 심의필 제2026-C1h-02346호 (2026.02.23~2027.02.22)', '2026-11-27', '실적 조건 없음'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 SOL트립앤J 체크', '체크', 300000, 0, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/check/1237542_2206.html', '준법감시 심의필 제20260414-Dpi-001호 (2026.04.14)', '2026-11-27', '일본 혜택은 반기 한도라 제외. 여신협회 심의필 번호는 페이지에 없음'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 처음(ANNIVERSE)', '신용', 300000, 15000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1227020_2207.html', '여신협회 심의필 제2025-C1h-16946호 (2025.11.21~2026.11.20)', '2026-11-27', '심의 유효기간이 2026.11.20에 끝남. 혜택 변경 여부 다시 확인 필요'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Haru(Hoshino Resorts)', '신용', 300000, 30000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1233082_2207.html', '여신협회 심의필 제2025-C1h-16548호 (2025.11.13~2026.11.12)', '2026-11-27', '심의 유효기간이 2026.11.12에 끝남. 혜택 변경 여부 다시 확인 필요'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'MOVING카드 ALLDAY모드', '신용', 0, 20000, TRUE, 'https://m.hanacard.co.kr/MKCDCM1000M.web?CD_PD_SEQ=19159', '여신협회 심의필 제2026-C1a-16003호 (2026.10.15~2027.10.14)', '2026-11-27', 'ALLDAY 모드만. ''3일 쓰면 2배''는 일별 조건이라 기본 적립률로 넣음'
FROM fin_companies WHERE name = '하나카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'JADE Classic', '신용', 500000, 115000, TRUE, 'https://www.hanacard.co.kr/OPI41000000D.web?CD_PD_SEQ=17504', '여신협회 심의필 제2026-C1h-11935호 (2026.08.10)', '2026-11-27', '기본 1% 적립은 실적 조건이 없지만 카드 하나에 실적 하나만 넣을 수 있어 50만 원으로 둠(50만 미만이면 혜택이 실제보다 적게 나옴). 바우처·라운지 제외'
FROM fin_companies WHERE name = '하나카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'KB국민 My WE:SH 카드', '신용', 400000, 15000, TRUE, 'https://m.kbcard.com/cards/credit-cards/kb-my-wesh-card', '여신협회 심의필 제2026-C1h-16652호 (2026.11.03~2027.11.02)', '2026-11-27', '''더욱 진심'' 서비스팩은 이용자가 하나를 고르는 방식이라 제외. 건당 2,500원 한도는 반영 못 함'
FROM fin_companies WHERE name = 'KB국민카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'BC 바로 ZONE 카드', '신용', 300000, 19000, TRUE, 'https://www.bccard.com/down/individual/customer/104520.pdf', '여신협회 심의필 제2025-C1a-16209호 (2025.11.07)', '2026-11-27', 'ZONE1 할인 받은 결제는 전월실적에서 빠지는데 DB는 반영 못 함. 상품설명서 PDF 표가 깨져 있어 한도는 낮은 구간(5천 원)으로 넣음'
FROM fin_companies WHERE name = 'BC바로카드';

INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 1500, '월납 할인: 전기·도시가스·통신 10%, 월 3천원(30~50만 구간)'
FROM cards c JOIN benefit_categories bc ON bc.name = '공과금' WHERE c.card_name = '신한카드 Mr.Life';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 1500, '월납 할인: SKT·KT·LG U+ 통신요금 10%'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '신한카드 Mr.Life';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.5, NULL, '국내 이용금액 1.5% 결제일 할인, 한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '신한카드 Simple Plan+';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.5, NULL, '해외 이용금액 2% 결제일 할인, 한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = '신한카드 Simple Plan+';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, 3000, '국내 대중교통 1% 할인, 월 3천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = '신한카드 SOL트립앤J 체크';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '오늘도 5% 적립: 음식점·카페·편의점·쿠팡·컬리, 월 5천P(30~50만), 1회 1만원·일 1천P'
FROM cards c JOIN benefit_categories bc ON bc.name = '음식점' WHERE c.card_name = '신한카드 처음(ANNIVERSE)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '오늘도 5% 적립: 카페(스타벅스 등 커피전문점)'
FROM cards c JOIN benefit_categories bc ON bc.name = '커피' WHERE c.card_name = '신한카드 처음(ANNIVERSE)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 5000, '일상 속 5% 적립: 올리브영·다이소·오늘의집·무신사 등, 월 5천P(30~50만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '뷰티/패션' WHERE c.card_name = '신한카드 처음(ANNIVERSE)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 2500, '정기결제 통신 10% 적립, 월 1회·최대 3만원 이용분'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '신한카드 처음(ANNIVERSE)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 15, 2500, '정기결제 OTT 15% 적립(넷플릭스·유튜브 프리미엄 등)'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = '신한카드 처음(ANNIVERSE)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, 50000, '국내 이용 1% 적립, 월 5만P'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '신한카드 Haru(Hoshino Resorts)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, 30000, '해외 이용 2% 적립, 월 3만P'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = '신한카드 Haru(Hoshino Resorts)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.5, NULL, '국내외 가맹점 0.5% 적립, 한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.5, 20000, '온라인 간편결제 1% 적립, 월 2만 하나머니'
FROM cards c JOIN benefit_categories bc ON bc.name = '간편결제' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.5, 12500, 'ALLDAY 적립: 온라인쇼핑·온라인식품·백화점 2%, 통합 월 5만'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.5, 12500, 'ALLDAY 적립: 마트·슈퍼마켓 2%'
FROM cards c JOIN benefit_categories bc ON bc.name = '마트/편의점' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.5, 12500, 'ALLDAY 적립: 딜리버리 2%'
FROM cards c JOIN benefit_categories bc ON bc.name = '배달' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2.5, 12500, 'ALLDAY 적립: 대중교통·택시 3%'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = 'MOVING카드 ALLDAY모드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, NULL, '국내외 가맹점 1% 적립, 한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = 'JADE Classic';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 49, 10000, '디지털 컨텐츠 50% 적립, 월 1만 하나머니(실적 50만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = 'JADE Classic';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.2, 100000, '특별영역 쇼핑 1.2% 적립, 특별영역 통합 월 10만'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = 'JADE Classic';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '음식점·편의점 10% 할인, 월 5천원, 건당 2,500원'
FROM cards c JOIN benefit_categories bc ON bc.name = '음식점' WHERE c.card_name = 'KB국민 My WE:SH 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 2500, '이동통신요금 10% 할인, OTT와 통합 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = 'KB국민 My WE:SH 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 30, 2500, 'OTT 구독료 30% 할인, 이동통신과 통합 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = 'KB국민 My WE:SH 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, 'EAT-ZONE 커피·간식·배달 7%, ZONE별 월 5천원(30~60만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '커피' WHERE c.card_name = 'BC 바로 ZONE 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, 'EAT-ZONE 배달 7%'
FROM cards c JOIN benefit_categories bc ON bc.name = '배달' WHERE c.card_name = 'BC 바로 ZONE 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, 'LIFE-ZONE 온라인몰(쿠팡·무신사·지그재그·오늘의집·크림) 7%, 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = 'BC 바로 ZONE 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, 'LIFE-ZONE 오프라인샵(다이소·올리브영) 7%'
FROM cards c JOIN benefit_categories bc ON bc.name = '뷰티/패션' WHERE c.card_name = 'BC 바로 ZONE 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 5000, 'PLAY-ZONE 넷플릭스·유튜브 정기결제, 쇼핑멤버십 7%, 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = 'BC 바로 ZONE 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, NULL, 'ZONE2 해외 1% 결제일 할인, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = 'BC 바로 ZONE 카드';

-- 확인: 카드 수, 혜택 수, 한도 없는 5% 이상 혜택(0이어야 함)
SELECT COUNT(*) AS cards FROM cards;
SELECT COUNT(*) AS benefits FROM card_benefits;
SELECT COUNT(*) AS no_limit_high_rate FROM card_benefits WHERE monthly_limit IS NULL AND rate >= 5;
