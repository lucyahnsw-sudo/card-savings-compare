# 내금리 배포: TiDB Cloud + Google AI Studio

> 체크리스트·프롬프트·화면 가이드는 `aistudio/guide/`에 따로 있다. 처음이면 `guide/00_순서.md`부터.

수업 자료(book-compass)와 같은 순서다. DB는 TiDB Cloud Starter, 화면과 서버는 AI Studio에서 만들어 Publish 한다.
Flask(`app/server.py`)는 내 컴퓨터에서 시험할 때만 쓰고, 배포는 이 폴더의 `server.ts`(Node)로 한다. 두 서버는 같은 API를 돌려준다.

```
[휴대폰 브라우저] → [AI Studio 앱 (Cloud Run, *.ai.studio)]
                       server.ts  ── TLS, 포트 4000 ──→ [TiDB Cloud: finance_db]
                       public/ (index.html, app.js, style.css)          ↑
[GitHub Actions 매일 06:17] → scripts/load_finlife.py ── 금리·상품 ──────┘
```

## 1. TiDB Cloud에 DB 만들기

1. tidbcloud.com → Create Resource → **Starter**, MySQL Compatible, 리전 Tokyo (ap-northeast-1)
2. SQL Editor에서 `tidb/01_setup_all.sql` 전체를 붙여넣고 실행 → 마지막 확인 결과가 cards 30, card_benefits 78, benefit_categories 15 이면 성공
3. Connect → Public Endpoint → Generate Password. HOST, PORT(4000), USERNAME(`접두어.root`), PASSWORD를 메모
4. (선택) `tidb/02_app_user.sql`로 화면 서버 전용 계정을 만든다. 접두어를 꼭 바꿀 것

## 2. 적금 금리 넣기

API 키가 아직 없으면 SQL Editor에서 `tidb/03_savings_snapshot.sql`(2026-11-27 금융상품한눈에 공시, 은행 정액적립 적금 17개)을 먼저 실행한다.
키가 생기면 아래 스크립트가 같은 상품을 덮어쓴다.


내 컴퓨터에서 `.env`를 TiDB로 바꾸고 한 번 돌린다.

```
MYSQL_HOST=gateway01.ap-northeast-1.prod.aws.tidbcloud.com   # Connect 창의 HOST
MYSQL_PORT=4000
MYSQL_USER=접두어.root
MYSQL_PASSWORD=...
MYSQL_DATABASE=finance_db
MYSQL_SSL=1
```

```bash
python scripts/load_finlife.py
```

그다음 SQL Editor에서 `sql/03b_pref_conditions_portable.sql`을 실행한다. 맨 아래 확인 결과에서 conditions가 0인 상품은
금융상품한눈에 상품 이름이 바뀐 것이니 그 줄의 이름을 고쳐서 다시 실행한다.
(`03_pref_conditions.sql`은 내 로컬 DB의 상품 번호를 그대로 써서 TiDB에서는 다른 상품에 붙는다. TiDB에는 03b만 쓴다)

매일 자동으로 받으려면 GitHub 저장소 Settings → Secrets에 `FINLIFE_API_KEY`, `TIDB_HOST`, `TIDB_USER`, `TIDB_PASSWORD`를 넣는다.
`.github/workflows/finlife-daily.yml`이 매일 06:17에 돈다. Actions 탭에서 "Run workflow"로 바로 시험할 수 있다.
GitHub 서버가 해외에 있어서 금융상품한눈에가 막으면 실패 로그가 남는다. 그때는 내 컴퓨터에서 돌린다.

## 3. AI Studio에서 앱 만들기

1. aistudio.google.com → Build → New app
2. 처음 프롬프트에 아래를 그대로 붙여넣는다 (Gemini가 화면을 새로 디자인하지 않게 막는 문장이 중요하다)

```
Node.js + Express 서버 하나로 된 앱을 만들어줘. 화면을 새로 디자인하지 말고, 내가 줄 파일을 그대로 쓸 거야.
- 서버 진입점: server.ts (Express). package.json의 start/dev 스크립트는 "tsx server.ts"
- 의존성: express, express-rate-limit, mysql2, tsx (+ @types/express, @types/node, typescript)
- 정적 파일: public/index.html, public/app.js, public/style.css (React, Vite 쓰지 말 것)
- Gemini API는 쓰지 않는다
파일 틀만 만들고 내용은 비워 둬. 내가 붙여넣을게.
```

3. 코드 화면에서 이 폴더의 파일을 같은 이름으로 붙여넣는다: `server.ts`, `package.json`, `tsconfig.json`, `public/index.html`, `public/app.js`, `public/style.css`
   - AI Studio가 React 틀(src/, vite.config 등)을 이미 만들었으면 "React와 Vite 파일을 지우고 server.ts가 public 폴더를 서빙하게 해줘"라고 한 번 더 말한다
4. 오른쪽 위 Settings → **Secrets**에 추가

| Name | Value |
|---|---|
| TIDB_HOST | Connect 창의 HOST |
| TIDB_PORT | 4000 |
| TIDB_USER | 접두어.naegeumri_app (또는 접두어.root) |
| TIDB_PASSWORD | 비밀번호 |
| TIDB_DATABASE | finance_db |

   Secrets는 서버(server.ts)에서만 읽힌다. app.js에 비밀번호를 넣으면 브라우저에 그대로 보이니 절대 넣지 않는다.

5. 미리보기에서 온보딩 → 소비처 → 금액 → 은행 → 조건 → 납입액 → 기간 → 결과 → 상세까지 눌러 본다
6. **Publish** → Cloud Run 배포 (`이름.ai.studio` 주소를 고를 수 있다)

## 4. 배포 뒤 확인

- `https://주소/healthz`가 ok
- `https://주소/api/meta`의 `rates_as_of`가 오늘이나 어제 날짜
- 결과 화면 맨 아래 문구에 금리 기준일이 보이는지
- 같은 입력을 1분에 21번 넘게 보내면 "요청이 많아요"가 나오는지

## TiDB에서 MySQL과 다른 점 (알고 있으면 되는 것)

- CHECK 제약(`CHECK (rate > 0)` 등)은 TiDB 기본 설정에서 저장은 되지만 검사하지 않는다. 그래서 값 검사는 `scripts/build_cards_sql.py`가 SQL을 만들 때 한다
- 사용자 이름 앞에 클러스터 접두어가 붙는다 (`4Aas2hw.root`)
- 공개 주소는 TLS 접속만 받는다. 서버(`ssl: minVersion TLSv1.2`)와 스크립트(`MYSQL_SSL=1`)에 이미 넣어 두었다
- Starter는 일정 시간 쓰지 않으면 잠들어서 첫 요청이 몇 초 느릴 수 있다
