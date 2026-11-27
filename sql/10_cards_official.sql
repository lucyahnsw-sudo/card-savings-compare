-- 자동 생성 파일: scripts/build_cards_sql.py (직접 고치지 말고 docs/*.csv를 고칠 것)
-- 카드사 공식 페이지·상품설명서 기준. 출처는 cards.source_url, review_no
-- 기존 카드 데이터(수업용, 카드고릴라 화면 기준)를 모두 지우고 다시 넣는다
USE finance_db;
SET SQL_SAFE_UPDATES = 0;

DELETE FROM saved_combos;
DELETE FROM card_benefits;
DELETE FROM cards;

-- 카드사가 아직 없으면 만든다 (이미 있으면 그대로)
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('BC바로카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('KB국민카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('농협은행주식회사', '은행');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('롯데카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('신한카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('우리카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('하나카드', '카드사');
INSERT IGNORE INTO fin_companies (name, company_type) VALUES ('현대카드', '카드사');

INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Mr.Life', '신용', 300000, 15000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1187937_2207.html', '여신협회 심의필 제2026-C1a-09920호 (2026.07.01)', '2026-11-27', '야간(21~09시)·주말 할인은 시간·요일 조건이라 제외'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Simple Plan+', '신용', 0, 50000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1237252_2207.html', '여신협회 심의필 제2026-C1h-02346호 (2026.02.23~2027.02.22)', '2026-11-27', '실적 조건 없음'
FROM fin_companies WHERE name = '신한카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 SOL트립앤J 체크', '체크', 300000, 0, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/check/1237542_2206.html', '준법감시 심의필 제20260414-Dpi-001호 (2026.04.14)', '2026-11-27', '일본 혜택은 반기 한도라 제외. 여신협회 심의필 번호는 페이지에 없음. 연회비 금액이 페이지에 표시되지 않아(체크카드) 0원으로 둠'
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
SELECT company_id, 'BC 바로 ZONE 카드', '신용', 300000, 19000, TRUE, 'https://www.bccard.com/down/individual/customer/104520.pdf', '여신협회 심의필 제2025-C1a-16209호 (2025.11.07)', '2026-11-27', 'ZONE1 할인 받은 결제는 전월실적에서 빠지는데 DB는 반영 못 함. 상품설명서 PDF 표가 깨져 있어 한도는 낮은 구간(5천 원)으로 넣음. 해외 할인은 ZONE1 소속인지 ZONE2인지 PDF 표가 깨져 판단이 엇갈려 제외'
FROM fin_companies WHERE name = 'BC바로카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '굿데이카드', '신용', 300000, 5000, TRUE, 'https://m.kbcard.com/CRD/DVIEW/MCAMCXHIACRC0002?mainCC=b&allianceCode=09061', '여신협회 심의필 제2020-C1h-09146호 (2020.10.12)', '2026-11-27', '페이지 심의 번호가 2020년 것이라 최신 상품설명서와 다를 수 있음. 대중교통·외식은 1구간(30만) 한도가 표에 없어 제외, 주유는 원 단위라 제외'
FROM fin_companies WHERE name = 'KB국민카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'BC 바로 MACAO 카드', '신용', 300000, 12000, TRUE, 'https://m.bccard.com/app/mobileweb/CardDetail.do?exec=cardDetail&cardGdsNo=101010', '여신협회 심의필 제2026-C1h-07258호 (2026.05.18~2027.05.17)', '2026-11-27', '주유·장보기는 건당 금액이 클수록 할인율이 오르는데 가장 낮은 3%로 넣음'
FROM fin_companies WHERE name = 'BC바로카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'BC 바로 케이뱅크 히든카드', '신용', 400000, 25000, TRUE, 'https://m.bccard.com/app/mobileweb/CardDetail.do?exec=cardDetail&cardGdsNo=105000', '여신협회 심의필 제2026-C1a-10188호 (2026.07.06)', '2026-11-27', '결제계좌가 케이뱅크여야 함. 간편결제 할인은 건당 1만원 이상·건당 3천원 한도라 실제보다 크게 나올 수 있음'
FROM fin_companies WHERE name = 'BC바로카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '올바른 FLEX 카드', '신용', 300000, 10000, TRUE, 'https://card.nonghyup.com/file/ebank/product/info/F10043.pdf', '여신협회 심의필 제2026-C1a-11402호 (2026.07.30)', '2026-11-27', '스타벅스 50%는 커피 카테고리 일부라 제외. 할인 받은 금액은 전월실적에서 빠지는데 DB는 반영 못 함. 서비스마다 건당 최소 금액 조건 있음'
FROM fin_companies WHERE name = '농협은행주식회사';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '카드의정석2 SUPER', '신용', 0, 30000, TRUE, 'https://m.wooricard.com/ai-data/cardDetail_standard2Super.html', '여신협회 심의필 제2026-C1h-09641호 (2026.06.26~2027.06.25)', '2026-11-27', '국내외 가맹점 2%, 월 한도 10만원. 공공요금·관리비·세금은 할인 제외'
FROM fin_companies WHERE name = '우리카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '카드의정석2 ROUTINE', '신용', 500000, 28000, TRUE, 'https://m.wooricard.com/ai-data/cardDetail_standard25Routine.html', '여신협회 심의필 제2026-C1h-08304호 (2026.06.05~2027.06.04)', '2026-11-27', '해외 1.5%는 반기 한도라 제외, 간편결제 1천원은 원 단위라 제외'
FROM fin_companies WHERE name = '우리카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '카드의정석2 SHOPPING+', '신용', 300000, 12000, TRUE, 'https://m.wooricard.com/ai-data/cardDetail_standardShoppingPlus.html', '여신협회 심의필 제2026-C1h-09641호로 읽힘 (SUPER와 같은 번호라 확인 필요)', '2026-11-27', '건당 5만원 이용분까지만 할인. 스타벅스·폴바셋, 주말 주유는 제외'
FROM fin_companies WHERE name = '우리카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'LOCA 365 카드', '신용', 500000, 20000, TRUE, 'https://www.lottecard.co.kr/app/LPCDADB_V100.lc?vtCdKndC=P14028-A14028', '여신협회 심의필 제2024-C1a-13338호 (2024.10.29)', '2026-11-27', '건당 2만원 이상 결제만 할인이라 대중교통은 제외. 보험료·학습지는 카테고리가 없어 제외'
FROM fin_companies WHERE name = '롯데카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '디지로카 London', '신용', 0, 20000, TRUE, 'https://m.lottecard.co.kr/front/card/basic/credit/info/london/', '여신협회 심의필 제2024-C1h-13941호 (2024.11.11)', '2026-11-27', '즉시결제·자동결제 1% 추가 캐시백은 결제 방식 조건이라 제외'
FROM fin_companies WHERE name = '롯데카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'LOCA LIKIT 2.0', '신용', 0, 20000, TRUE, 'https://www.lottecard.co.kr/app/LPCDADB_V100.lc?vtCdKndC=P15835-A15835', '여신협회 심의필 제2026-C1a-05322호 (2026.04.15)', '2026-11-27', '대중교통·택시·공과금은 할인 제외인데 DB는 공과금만 뺌(교통은 반영 못 함)'
FROM fin_companies WHERE name = '롯데카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '알파벳카드O', '신용', 400000, 15000, TRUE, 'https://www.hyundaicard.com/HCSP/Alphabet_Life.html', '여신협회 심의필 제2026-C1h-10716호 (2026.07.20~2027.07.19, 알파벳카드 안내 페이지)', '2026-11-27', NULL
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '알파벳카드B', '신용', 400000, 15000, TRUE, 'https://www.hyundaicard.com/HCSP/Alphabet_Life.html', '여신협회 심의필 제2026-C1h-10716호 (2026.07.20~2027.07.19, 알파벳카드 안내 페이지)', '2026-11-27', '카페·편의점·대중교통 5% 중 편의점은 카테고리 일부라 제외'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, 'KB NEED Pay 카드', '신용', 0, 19000, TRUE, 'https://card.kbcard.com/CXPRICAC0076.cms?mainCC=a&cooperationcode=09800', '준법감시인 심의필 261026-03525-HPP (2026.10.26)', '2026-11-27', 'KB Pay·네이버·카카오·토스페이 할인은 결제수단 조건이라 제외. AI구독/인앱/해외 10%는 페이지 안에서 실적 구간 표기가 엇갈려 제외'
FROM fin_companies WHERE name = 'KB국민카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '하나 트래블로그+(플러스) 신용카드', '신용', 0, 20000, TRUE, 'https://m.hanacard.co.kr/MKEVT1010M.web?EVN_SEQ=60323', '여신금융협회 심의필 제2026-C1h-03699호 (2026.03.11~2027.03.10)', '2026-11-27', '일본 가맹점 정액 캐시백(시즌1)·항공·면세점·OTA 3%·하나Pay 1.3%는 정액이거나 카테고리 일부·결제수단 조건이라 제외. 해외 3%는 신용결제 설정 시에만'
FROM fin_companies WHERE name = '하나카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '현대카드ZERO Edition3(할인형)', '신용', 0, 15000, TRUE, 'https://card.hyundaicard.com/card/실적조건없이적립할인.html', '여신협회 심의필 제2026-C1h-08263호 (2026.05.29~2027.05.28)', '2026-11-27', '실적·한도 없음'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '현대카드ZERO Edition3(포인트형)', '신용', 0, 15000, TRUE, 'https://card.hyundaicard.com/card/실적조건없이적립할인.html', '여신협회 심의필 제2026-C1h-08263호 (2026.05.29~2027.05.28)', '2026-11-27', '실적·한도 없음. M포인트 1:1로 계산'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '현대카드M', '신용', 500000, 30000, TRUE, 'https://card.hyundaicard.com/card/추천카드.html', '여신협회 심의필 제2026-C1h-08994호 (2026.06.11~2027.06.10)', '2026-11-27', '온라인쇼핑몰·일반음식점·해외 5%는 전월 100만원 이상 구간이라 제외(최저 구간 기준). M포인트 1:1'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '알파벳카드D', '신용', 400000, 15000, TRUE, 'https://www.hyundaicard.com/cpc/cr/CPCCR0201_01.hc?cardwcd=HCD', '여신협회 심의필 제2026-C1h-13730호 (2026.09.08~2027.09.07)', '2026-11-27', '편의점 5%는 GS25·CU·세븐일레븐·이마트24만이라 제외'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '알파벳카드S', '신용', 400000, 15000, TRUE, 'https://www.hyundaicard.com/cpc/cr/CPCCR0201_01.hc?cardwcd=HCS', '여신협회 심의필 제2026-C1h-13238호 (2026.08.25~2027.08.24)', '2026-11-27', '편의점 5%는 제외. 마트/편의점 10%는 대형마트·슈퍼마켓 기준'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '알파벳카드T', '신용', 0, 15000, TRUE, 'https://www.hyundaicard.com/cpc/cr/CPCCR0201_01.hc?cardwcd=HCT', '여신협회 심의필 제2026-C1h-13311호 (2026.08.27~2027.08.26)', '2026-11-27', '실적·한도 없음'
FROM fin_companies WHERE name = '현대카드';
INSERT INTO cards (company_id, card_name, card_type, min_spending, annual_fee, is_active, source_url, review_no, data_checked_on, data_note)
SELECT company_id, '신한카드 Deep Oil', '신용', 300000, 10000, TRUE, 'https://www.shinhancard.com/pconts/html/card/apply/credit/1188274_2207.html', '여신협회 심의필 제2026-C1a-11879호 (2026.08.07)', '2026-11-27', '정유사 1곳 선택(GS칼텍스·SK에너지·S-OIL·HD현대오일뱅크). 정비소·주차장은 카테고리 없음, 편의점·커피·택시 5%는 GS25·CU·스타벅스·이디야만이라 제외. 연회비는 신한카드 추천카드 페이지 기준'
FROM fin_companies WHERE name = '신한카드';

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
SELECT c.card_id, bc.category_id, 10, 3000, '통신(전화·인터넷·케이블TV) 10%, 1구간 월 할인 제공 이용금액 3만원/한도 3천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '굿데이카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 3, 7500, '주유 건당 3만원 미만 3%~7만원 이상 10%, 영역 한도 1만원·통합 1.5만원(30만 구간)'
FROM cards c JOIN benefit_categories bc ON bc.name = '주유' WHERE c.card_name = 'BC 바로 MACAO 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 3, 3750, '장보기 온라인(쿠팡·네이버페이·컬리·SSG.COM·배민B마트) 5만원 미만 3%'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = 'BC 바로 MACAO 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 3, 3750, '장보기 대형마트·기타 마트 5만원 미만 3%'
FROM cards c JOIN benefit_categories bc ON bc.name = '마트/편의점' WHERE c.card_name = 'BC 바로 MACAO 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2, NULL, '해외 가맹점 2%, 전월실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = 'BC 바로 MACAO 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 6, 10000, '네이버·카카오·쿠팡페이 국내 온라인 6%, 건당 1만원 이상·건당 3천원, 월 1만원(40~100만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '간편결제' WHERE c.card_name = 'BC 바로 케이뱅크 히든카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2, NULL, '해외 2% 결제일 할인, 실적·한도 없음(해외겸용)'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = 'BC 바로 케이뱅크 히든카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 20, 2500, '유튜브프리미엄·넷플릭스·멜론 정기결제 20%(건당 7천원 이상), 배달앱과 통합 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 2500, '배달의민족·요기요 10%(건당 1만5천원 이상)'
FROM cards c JOIN benefit_categories bc ON bc.name = '배달' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 30, 5000, 'CGV·롯데시네마 30%(건당 1만원 이상), 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '영화' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, '지하철·버스 7%, 통신과 통합 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 7, 2500, 'SKT·KT·LGU+ 자동납부 7%'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 5000, '쿠팡·G마켓·11번가·티몬·농협몰 5%(건당 2만원 이상), 편의점과 통합 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = '올바른 FLEX 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2, 100000, '국내외 가맹점 2% 청구할인, 실적 조건 없음, 월 10만원'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '카드의정석2 SUPER';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 15, 2500, '생활(아파트관리비·전기·가스 자동납부) 15%, 영역별 월 5천원(50~100만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '공과금' WHERE c.card_name = '카드의정석2 ROUTINE';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 15, 2500, '통신(SKT·KT·LG U+·알뜰폰 일부) 통합 월 1회'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '카드의정석2 ROUTINE';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 30, 5000, '유튜브 프리미엄·넷플릭스·디즈니+·티빙·ChatGPT 30%, 영역별 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '디지털구독' WHERE c.card_name = '카드의정석2 ROUTINE';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 4000, '온라인 쇼핑 10%(건당 5만원까지), 월 4천원(30~70만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = '카드의정석2 SHOPPING+';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 3000, '오프라인: 백화점·대형마트·슈퍼·편의점 10%, 오프라인 월 6천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '마트/편의점' WHERE c.card_name = '카드의정석2 SHOPPING+';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 3000, '오프라인: 올리브영·LOHB''s·시코르·다이소 10%'
FROM cards c JOIN benefit_categories bc ON bc.name = '뷰티/패션' WHERE c.card_name = '카드의정석2 SHOPPING+';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 10000, '아파트관리비 10% 월 5천원 + 도시가스·전기 10% 월 5천원 (자동납부, 건당 2만원 이상)'
FROM cards c JOIN benefit_categories bc ON bc.name = '공과금' WHERE c.card_name = 'LOCA 365 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '이동통신 자동납부 10%, 월 5천원, 월 1회'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = 'LOCA 365 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '배달의민족·요기요·쿠팡이츠 10%, 월 5천원(건당 2만원 이상)'
FROM cards c JOIN benefit_categories bc ON bc.name = '배달' WHERE c.card_name = 'LOCA 365 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.7, NULL, '국내외 모든 가맹점 0.7% 캐시백, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '디지로카 London';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.2, NULL, '국내 가맹점 1.2% 결제일 할인, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = 'LOCA LIKIT 2.0';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.8, NULL, '해외 가맹점 2.0%, 실적·한도 없음(해외겸용)'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = 'LOCA LIKIT 2.0';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 10000, '주유·충전·정비·세차 10%, 월 1만원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '주유' WHERE c.card_name = '알파벳카드O';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '정기결제(이동통신·아파트관리비·도시가스) 5%, 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '통신' WHERE c.card_name = '알파벳카드O';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '정기결제 아파트관리비·도시가스 5%'
FROM cards c JOIN benefit_categories bc ON bc.name = '공과금' WHERE c.card_name = '알파벳카드O';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 10000, '뷰티·헬스·패션 10%, 월 1만원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '뷰티/패션' WHERE c.card_name = '알파벳카드B';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '카페·편의점·대중교통 5%, 월 5천원'
FROM cards c JOIN benefit_categories bc ON bc.name = '커피' WHERE c.card_name = '알파벳카드B';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '대중교통 5%'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = '알파벳카드B';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2, NULL, '해외 가맹점 2% 할인, 한도·전월실적 조건 없음 (국내외겸용만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = 'KB NEED Pay 카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1, NULL, '국내외 전 가맹점 1% 하나머니 적립, 한도·전월실적 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '하나 트래블로그+(플러스) 신용카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 2, 33333, '해외 가맹점 3% 하나머니 적립, 월 5만 하나머니 (신용결제 설정 시)'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = '하나 트래블로그+(플러스) 신용카드';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.8, NULL, '국내외 가맹점 0.8% 청구할인, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '현대카드ZERO Edition3(할인형)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.2, NULL, '국내외 가맹점 1.2% M포인트 적립, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '현대카드ZERO Edition3(포인트형)';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.5, NULL, '전월 50만원 이상 시 국내외 가맹점 1.5% M포인트 적립'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '현대카드M';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '일반음식점·배달 앱 10%, 통합 월 1만원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '음식점' WHERE c.card_name = '알파벳카드D';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '배달의민족·쿠팡이츠·요기요 10%'
FROM cards c JOIN benefit_categories bc ON bc.name = '배달' WHERE c.card_name = '알파벳카드D';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '커피전문점·편의점·대중교통 5%, 통합 월 5천원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '커피' WHERE c.card_name = '알파벳카드D';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '대중교통(시내버스·지하철·택시) 5%'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = '알파벳카드D';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '온·오프라인 쇼핑 10%, 통합 월 1만원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '쇼핑' WHERE c.card_name = '알파벳카드S';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 5000, '대형마트·슈퍼마켓 10%'
FROM cards c JOIN benefit_categories bc ON bc.name = '마트/편의점' WHERE c.card_name = '알파벳카드S';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '커피전문점·편의점·대중교통 5%, 통합 월 5천원(40~80만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '커피' WHERE c.card_name = '알파벳카드S';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 5, 2500, '대중교통(시내버스·지하철·택시) 5%'
FROM cards c JOIN benefit_categories bc ON bc.name = '교통' WHERE c.card_name = '알파벳카드S';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 0.7, NULL, '국내 가맹점 0.7% 청구할인, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '국내전체' WHERE c.card_name = '알파벳카드T';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 1.3, NULL, '해외 온·오프라인 2% 청구할인, 실적·한도 없음'
FROM cards c JOIN benefit_categories bc ON bc.name = '해외결제' WHERE c.card_name = '알파벳카드T';
INSERT INTO card_benefits (card_id, category_id, rate, monthly_limit, description)
SELECT c.card_id, bc.category_id, 10, 15000, '선택한 정유사 10% 결제일 할인, 월 이용금액 15만원까지(30~70만)'
FROM cards c JOIN benefit_categories bc ON bc.name = '주유' WHERE c.card_name = '신한카드 Deep Oil';

-- 확인: 카드 수, 혜택 수, 한도 없는 5% 이상 혜택(0이어야 함)
SELECT COUNT(*) AS cards FROM cards;
SELECT COUNT(*) AS benefits FROM card_benefits;
SELECT COUNT(*) AS no_limit_high_rate FROM card_benefits WHERE monthly_limit IS NULL AND rate >= 5;
