-- 서비스용 계정 (선택). TiDB Cloud Starter는 사용자 이름 앞에 클러스터 접두어가 붙는다.
-- Connect 창의 USERNAME이 '4Aas2hw.root' 같은 모양이면 접두어는 '4Aas2hw'.
-- 아래 접두어와 비밀번호를 바꾼 뒤 실행하고, AI Studio Secrets의 TIDB_USER/TIDB_PASSWORD에 이 계정을 넣는다.
-- (root로 바로 연결해도 동작은 하지만, 화면용 서버가 표를 지울 수 있는 권한까지 갖게 된다)

CREATE USER '접두어.naegeumri_app'@'%' IDENTIFIED BY '여기에_긴_비밀번호';
GRANT SELECT ON finance_db.* TO '접두어.naegeumri_app'@'%';
GRANT INSERT ON finance_db.users           TO '접두어.naegeumri_app'@'%';
GRANT INSERT ON finance_db.user_spending   TO '접두어.naegeumri_app'@'%';
GRANT INSERT ON finance_db.user_conditions TO '접두어.naegeumri_app'@'%';
