# 내금리 MVP 앱 (Flask + MySQL)

입력 3단계 → 계산 → 결과 → 조합 상세까지 실제 finance_db로 돌아가는 모바일 웹이다.

## 실행

```bash
cd card-savings-compare
pip install -r requirements.txt
python app/server.py
```

브라우저에서 http://localhost:5000 을 열고, 개발자 도구에서 휴대폰 크기(375px)로 보면 앱처럼 보인다.
DB 접속 정보는 저장소 루트의 `.env`(MYSQL_HOST, MYSQL_USER, MYSQL_PASSWORD)를 그대로 쓴다.

## API

| 메서드 | 주소 | 화면 | 하는 일 |
|---|---|---|---|
| GET | /api/meta | 1/3 소비처, 2/3 은행·조건, 3/3 기간 | benefit_categories, 적금 파는 은행(fin_companies), pref_condition_types, 기간별 적금 수(rate_options) |
| POST | /api/calc | 계산 중 → 결과 / 지출 적음 / 맞는 조합 없음 | 게스트로 넣고 v_my_rate, v_card_benefit으로 순위 계산 후 ROLLBACK |
| POST | /api/detail | 조합 상세 | 카테고리별 카드 혜택, 우대조건별 충족 여부 |

`/api/calc` 요청 예시

```json
{
  "spending": {"1": 100000, "3": 50000, "4": 200000},
  "salary_bank_id": 1,
  "conditions": [3, 6],
  "monthly_saving": 500000,
  "term": 12
}
```

응답의 `status`: `ok`(결과 목록), `low_spend`(실적을 채우는 카드가 절반 미만), `no_result`(그 기간 적금 없음).
입력이 잘못되면 400과 `error` 메시지를 돌려주고, 화면은 입력값 오류 상태를 보여준다.

## 로그인 없이 계산하는 방법

요청마다 트랜잭션 안에서 users / user_spending / user_conditions에 게스트 1명을 넣고,
같은 트랜잭션에서 VIEW로 계산한 뒤 ROLLBACK 한다. 입력값은 DB에 남지 않는다.
그래서 users.is_guest 컬럼 없이도 MVP가 돌아간다.

## 계산 기준

월 남는 돈 = 카드 혜택(v_card_benefit) − 연회비 ÷ 12 + 세후 이자 ÷ 기간
세후 이자는 정액적립 단리 공식, 이자소득세 15.4% 차감. 같은 카드는 결과에 최대 2번까지만 보여준다.

## 배포

수업 방식(TiDB Cloud + Google AI Studio)으로 배포한다: `aistudio/DEPLOY.md`.
SQL 실행 순서는 `tidb/01_setup_all.sql`에 묶여 있다 (01 → 04 → 03 앞부분 → 06 → 07 → 09 → 02 → 10, 적금을 넣은 뒤 03b).
아래는 Cloud SQL로 직접 올릴 때의 다른 방법이다.

### (다른 방법) Cloud Run + Cloud SQL for MySQL

1. Cloud SQL에서 MySQL 인스턴스를 만들고 `sql/01`~`10`을 순서대로 실행한다. `08_app_users.sql`의 비밀번호는 바꿔서 실행한다.
2. 카드 데이터는 `10_cards_official.sql`(카드사 공식 출처 기준)만 넣는다. 카드고릴라를 옮긴 수업용 데이터는 넣지 않는다.
   값을 고칠 때는 `docs/cards_official.csv`, `docs/card_benefits_official.csv`를 고치고 `python scripts/build_cards_sql.py`로 다시 만든다.
   아직 못 넣은 카드와 이유는 `docs/cards_pending.csv`에 있다.
3. DB 비밀번호를 Secret Manager에 `naegeumri-db-pw`로 저장한다.
4. 저장소 루트에서 배포한다.

```bash
gcloud run deploy naegeumri --source . --region asia-northeast3 \
  --add-cloudsql-instances 프로젝트ID:asia-northeast3:인스턴스이름 \
  --set-env-vars MYSQL_UNIX_SOCKET=/cloudsql/프로젝트ID:asia-northeast3:인스턴스이름,MYSQL_USER=naegeumri_app,MYSQL_DATABASE=finance_db \
  --set-secrets MYSQL_PASSWORD=naegeumri-db-pw:latest \
  --allow-unauthenticated
```

`FLASK_DEBUG`는 넣지 않는다. 요청 수 제한은 서버(인스턴스)마다 따로 세므로, 인스턴스를 여러 대 쓰면 `RATELIMIT_STORAGE_URI`에 Redis 주소를 넣는다.

## 금리 갱신

`scripts/load_finlife.py`를 하루 한 번 `naegeumri_loader` 계정으로 돌린다. 돌린 뒤 "우대조건 원문이 바뀐 상품" 목록이 나오면
그 상품의 `product_pref_conditions`를 다시 정리하고 `pref_review_needed`를 FALSE로 바꾼다. 그 전까지 그 상품은 결과에서 빠진다.
