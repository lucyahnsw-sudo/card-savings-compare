/**
 * 내금리 서버 (Google AI Studio 배포용, Node + Express + TiDB)
 *
 * app/server.py(Flask)와 같은 API를 같은 방식으로 제공한다.
 *   GET  /api/meta    화면에 쓸 소비처·은행·조건·기간 목록
 *   POST /api/calc    게스트로 넣고 VIEW로 순위 계산 후 ROLLBACK (DB에 남는 것 없음)
 *   POST /api/detail  조합 하나의 카드 혜택·우대조건 상세
 *
 * AI Studio Secrets에 넣을 값
 *   TIDB_HOST, TIDB_PORT(4000), TIDB_USER, TIDB_PASSWORD, TIDB_DATABASE(finance_db)
 */
import express, { Request, Response, NextFunction } from "express";
import rateLimit from "express-rate-limit";
import mysql from "mysql2/promise";
import path from "path";
import crypto from "crypto";

const pool = mysql.createPool({
  host: process.env.TIDB_HOST || "127.0.0.1",
  port: Number(process.env.TIDB_PORT || 4000),
  user: process.env.TIDB_USER,
  password: process.env.TIDB_PASSWORD,
  database: process.env.TIDB_DATABASE || "finance_db",
  // TiDB Cloud 공개 주소는 TLS가 필수. 내 컴퓨터 MySQL로 시험할 때만 TIDB_SSL=0
  ssl: process.env.TIDB_SSL === "0" ? undefined : { minVersion: "TLSv1.2", rejectUnauthorized: true },
  connectionLimit: 5,
  namedPlaceholders: true,
  decimalNumbers: true,
  charset: "utf8mb4",
});

const HIDDEN_TYPES = ["급여이체", "카드실적", "기타"];
const LOW_SPEND_SHARE = 0.5;   // 실적을 채우는 카드가 절반이 안 되면 '지출이 적을 때' 화면
const PER_CARD_LIMIT = 2;      // 결과 목록에서 같은 카드는 최대 2번
const MAX_SPEND = 100_000_000;
const MAX_SAVING = 100_000_000;
const MAX_CONDITIONS = 20;

class InputError extends Error {}
type Row = Record<string, any>;

const app = express();
app.set("trust proxy", 1);                       // Cloud Run 뒤에서 실제 접속 IP를 읽기 위해
app.use(express.json({ limit: "16kb" }));
const calcLimit = rateLimit({
  windowMs: 60_000,
  limit: Number(process.env.CALC_RATE_LIMIT || 20),
  message: { error: "요청이 많아요. 1분 뒤에 다시 해 주세요" },
});

async function q(sql: string, params: any = {}): Promise<Row[]> {
  const [rows] = await pool.query(sql, params);
  return rows as Row[];
}

// ---------------------------------------------------------------- 화면용 기준 데이터
app.get("/api/meta", async (_req, res, next) => {
  try {
    const categories = await q("SELECT category_id AS id, name FROM benefit_categories WHERE name <> '국내전체' ORDER BY category_id");
    const banks = await q(`SELECT DISTINCT f.company_id AS id, f.name FROM fin_companies f
      JOIN deposit_products dp ON dp.company_id = f.company_id AND dp.is_active
      WHERE f.company_type = '은행' ORDER BY f.name`);
    const conditions = await q("SELECT type_id AS id, name FROM pref_condition_types WHERE name NOT IN (:hidden) ORDER BY type_id", { hidden: HIDDEN_TYPES });
    const terms = await q(`SELECT o.save_term AS term, COUNT(DISTINCT o.product_id) AS products FROM rate_options o
      JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active
      WHERE o.rsrv_type = '정액' GROUP BY o.save_term ORDER BY o.save_term`);
    const [asOf] = await q("SELECT DATE_FORMAT(MAX(collected_on), '%Y-%m-%d') AS d FROM rate_history");
    res.json({ categories, banks, conditions, terms, rates_as_of: asOf?.d ?? null });
  } catch (e) { next(e); }
});

// 화면에 보여주는 id만 받는다 (10분 캐시)
let validCache: { at: number; ids: Record<string, Set<number>> } | null = null;
async function validIds() {
  if (validCache && Date.now() - validCache.at < 600_000) return validCache.ids;
  const set = (rows: Row[]) => new Set(rows.map((r) => Number(r.id)));
  const ids = {
    categories: set(await q("SELECT category_id AS id FROM benefit_categories WHERE name <> '국내전체'")),
    banks: set(await q("SELECT DISTINCT company_id AS id FROM deposit_products WHERE is_active")),
    conditions: set(await q("SELECT type_id AS id FROM pref_condition_types WHERE name NOT IN (:hidden)", { hidden: HIDDEN_TYPES })),
    terms: set(await q(`SELECT DISTINCT o.save_term AS id FROM rate_options o
      JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active WHERE o.rsrv_type = '정액'`)),
  };
  validCache = { at: Date.now(), ids };
  return ids;
}

// ---------------------------------------------------------------- 입력 검사
function toInt(v: unknown, what: string): number {
  if (typeof v === "number" && Number.isInteger(v)) return v;
  if (typeof v === "string" && /^\d+$/.test(v.trim())) return Number(v.trim());
  throw new InputError(`${what} 값이 올바르지 않아요`);
}

async function readInput(body: any) {
  if (!body || typeof body !== "object" || Array.isArray(body)) throw new InputError("요청 형식이 올바르지 않아요");
  const ids = await validIds();

  const raw = body.spending ?? {};
  if (typeof raw !== "object" || Array.isArray(raw) || Object.keys(raw).length > ids.categories.size)
    throw new InputError("지출 입력 형식이 올바르지 않아요");
  const spending = new Map<number, number>();
  for (const [k, v] of Object.entries(raw)) {
    const cat = toInt(k, "소비처");
    if (!ids.categories.has(cat)) throw new InputError("없는 소비처예요");
    const amount = toInt(v ?? 0, "지출 금액");
    if (amount < 0 || amount > MAX_SPEND) throw new InputError("지출 금액은 0원부터 1억 원까지 넣을 수 있어요");
    if (amount) spending.set(cat, amount);
  }
  if (!spending.size) throw new InputError("지출을 한 곳 이상 입력해 주세요");

  const saving = toInt(body.monthly_saving ?? 0, "납입액");
  if (saving < 10000) throw new InputError("매달 1만 원 이상 입력해 주세요");
  if (saving > MAX_SAVING) throw new InputError("납입액은 1억 원까지 넣을 수 있어요");

  const term = toInt(body.term ?? 0, "저축 기간");
  if (!ids.terms.has(term)) throw new InputError("저축 기간을 골라 주세요");

  const bank = body.salary_bank_id ? toInt(body.salary_bank_id, "월급 통장") : null;
  if (bank !== null && !ids.banks.has(bank)) throw new InputError("없는 은행이에요");

  const rawCond = body.conditions ?? [];
  if (!Array.isArray(rawCond) || rawCond.length > MAX_CONDITIONS) throw new InputError("우대조건 입력 형식이 올바르지 않아요");
  const conditions = [...new Set(rawCond.map((x: unknown) => toInt(x, "우대조건")))];
  if (conditions.some((c) => !ids.conditions.has(c))) throw new InputError("없는 우대조건이에요");
  return { spending, saving, term, bank, conditions };
}
type Input = Awaited<ReturnType<typeof readInput>>;

async function insertGuest(conn: mysql.PoolConnection, inp: Input): Promise<number> {
  const [r]: any = await conn.query("INSERT INTO users (email, nickname, monthly_saving) VALUES (:email, '게스트', :saving)",
    { email: `guest-${crypto.randomUUID()}@guest.local`, saving: inp.saving });
  const userId = r.insertId as number;
  for (const [cat, amount] of inp.spending)
    await conn.query("INSERT INTO user_spending (user_id, category_id, monthly_amount) VALUES (:u, :c, :a)", { u: userId, c: cat, a: amount });
  if (inp.bank) {
    const [[t]]: any = await conn.query("SELECT type_id FROM pref_condition_types WHERE name = '급여이체'");
    await conn.query("INSERT INTO user_conditions (user_id, type_id, company_id) VALUES (:u, :t, :c)", { u: userId, t: t.type_id, c: inp.bank });
  }
  for (const t of inp.conditions)   // 나머지 조건은 '어느 은행이든 가능' (company_id NULL)
    await conn.query("INSERT INTO user_conditions (user_id, type_id, company_id) VALUES (:u, :t, NULL)", { u: userId, t });
  return userId;
}

// 게스트를 넣고 계산한 뒤 무조건 ROLLBACK 한다
async function withGuest<T>(inp: Input, fn: (conn: mysql.PoolConnection, userId: number, total: number) => Promise<T>) {
  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();
    const userId = await insertGuest(conn, inp);
    const total = [...inp.spending.values()].reduce((a, b) => a + b, 0);
    return await fn(conn, userId, total);
  } finally {
    await conn.rollback().catch(() => {});
    conn.release();
  }
}

// ---------------------------------------------------------------- 결과 목록
const RANK_SQL = `
SELECT c.card_id, c.card_name, c.card_type, c.annual_fee, c.min_spending, cc.name AS card_company,
       o.option_id, o.save_term, o.intr_rate_type, o.base_rate, o.max_rate,
       dp.product_id, dp.product_name, dp.max_limit, dp.join_member, bank.name AS bank,
       r.my_rate, cb.card_benefit,
       LEAST(:saving, IFNULL(dp.max_limit, :saving)) AS applied_saving,
       LEAST(:saving, IFNULL(dp.max_limit, :saving))
         * r.my_rate * o.save_term * (o.save_term + 1) / 2 * 0.846 / 1200 AS interest  -- 나눗셈을 맨 뒤에 둬야 소수점이 잘리지 않는다
FROM v_my_rate r
JOIN cards c             ON c.card_id = r.card_id
JOIN fin_companies cc    ON cc.company_id = c.company_id
JOIN rate_options o      ON o.option_id = r.option_id
JOIN deposit_products dp ON dp.product_id = o.product_id
JOIN fin_companies bank  ON bank.company_id = dp.company_id
JOIN v_card_benefit cb   ON cb.user_id = r.user_id AND cb.card_id = r.card_id
WHERE r.user_id = :user_id AND o.save_term = :term AND o.rsrv_type = '정액'
  AND NOT dp.pref_review_needed`;

function shapeCombo(row: Row, term: number) {
  const feeMonth = Number(row.annual_fee) / 12, interest = Number(row.interest), cardBenefit = Number(row.card_benefit);
  return {
    card_id: row.card_id, card_name: row.card_name, card_company: row.card_company, card_type: row.card_type,
    annual_fee: row.annual_fee, min_spending: row.min_spending,
    option_id: row.option_id, product_id: row.product_id, product_name: row.product_name, bank: row.bank,
    term: row.save_term, max_limit: row.max_limit, applied_saving: Number(row.applied_saving), join_member: row.join_member,
    intr_rate_type: row.intr_rate_type, base_rate: row.base_rate, max_rate: row.max_rate, my_rate: Number(row.my_rate),
    card_benefit: Math.round(cardBenefit), fee_month: Math.round(feeMonth),
    interest: Math.round(interest), interest_month: Math.round(interest / term),
    monthly_gain: Math.round(cardBenefit - feeMonth + interest / term),
  };
}

app.post("/api/calc", calcLimit, async (req, res, next) => {
  try {
    const inp = await readInput(req.body);
    const out = await withGuest(inp, async (conn, userId, total) => {
      const [rows]: any = await conn.query(RANK_SQL, { user_id: userId, term: inp.term, saving: inp.saving });
      const all = (rows as Row[]).map((r) => shapeCombo(r, inp.term)).sort((a, b) => b.monthly_gain - a.monthly_gain);

      const [[share]]: any = await conn.query("SELECT COUNT(*) AS n, SUM(min_spending <= :t) AS ok FROM cards WHERE is_active", { t: total });
      const cardShare = share.n ? Number(share.ok || 0) / Number(share.n) : 0;

      const [noMin]: any = await conn.query(`SELECT c.card_id, c.card_name, c.annual_fee, cb.card_benefit
        FROM v_card_benefit cb JOIN cards c ON c.card_id = cb.card_id WHERE cb.user_id = :u AND c.min_spending = 0`, { u: userId });
      const noMinCards = (noMin as Row[]).map((r) => ({
        card_id: r.card_id, card_name: r.card_name, card_benefit: Math.round(Number(r.card_benefit)),
        fee_month: Math.round(r.annual_fee / 12), net: Math.round(Number(r.card_benefit) - r.annual_fee / 12),
      })).filter((x) => x.net > 0).sort((a, b) => b.net - a.net);   // 연회비가 더 큰 카드는 빼고

      const [[next]]: any = await conn.query("SELECT MIN(min_spending) AS m FROM cards WHERE is_active AND min_spending > :t", { t: total });
      const [terms]: any = await conn.query(`SELECT DISTINCT o.save_term FROM rate_options o
        JOIN deposit_products dp ON dp.product_id = o.product_id AND dp.is_active WHERE o.rsrv_type = '정액' ORDER BY o.save_term`);
      return { all, cardShare, noMinCards, next: next.m ? Number(next.m) : null, terms, total };
    });

    const combos: any[] = [], seen = new Set<string>(), perCard = new Map<number, number>();
    for (const r of out.all) {
      const key = `${r.card_id}-${r.product_id}`;
      if (seen.has(key) || (perCard.get(r.card_id) || 0) >= PER_CARD_LIMIT) continue;
      seen.add(key); perCard.set(r.card_id, (perCard.get(r.card_id) || 0) + 1); combos.push(r);
      if (combos.length === 20) break;
    }
    const status = !combos.length ? "no_result" : out.cardShare < LOW_SPEND_SHARE ? "low_spend" : "ok";
    res.json({
      status, total_spending: out.total, card_share: Math.round(out.cardShare * 100) / 100,
      input: { term: inp.term, monthly_saving: inp.saving }, combos, no_min_cards: out.noMinCards.slice(0, 5),
      other_terms: (out.terms as Row[]).map((t) => t.save_term).filter((t) => t !== inp.term),
      needed_spending: out.next ? out.next - out.total : 0,
    });
  } catch (e) { next(e); }
});

// ---------------------------------------------------------------- 조합 상세
app.post("/api/detail", calcLimit, async (req, res, next) => {
  try {
    const inp = await readInput(req.body);
    const cardId = toInt(req.body.card_id, "카드"), optionId = toInt(req.body.option_id, "적금");
    const out = await withGuest(inp, async (conn, userId, total) => {
      const [rows]: any = await conn.query(RANK_SQL + " AND r.card_id = :card_id AND r.option_id = :option_id",
        { user_id: userId, term: inp.term, saving: inp.saving, card_id: cardId, option_id: optionId });
      if (!rows.length) return null;
      const row = rows[0], combo = shapeCombo(row, inp.term);
      const [[bt]]: any = await conn.query("SELECT base_spending FROM v_user_total WHERE user_id = :u", { u: userId });
      const metMin = total >= row.min_spending;

      const [bRows]: any = await conn.query(`SELECT bc.name AS category, b.rate, b.monthly_limit, b.description,
          CASE WHEN bc.name = '국내전체' THEN :base_total ELSE IFNULL(s.monthly_amount, 0) END AS spend
        FROM card_benefits b JOIN benefit_categories bc ON bc.category_id = b.category_id
        LEFT JOIN user_spending s ON s.category_id = b.category_id AND s.user_id = :u
        WHERE b.card_id = :card ORDER BY spend DESC, b.benefit_id`, { base_total: Number(bt.base_spending), u: userId, card: cardId });
      // 업종 혜택률은 '국내전체' 기본률을 뺀 값으로 저장돼 있어서, 화면에는 더해서 보여준다
      const base = (bRows as Row[]).find((b) => b.category === "국내전체")?.rate ?? 0;
      const benefits = (bRows as Row[]).map((b) => {
        const raw = Number(b.spend) * Number(b.rate) / 100;
        const amount = b.monthly_limit === null ? raw : Math.min(raw, b.monthly_limit);
        return { category: b.category, rate: b.category === "국내전체" ? Number(b.rate) : Math.round((Number(b.rate) + base) * 100) / 100,
          stored_rate: Number(b.rate), base_included: b.category !== "국내전체" && base > 0, spend: Number(b.spend), limit: b.monthly_limit, description: b.description,
          amount: metMin ? Math.round(amount) : 0 };
      });

      const [cRows]: any = await conn.query(`SELECT ty.name AS type, pc.bonus_rate, pc.description, pc.required_amount, card_co.name AS card_company,
          CASE WHEN ty.name = '카드실적' THEN (pc.card_company_id = c.company_id AND :total >= IFNULL(pc.required_amount, 0))
               ELSE EXISTS (SELECT 1 FROM user_conditions uc WHERE uc.user_id = :u AND uc.type_id = pc.type_id
                            AND (uc.company_id = dp.company_id OR uc.company_id IS NULL)) END AS met
        FROM product_pref_conditions pc
        JOIN pref_condition_types ty ON ty.type_id = pc.type_id
        JOIN deposit_products dp ON dp.product_id = pc.product_id
        JOIN cards c ON c.card_id = :card
        LEFT JOIN fin_companies card_co ON card_co.company_id = pc.card_company_id
        WHERE pc.product_id = :p ORDER BY met DESC, pc.bonus_rate DESC, pc.pc_id`, { total, u: userId, card: cardId, p: row.product_id });
      const conditions = (cRows as Row[]).map((c) => ({ type: c.type, bonus_rate: Number(c.bonus_rate), description: c.description,
        required_amount: c.required_amount, card_company: c.card_company, met: Boolean(Number(c.met)) }));
      return { combo, total_spending: total, met_min_spending: metMin, base_rate: base, benefits, conditions };
    });
    if (!out) return res.status(404).json({ error: "조합을 찾지 못했어요" });
    res.json(out);
  } catch (e) { next(e); }
});

app.get("/healthz", (_req, res) => { res.send("ok"); });

// ---------------------------------------------------------------- 화면 (public/index.html, app.js, style.css)
const PUBLIC = path.join(process.cwd(), "public");
app.get("/", (_req, res) => res.sendFile(path.join(PUBLIC, "index.html")));
app.get(["/app.js", "/style.css", "/card-images.js"], (req, res) => res.sendFile(path.join(PUBLIC, req.path)));

// ---------------------------------------------------------------- 오류 응답 (화면엔 짧게, 자세한 건 로그에만)
app.use((err: any, _req: Request, res: Response, _next: NextFunction) => {
  if (err instanceof InputError) return res.status(400).json({ error: err.message });
  if (err?.type === "entity.too.large") return res.status(413).json({ error: "요청이 너무 커요" });
  if (err?.type === "entity.parse.failed") return res.status(400).json({ error: "요청 형식이 올바르지 않아요" });
  console.error(err);
  res.status(err?.code && String(err.code).startsWith("ER_") || err?.code === "ECONNREFUSED" ? 503 : 500)
     .json({ error: "잠시 후 다시 시도해 주세요" });
});

const PORT = Number(process.env.PORT || 3000);
app.listen(PORT, "0.0.0.0", () => console.log(`내금리 서버 :${PORT}`));
