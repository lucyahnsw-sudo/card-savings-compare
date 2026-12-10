-- 배포용 DB 계정 두 개. root는 서비스에서 쓰지 않는다.
-- 비밀번호는 실행 전에 바꾸고, 바꾼 값은 .env나 Cloud Run 비밀(Secret Manager)에만 넣는다.

-- 1) 웹 서버용: 계산에 필요한 만큼만
--    게스트 계산은 users / user_spending / user_conditions에 넣었다가 ROLLBACK 하므로 이 세 표에만 INSERT
CREATE USER IF NOT EXISTS 'naegeumri_app'@'%' IDENTIFIED BY '여기에_긴_비밀번호_1';
GRANT SELECT ON finance_db.* TO 'naegeumri_app'@'%';
GRANT INSERT ON finance_db.users           TO 'naegeumri_app'@'%';
GRANT INSERT ON finance_db.user_spending   TO 'naegeumri_app'@'%';
GRANT INSERT ON finance_db.user_conditions TO 'naegeumri_app'@'%';

-- 2) 금리 수집 스크립트용 (scripts/load_finlife.py)
CREATE USER IF NOT EXISTS 'naegeumri_loader'@'%' IDENTIFIED BY '여기에_긴_비밀번호_2';
GRANT SELECT ON finance_db.* TO 'naegeumri_loader'@'%';
GRANT INSERT, UPDATE ON finance_db.fin_companies    TO 'naegeumri_loader'@'%';
GRANT INSERT, UPDATE ON finance_db.deposit_products TO 'naegeumri_loader'@'%';
GRANT INSERT, UPDATE ON finance_db.rate_options     TO 'naegeumri_loader'@'%';
GRANT INSERT, UPDATE ON finance_db.rate_history     TO 'naegeumri_loader'@'%';

FLUSH PRIVILEGES;
