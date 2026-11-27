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
