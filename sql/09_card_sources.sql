-- 카드 데이터 출처 기록용 컬럼 (06_card_images.sql의 source_url 다음에 실행)
USE finance_db;

ALTER TABLE cards
  ADD COLUMN review_no        VARCHAR(100) NULL COMMENT '상품 페이지·설명서의 여신금융협회 심의필 번호와 기간',
  ADD COLUMN data_checked_on  DATE         NULL COMMENT '혜택 값을 공식 출처와 대조한 날',
  ADD COLUMN data_note        VARCHAR(300) NULL COMMENT '입력하면서 뺀 혜택, 반영 못 한 조건';
