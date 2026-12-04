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
