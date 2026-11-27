-- =====================================================================
-- TiDB Cloud SQL Editor에 통째로 붙여넣고 Run (Ctrl+Shift+Enter: 전체 실행)
-- 순서: 표 → 기준 데이터 → 컬럼 추가 → VIEW → 카드
-- 적금은 이 다음에 내 컴퓨터에서 scripts/load_finlife.py를 TiDB로 돌려서 넣고,
-- 그다음 sql/03b_pref_conditions_portable.sql을 SQL Editor에서 실행한다.
-- 자동 생성: tidb/build_bundle.py
-- =====================================================================


-- #################### 표 13개 (01_schema.sql) ####################

-- =====================================================================
-- 카드 + 예적금 묶음 추천 서비스 · 테이블 13개
-- 처음부터 다시 만들 때 실행 (기존 finance_db는 지워짐)
-- 계산 VIEW는 02_views.sql
-- =====================================================================

-- ===== setup =====
DROP DATABASE IF EXISTS finance_db;            -- 다시 실행할 때 깨끗하게 시작
CREATE DATABASE finance_db DEFAULT CHARACTER SET utf8mb4;
USE finance_db;


-- =====================================================================
-- Create
-- 다른 테이블이 가리키는(FK 대상) 테이블부터 만든다
-- =====================================================================

-- 1. 금융사: 은행과 카드사를 한 테이블에
CREATE TABLE fin_companies (
    company_id    INT AUTO_INCREMENT PRIMARY KEY,   -- 번호 (자동)
    fin_co_no     VARCHAR(20) UNIQUE,               -- 금융상품한눈에 API 금융사 코드 (카드사는 없어서 NULL 가능)
    name          VARCHAR(30) NOT NULL UNIQUE,      -- 신한은행, 신한카드 ...
    company_type  VARCHAR(10) NOT NULL,             -- 은행 / 카드사
    group_name    VARCHAR(30),                      -- 금융그룹 (신한, KB ...)
    CHECK (company_type IN ('은행', '카드사'))
);

-- 2. 우대조건 유형 (코드표)
CREATE TABLE pref_condition_types (
    type_id  INT AUTO_INCREMENT PRIMARY KEY,
    name     VARCHAR(20) NOT NULL UNIQUE            -- 급여이체, 카드실적, 자동이체 ...
);

-- 3. 카드 혜택 카테고리 (코드표)
CREATE TABLE benefit_categories (
    category_id  INT AUTO_INCREMENT PRIMARY KEY,
    name         VARCHAR(20) NOT NULL UNIQUE        -- 교통, 커피, 쇼핑 ...
);

-- 4. 회원
CREATE TABLE users (
    user_id         INT AUTO_INCREMENT PRIMARY KEY,
    email           VARCHAR(100) NOT NULL UNIQUE,
    nickname        VARCHAR(30)  NOT NULL,
    birth_year      SMALLINT,
    monthly_saving  INT NOT NULL DEFAULT 0,         -- 적금에 매달 넣을 금액 (원)
    CHECK (monthly_saving >= 0)
);

-- 5. 예적금 상품 (금융사 1 : 상품 N)
CREATE TABLE deposit_products (
    product_id    INT AUTO_INCREMENT PRIMARY KEY,
    company_id    INT NOT NULL,                     -- 어느 은행 상품인지
    fin_prdt_cd   VARCHAR(30) NOT NULL,             -- API 상품코드 (은행끼리 겹칠 수 있음)
    product_name  VARCHAR(100) NOT NULL,
    product_type  VARCHAR(10) NOT NULL,             -- 예금 / 적금
    pref_text     VARCHAR(300),                     -- 우대조건 원문 (쪼개기 전, 검증용)
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (product_type IN ('예금', '적금')),
    UNIQUE (company_id, fin_prdt_cd),               -- 은행 + 상품코드로 묶어야 유일
    FOREIGN KEY (company_id) REFERENCES fin_companies(company_id)
);

-- 6. 금리 옵션 (상품 1 : 옵션 N) — 기간·적립방식마다 금리가 다름
CREATE TABLE rate_options (
    option_id       INT AUTO_INCREMENT PRIMARY KEY,
    product_id      INT NOT NULL,
    save_term       TINYINT NOT NULL,               -- 저축 기간 (개월)
    rsrv_type       VARCHAR(10) NOT NULL DEFAULT '정액',  -- 정액적립 / 자유적립
    intr_rate_type  VARCHAR(10) NOT NULL DEFAULT '단리',  -- 단리 / 복리
    base_rate       DECIMAL(4,2) NOT NULL,          -- 기본금리 (%)
    max_rate        DECIMAL(4,2) NOT NULL,          -- 최고금리 (%)
    CHECK (save_term > 0),
    CHECK (base_rate >= 0 AND base_rate <= max_rate AND max_rate <= 100),
    CHECK (rsrv_type IN ('정액', '자유')),
    CHECK (intr_rate_type IN ('단리', '복리')),
    UNIQUE (product_id, save_term, rsrv_type, intr_rate_type),
    FOREIGN KEY (product_id) REFERENCES deposit_products(product_id)
);

-- 7. 상품별 우대조건 (상품 1 : 조건 N) — 원문 한 문장을 조건 하나당 한 줄로
CREATE TABLE product_pref_conditions (
    pc_id            INT AUTO_INCREMENT PRIMARY KEY,
    product_id       INT NOT NULL,
    type_id          INT NOT NULL,                  -- 어떤 유형의 조건인지
    bonus_rate       DECIMAL(4,2) NOT NULL,         -- 가산금리 (%p)
    card_company_id  INT NULL,                      -- 카드실적 조건일 때만: 어느 카드사 카드인지
    required_amount  INT NULL,                      -- 기준 금액 (원). 카드 월 30만원 등
    description      VARCHAR(200),                  -- 원문 조각
    CHECK (bonus_rate > 0),
    FOREIGN KEY (product_id)      REFERENCES deposit_products(product_id),
    FOREIGN KEY (type_id)         REFERENCES pref_condition_types(type_id),
    FOREIGN KEY (card_company_id) REFERENCES fin_companies(company_id)
);

-- 8. 카드 (카드사 1 : 카드 N)
CREATE TABLE cards (
    card_id       INT AUTO_INCREMENT PRIMARY KEY,
    company_id    INT NOT NULL,
    card_name     VARCHAR(100) NOT NULL,
    card_type     VARCHAR(10) NOT NULL,             -- 신용 / 체크
    min_spending  INT NOT NULL DEFAULT 0,           -- 전월실적 (원). 0이면 조건 없음
    annual_fee    INT NOT NULL DEFAULT 0,           -- 연회비 (원, 국내전용 기준)
    is_active     BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (card_type IN ('신용', '체크')),
    UNIQUE (company_id, card_name),
    FOREIGN KEY (company_id) REFERENCES fin_companies(company_id)
);

-- 9. 카드 혜택 (카드 M : N 카테고리를 푸는 중간 테이블)
CREATE TABLE card_benefits (
    benefit_id     INT AUTO_INCREMENT PRIMARY KEY,
    card_id        INT NOT NULL,
    category_id    INT NOT NULL,
    rate           DECIMAL(5,2) NOT NULL,           -- 혜택률 (%)
    monthly_limit  INT NULL,                        -- 월 한도 (원). NULL이면 한도 없음
    description    VARCHAR(200),
    CHECK (rate > 0 AND rate <= 100),
    FOREIGN KEY (card_id)     REFERENCES cards(card_id),
    FOREIGN KEY (category_id) REFERENCES benefit_categories(category_id)
);

-- 10. 회원 소비 패턴 (회원 M : N 카테고리) — 복합키
CREATE TABLE user_spending (
    user_id         INT NOT NULL,
    category_id     INT NOT NULL,
    monthly_amount  INT NOT NULL,                   -- 월 평균 지출 (원)
    PRIMARY KEY (user_id, category_id),             -- 회원 × 카테고리 = 한 줄
    CHECK (monthly_amount >= 0),
    FOREIGN KEY (user_id)     REFERENCES users(user_id),
    FOREIGN KEY (category_id) REFERENCES benefit_categories(category_id)
);

-- 11. 회원이 충족하는 조건 — company_id가 비어 있을 수 있어서 복합 PK 대신 번호
CREATE TABLE user_conditions (
    uc_id       INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    type_id     INT NOT NULL,
    company_id  INT NULL,                           -- 어느 금융사에서 (NULL = 어디서든 가능)
    UNIQUE (user_id, type_id, company_id),
    FOREIGN KEY (user_id)    REFERENCES users(user_id),
    FOREIGN KEY (type_id)    REFERENCES pref_condition_types(type_id),
    FOREIGN KEY (company_id) REFERENCES fin_companies(company_id)
);

-- 12. 저장한 조합 (회원 1 : 조합 N)
CREATE TABLE saved_combos (
    combo_id    INT AUTO_INCREMENT PRIMARY KEY,
    user_id     INT NOT NULL,
    card_id     INT NOT NULL,
    option_id   INT NOT NULL,
    created_at  DATETIME DEFAULT NOW(),
    UNIQUE (user_id, card_id, option_id),
    FOREIGN KEY (user_id)   REFERENCES users(user_id),
    FOREIGN KEY (card_id)   REFERENCES cards(card_id),
    FOREIGN KEY (option_id) REFERENCES rate_options(option_id)
);

-- 13. 금리 이력 (옵션 1 : 이력 N) — 매일 수집
CREATE TABLE rate_history (
    history_id    BIGINT AUTO_INCREMENT PRIMARY KEY,
    option_id     INT NOT NULL,
    collected_on  DATE NOT NULL,
    base_rate     DECIMAL(4,2) NOT NULL,
    max_rate      DECIMAL(4,2) NOT NULL,
    UNIQUE (option_id, collected_on),               -- 하루 한 번
    FOREIGN KEY (option_id) REFERENCES rate_options(option_id)
);


-- #################### 카드사·혜택 카테고리 (04_categories.sql) ####################

-- =====================================================================
-- 카드사 · 혜택 카테고리 기준 데이터 (카드 상품 데이터는 저장소에 포함하지 않음)
-- =====================================================================
USE finance_db;

-- ===== 1. 카드사 =====
-- 농협카드는 적금 우대조건과 연결되도록 API의 '농협은행주식회사'를 그대로 사용
INSERT IGNORE INTO fin_companies (name, company_type, group_name) VALUES
('신한카드',    '카드사', '신한'),
('KB국민카드',  '카드사', 'KB'),
('우리카드',    '카드사', '우리'),
('삼성카드',    '카드사', '삼성'),
('현대카드',    '카드사', '현대'),
('롯데카드',    '카드사', '롯데'),
('하나카드',    '카드사', '하나'),
('BC바로카드',  '카드사', 'BC'),
('IBK기업은행', '은행',   'IBK');


-- ===== 2. 혜택 카테고리 (없는 것만 추가) =====
INSERT IGNORE INTO benefit_categories (name) VALUES
('교통'), ('통신'), ('커피'), ('쇼핑'), ('해외결제'),
('국내전체'),     -- "국내 가맹점 1.5%"처럼 업종 상관없이 주는 혜택
('배달'), ('디지털구독'), ('간편결제'), ('마트/편의점'),
('공과금'), ('주유'), ('음식점'), ('뷰티/패션'), ('영화');




-- #################### 적금 우대조건 유형 (03_pref_conditions.sql 앞부분) (03 일부) ####################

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



-- #################### 카드 이미지 출처 컬럼 (06_card_images.sql) ####################

-- 카드 이미지 출처 컬럼 추가와 공식 페이지 주소 입력
-- 이미지 파일은 카드사 저작물이라 저장소에 넣지 않고, 공식 주소와 확인일만 기록한다.
-- 수업 과제·포트폴리오 시안용. 공개 서비스 전에는 카드사 사용 허락이 필요하다.
USE finance_db;

ALTER TABLE cards
  ADD COLUMN image_url        VARCHAR(300) NULL COMMENT '카드사 공식 이미지 주소',
  ADD COLUMN source_url       VARCHAR(300) NULL COMMENT '확인한 공식 상품 페이지',
  ADD COLUMN image_checked_on DATE         NULL COMMENT '확인한 날짜';

-- 카드 이름은 cards.card_name과 같아야 한다. 맞는 줄이 없으면 0 rows affected로 끝난다.
UPDATE cards SET image_url = 'https://www.shinhancard.com/static/images/card/plate/AUAARH_00_v_f_s.png', source_url = 'https://www.shinhancard.com/pconts/html/card/apply/credit/1187937_2207.html', image_checked_on = '2026-11-20'
 WHERE card_name = '신한카드 Mr.Life';
UPDATE cards SET image_url = 'https://www.shinhancard.com/static/images/card/plate/POHDXD_G4_v_f_s.png', source_url = 'https://www.shinhancard.com/pconts/html/card/apply/credit/1237252_2207.html', image_checked_on = '2026-11-20'
 WHERE card_name = '신한카드 Simple Plan+';
UPDATE cards SET image_url = 'https://www.shinhancard.com/static/images/card/plate/BUBDWW_E5_v_f_s.png', source_url = 'https://www.shinhancard.com/pconts/html/card/apply/check/1237542_2206.html', image_checked_on = '2026-11-20'
 WHERE card_name = '신한카드 SOL트립앤J 체크';
UPDATE cards SET source_url = 'https://m.wooricard.com/ai-data/card_500044.html', image_checked_on = '2026-11-20'
 WHERE card_name = '카드의정석2 SUPER';
UPDATE cards SET source_url = 'https://www.samsungcard.com/personal/card/cardfinder/UHPPCA0102M0.jsp?code=AAP1483', image_checked_on = '2026-11-20'
 WHERE card_name = '삼성카드 taptap O';
UPDATE cards SET source_url = 'https://www.lottecard.co.kr/app/LPCDADB_V100.lc?vtCdKndC=P14028-A14028', image_checked_on = '2026-11-20'
 WHERE card_name = 'LOCA 365 카드';
UPDATE cards SET source_url = 'https://www.hyundaicard.com/HCSP/Alphabet_Life.html', image_checked_on = '2026-11-20'
 WHERE card_name = '알파벳카드O';
UPDATE cards SET source_url = 'https://www.hyundaicard.com/HCSP/Alphabet_Life.html', image_checked_on = '2026-11-20'
 WHERE card_name = '알파벳카드B';
UPDATE cards SET image_url = 'https://m.hanacard.co.kr/images/mymass/card-apply/img-crd-01.webp', source_url = 'https://m.hanacard.co.kr/MKCDCM1000M.web?CD_PD_SEQ=19159', image_checked_on = '2026-11-20'
 WHERE card_name = 'MOVING카드 ALLDAY모드';

-- 확인
SELECT card_name, image_url IS NOT NULL AS has_image, source_url, image_checked_on
FROM cards ORDER BY has_image DESC, card_name;


-- #################### 적금 API 추가 컬럼 (07_finlife_fields.sql) ####################

-- 금융상품한눈에 API에 있는데 그동안 안 받던 값 추가
-- 실행 순서: 01 → 02 → … → 06 다음에 이 파일, 그다음 scripts/load_finlife.py 다시 실행
USE finance_db;

ALTER TABLE deposit_products
  ADD COLUMN max_limit          INT          NULL COMMENT 'API max_limit(최고한도, 원). 적금은 월 납입 한도로 보고 계산. NULL이면 한도 없음',
  ADD COLUMN join_member        VARCHAR(300) NULL COMMENT '가입 대상 원문. API join_member',
  ADD COLUMN dcls_month         CHAR(6)      NULL COMMENT '공시 제출월 (YYYYMM). API dcls_month',
  ADD COLUMN last_seen_on       DATE         NULL COMMENT 'API 응답에 마지막으로 나온 날',
  ADD COLUMN pref_review_needed BOOLEAN NOT NULL DEFAULT FALSE
      COMMENT '우대조건 원문이 바뀌어서 product_pref_conditions를 다시 정리해야 하면 TRUE';

-- 다시 정리할 상품 목록 (스크립트 실행 뒤 확인용)
-- SELECT product_id, product_name, pref_text FROM deposit_products WHERE pref_review_needed;
-- 다시 정리했으면:
-- UPDATE deposit_products SET pref_review_needed = FALSE WHERE product_id = ?;


-- #################### 카드 출처 컬럼, 공과금 제외 표시 (09_card_sources.sql) ####################

-- 카드 데이터 출처 기록용 컬럼 (06_card_images.sql의 source_url 다음에 실행)
USE finance_db;

ALTER TABLE cards
  ADD COLUMN review_no        VARCHAR(100) NULL COMMENT '상품 페이지·설명서의 여신금융협회 심의필 번호와 기간',
  ADD COLUMN data_checked_on  DATE         NULL COMMENT '혜택 값을 공식 출처와 대조한 날',
  ADD COLUMN data_note        VARCHAR(300) NULL COMMENT '입력하면서 뺀 혜택, 반영 못 한 조건';

-- '어디서나 X%'(국내전체) 혜택에서 빠지는 카테고리 표시.
-- 거의 모든 카드사가 세금·공과금·아파트관리비를 기본 할인에서 뺀다.
ALTER TABLE benefit_categories
  ADD COLUMN base_excluded BOOLEAN NOT NULL DEFAULT FALSE COMMENT '국내전체 혜택 계산에서 빼는 카테고리';
UPDATE benefit_categories SET base_excluded = TRUE WHERE name = '공과금';


-- #################### 계산 VIEW 4개 (09 다음) (02_views.sql) ####################

-- =====================================================================
-- 계산 VIEW 4개 만들기 (finance_db.sql 맨 아래 부분만 따로 뺀 것)
-- 이미 있으면 새 내용으로 덮어씀. 테이블·데이터는 건드리지 않음
-- 카드 혜택 VIEW는 '국내전체' 카테고리를 반영한 최신 버전
-- =====================================================================
USE finance_db;

-- 1. 회원별 월 총지출
-- total_spending: 전월실적 판단용 총지출
-- base_spending : '어디서나 X%' 혜택이 붙는 지출 (공과금처럼 base_excluded인 카테고리는 뺌)
-- 이 파일은 09_card_sources.sql(base_excluded 컬럼) 다음에 실행한다
CREATE OR REPLACE VIEW v_user_total AS
SELECT s.user_id,
       SUM(s.monthly_amount) AS total_spending,
       SUM(CASE WHEN bc.base_excluded THEN 0 ELSE s.monthly_amount END) AS base_spending
FROM user_spending s
JOIN benefit_categories bc ON bc.category_id = s.category_id
GROUP BY s.user_id;

-- 2. 회원 × 카드: 월 카드 혜택액 (실적 미달 0원, 한도 적용, 국내전체는 총지출 기준)
CREATE OR REPLACE VIEW v_card_benefit AS
SELECT u.user_id,
       c.card_id,
       CASE
         WHEN t.total_spending < c.min_spending THEN 0
         ELSE
           -- 카테고리별 혜택
           IFNULL((
             SELECT SUM(LEAST(s.monthly_amount * b.rate / 100,
                              IFNULL(b.monthly_limit, s.monthly_amount * b.rate / 100)))
             FROM card_benefits b
             JOIN user_spending s ON s.category_id = b.category_id
             WHERE b.card_id = c.card_id AND s.user_id = u.user_id
           ), 0)
           -- 국내전체 혜택: 총지출 × 혜택률
         + IFNULL((
             SELECT SUM(LEAST(t.base_spending * b.rate / 100,
                              IFNULL(b.monthly_limit, t.base_spending * b.rate / 100)))
             FROM card_benefits b
             JOIN benefit_categories bc ON bc.category_id = b.category_id
             WHERE b.card_id = c.card_id AND bc.name = '국내전체'
           ), 0)
       END AS card_benefit
FROM users u
JOIN v_user_total t ON t.user_id = u.user_id
CROSS JOIN cards c
WHERE c.is_active = TRUE;

-- 3. 회원 × 카드 × 적금옵션: 내가 받을 금리
CREATE OR REPLACE VIEW v_my_rate AS
SELECT u.user_id,
       c.card_id,
       o.option_id,
       o.base_rate,
       o.max_rate,
       LEAST(o.max_rate, o.base_rate + IFNULL((
         SELECT SUM(pc.bonus_rate)
         FROM product_pref_conditions pc
         JOIN pref_condition_types ty ON ty.type_id = pc.type_id
         WHERE pc.product_id = o.product_id
           AND (
                 (ty.name = '카드실적'
                  AND pc.card_company_id = c.company_id
                  AND t.total_spending >= pc.required_amount)
              OR (ty.name <> '카드실적'
                  AND EXISTS (SELECT 1 FROM user_conditions uc
                              WHERE uc.user_id = u.user_id
                                AND uc.type_id = pc.type_id
                                AND (uc.company_id = dp.company_id OR uc.company_id IS NULL)))
               )
       ), 0)) AS my_rate
FROM users u
JOIN v_user_total t ON t.user_id = u.user_id
CROSS JOIN cards c
CROSS JOIN rate_options o
JOIN deposit_products dp ON dp.product_id = o.product_id
WHERE c.is_active = TRUE AND dp.is_active = TRUE;

-- 4. 조합 순위: 카드 혜택 + 적금 세후이자 ÷ 기간
CREATE OR REPLACE VIEW v_combo_ranking AS
SELECT r.user_id,
       u.nickname,
       c.card_name,
       dp.product_name,
       o.save_term,
       r.my_rate,
       ROUND(cb.card_benefit)                                             AS card_benefit,
       ROUND(u.monthly_saving * (r.my_rate / 100 / 12)
             * o.save_term * (o.save_term + 1) / 2 * 0.846)               AS interest_after_tax,
       ROUND(cb.card_benefit
             + u.monthly_saving * (r.my_rate / 100 / 12)
               * o.save_term * (o.save_term + 1) / 2 * 0.846 / o.save_term) AS monthly_gain
FROM v_my_rate r
JOIN users u            ON u.user_id   = r.user_id
JOIN cards c            ON c.card_id   = r.card_id
JOIN rate_options o     ON o.option_id = r.option_id
JOIN deposit_products dp ON dp.product_id = o.product_id
JOIN v_card_benefit cb  ON cb.user_id = r.user_id AND cb.card_id = r.card_id;

-- 확인: 4개가 보이면 성공
SELECT table_name AS 만들어진_VIEW
FROM information_schema.tables
WHERE table_schema = 'finance_db' AND table_type = 'VIEW';


-- #################### 카드 (공식 출처) (10_cards_official.sql) ####################

-- 자동 생성 파일: scripts/build_cards_sql.py (직접 고치지 말고 docs/*.csv를 고칠 것)
-- 카드사 공식 페이지·상품설명서 기준. 출처는 cards.source_url, review_no
-- 기존 카드 데이터(수업용, 카드고릴라 화면 기준)를 모두 지우고 다시 넣는다
USE finance_db;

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


-- #################### 확인 ####################
SELECT 'cards' AS table_name, COUNT(*) AS row_count FROM finance_db.cards
UNION ALL SELECT 'card_benefits', COUNT(*) FROM finance_db.card_benefits
UNION ALL SELECT 'benefit_categories', COUNT(*) FROM finance_db.benefit_categories
UNION ALL SELECT 'fin_companies', COUNT(*) FROM finance_db.fin_companies;
