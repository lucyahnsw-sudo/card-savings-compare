// 미리보기용: server.ts의 /api/meta, /api/calc, /api/detail을 브라우저 안에서 같은 규칙으로 계산한다.
// 데이터(window.NAEGEUMRI_DATA)는 finance_db에서 그대로 뽑은 것. 배포판은 server.ts + TiDB를 쓴다.
(function () {
  const D = window.NAEGEUMRI_DATA;
  const HIDDEN = ['급여이체', '카드실적', '기타'];
  const catById = new Map(D.categories.map(c => [c.id, c]));
  const typeById = new Map(D.types.map(t => [t.id, t]));
  const typeByName = new Map(D.types.map(t => [t.name, t]));
  const compById = new Map(D.banks.map(b => [b.id, b]));
  const prodById = new Map(D.products.map(p => [p.product_id, p]));
  const cardById = new Map(D.cards.map(c => [c.card_id, c]));
  const BASE_CAT = D.categories.find(c => c.name === '국내전체').id;
  const activeOpts = D.options.filter(o => prodById.has(o.product_id) && o.rsrv_type === '정액');

  class InputError extends Error {}
  const showCats = D.categories.filter(c => c.name !== '국내전체');
  const bankIds = [...new Set(D.products.map(p => p.company_id))];
  const showConds = D.types.filter(t => !HIDDEN.includes(t.name));
  const terms = [...new Set(activeOpts.map(o => o.save_term))].sort((a, b) => a - b);

  function meta() {
    return {
      categories: showCats.map(c => ({ id: c.id, name: c.name })),
      banks: bankIds.map(id => ({ id, name: compById.get(id).name })).sort((a, b) => a.name.localeCompare(b.name, 'ko')),
      conditions: showConds.map(t => ({ id: t.id, name: t.name })),
      terms: terms.map(term => ({ term, products: new Set(activeOpts.filter(o => o.save_term === term).map(o => o.product_id)).size })),
      rates_as_of: D.rates_as_of,
    };
  }

  function toInt(v, what) {
    if (typeof v === 'number' && Number.isInteger(v)) return v;
    if (typeof v === 'string' && /^\d+$/.test(v.trim())) return Number(v.trim());
    throw new InputError(`${what} 값이 올바르지 않아요`);
  }
  function readInput(body) {
    const spending = new Map();
    for (const [k, v] of Object.entries(body.spending || {})) {
      const cat = toInt(k, '소비처');
      if (!showCats.some(c => c.id === cat)) throw new InputError('없는 소비처예요');
      const a = toInt(v ?? 0, '지출 금액');
      if (a < 0 || a > 1e8) throw new InputError('지출 금액은 0원부터 1억 원까지 넣을 수 있어요');
      if (a) spending.set(cat, a);
    }
    if (!spending.size) throw new InputError('지출을 한 곳 이상 입력해 주세요');
    const saving = toInt(body.monthly_saving ?? 0, '납입액');
    if (saving < 10000) throw new InputError('매달 1만 원 이상 입력해 주세요');
    if (saving > 1e8) throw new InputError('납입액은 1억 원까지 넣을 수 있어요');
    const term = toInt(body.term ?? 0, '저축 기간');
    if (!terms.includes(term)) throw new InputError('저축 기간을 골라 주세요');
    const bank = body.salary_bank_id ? toInt(body.salary_bank_id, '월급 통장') : null;
    if (bank !== null && !bankIds.includes(bank)) throw new InputError('없는 은행이에요');
    const conditions = [...new Set((body.conditions || []).map(x => toInt(x, '우대조건')))];
    if (conditions.some(c => !showConds.some(t => t.id === c))) throw new InputError('없는 우대조건이에요');
    // user_conditions: 급여이체는 그 은행, 나머지는 어느 은행이든
    const userConds = conditions.map(t => ({ type: t, company: null }));
    if (bank) userConds.push({ type: typeByName.get('급여이체').id, company: bank });
    const total = [...spending.values()].reduce((a, b) => a + b, 0);
    const baseSpending = [...spending].filter(([c]) => !catById.get(c).base_excluded).reduce((a, [, v]) => a + v, 0);
    return { spending, saving, term, bank, conditions, userConds, total, baseSpending };
  }

  // v_card_benefit
  function cardBenefit(card, inp) {
    if (inp.total < card.min_spending) return 0;
    let sum = 0;
    for (const b of D.benefits) {
      if (b.card_id !== card.card_id) continue;
      const spend = b.category_id === BASE_CAT ? inp.baseSpending : (inp.spending.get(b.category_id) || 0);
      if (b.category_id !== BASE_CAT && !inp.spending.has(b.category_id)) continue;
      const raw = spend * b.rate / 100;
      sum += b.monthly_limit == null ? raw : Math.min(raw, b.monthly_limit);
    }
    return sum;
  }
  // 우대조건 하나가 충족되는지 (v_my_rate와 같은 규칙)
  function condMet(pc, card, prod, inp) {
    const ty = typeById.get(pc.type_id).name;
    if (ty === '카드실적') return pc.card_company_id === card.company_id && pc.required_amount != null && inp.total >= pc.required_amount;
    return inp.userConds.some(u => u.type === pc.type_id && (u.company === prod.company_id || u.company === null));
  }
  function myRate(card, opt, inp) {
    const prod = prodById.get(opt.product_id);
    const bonus = D.prefs.filter(pc => pc.product_id === opt.product_id && condMet(pc, card, prod, inp)).reduce((a, pc) => a + pc.bonus_rate, 0);
    return Math.min(opt.max_rate, opt.base_rate + bonus);
  }
  function combo(card, opt, inp) {
    const prod = prodById.get(opt.product_id);
    const rate = myRate(card, opt, inp), cb = cardBenefit(card, inp);
    const applied = Math.min(inp.saving, prod.max_limit ?? inp.saving);
    // DB(DECIMAL)와 같은 값이 나오게 정수로 계산: 납입액 × 금리(%) × n(n+1)/2 × 0.846 / 1200
    const n = opt.save_term, num = BigInt(applied) * BigInt(Math.round(rate * 100)) * BigInt(n * (n + 1) / 2) * 846n;
    const den = 1200n * 100n * 1000n, interest = Number(num) / Number(den), interestRounded = Number((num * 2n + den) / (2n * den));
    const feeMonth = card.annual_fee / 12;
    return {
      card_id: card.card_id, card_name: card.card_name, card_company: compById.get(card.company_id).name, card_type: card.card_type,
      annual_fee: card.annual_fee, min_spending: card.min_spending,
      option_id: opt.option_id, product_id: prod.product_id, product_name: prod.product_name, bank: compById.get(prod.company_id).name,
      term: opt.save_term, max_limit: prod.max_limit, applied_saving: applied, join_member: prod.join_member,
      intr_rate_type: opt.intr_rate_type, base_rate: opt.base_rate, max_rate: opt.max_rate, my_rate: rate,
      card_benefit: Math.round(cb), fee_month: Math.round(feeMonth), interest: interestRounded,
      interest_month: Math.round(interest / opt.save_term), monthly_gain: Math.round(cb - feeMonth + interest / opt.save_term),
    };
  }
  const rankOpts = inp => activeOpts.filter(o => o.save_term === inp.term && !prodById.get(o.product_id).pref_review_needed);

  function calc(body) {
    const inp = readInput(body);
    const all = [];
    for (const card of D.cards) for (const o of rankOpts(inp)) all.push(combo(card, o, inp));
    all.sort((a, b) => b.monthly_gain - a.monthly_gain);
    const combos = [], seen = new Set(), per = new Map();
    for (const r of all) {
      const k = r.card_id + '-' + r.product_id;
      if (seen.has(k) || (per.get(r.card_id) || 0) >= 2) continue;
      seen.add(k); per.set(r.card_id, (per.get(r.card_id) || 0) + 1); combos.push(r);
      if (combos.length === 20) break;
    }
    const share = D.cards.filter(c => c.min_spending <= inp.total).length / D.cards.length;
    const noMin = D.cards.filter(c => c.min_spending === 0).map(c => {
      const cb = cardBenefit(c, inp);
      return { card_id: c.card_id, card_name: c.card_name, card_benefit: Math.round(cb), fee_month: Math.round(c.annual_fee / 12), net: Math.round(cb - c.annual_fee / 12) };
    }).filter(x => x.net > 0).sort((a, b) => b.net - a.net);
    const higher = D.cards.map(c => c.min_spending).filter(m => m > inp.total);
    const next = higher.length ? Math.min(...higher) : null;
    return {
      status: !combos.length ? 'no_result' : share < 0.5 ? 'low_spend' : 'ok',
      total_spending: inp.total, card_share: Math.round(share * 100) / 100,
      input: { term: inp.term, monthly_saving: inp.saving }, combos, no_min_cards: noMin.slice(0, 5),
      other_terms: terms.filter(t => t !== inp.term), needed_spending: next ? next - inp.total : 0,
    };
  }

  function detail(body) {
    const inp = readInput(body);
    const card = cardById.get(toInt(body.card_id, '카드'));
    const opt = D.options.find(o => o.option_id === toInt(body.option_id, '적금'));
    if (!card || !opt || !rankOpts(inp).includes(opt)) return null;
    const c = combo(card, opt, inp), prod = prodById.get(opt.product_id);
    const metMin = inp.total >= card.min_spending;
    const rows = D.benefits.filter(b => b.card_id === card.card_id).map(b => ({
      ...b, category: catById.get(b.category_id).name,
      spend: b.category_id === BASE_CAT ? inp.baseSpending : (inp.spending.get(b.category_id) || 0),
    })).sort((a, b) => (b.spend - a.spend) || (a.benefit_id - b.benefit_id));
    const base = rows.find(b => b.category === '국내전체')?.rate ?? 0;
    const benefits = rows.map(b => {
      const raw = b.spend * b.rate / 100, amount = b.monthly_limit == null ? raw : Math.min(raw, b.monthly_limit);
      return { category: b.category, rate: b.category === '국내전체' ? b.rate : Math.round((b.rate + base) * 100) / 100,
        stored_rate: b.rate, base_included: b.category !== '국내전체' && base > 0, spend: b.spend, limit: b.monthly_limit,
        description: b.description, amount: metMin ? Math.round(amount) : 0 };
    });
    const conditions = D.prefs.filter(pc => pc.product_id === prod.product_id).map(pc => ({ pc_id: pc.pc_id,
      type: typeById.get(pc.type_id).name, bonus_rate: pc.bonus_rate, description: pc.description, required_amount: pc.required_amount,
      card_company: pc.card_company_id ? compById.get(pc.card_company_id)?.name ?? null : null, met: condMet(pc, card, prod, inp),
    })).sort((a, b) => (b.met - a.met) || (b.bonus_rate - a.bonus_rate) || (a.pc_id - b.pc_id)).map(({ pc_id, ...c }) => c);
    return { combo: c, total_spending: inp.total, met_min_spending: metMin, base_rate: base, benefits, conditions };
  }

  const json = (status, obj) => new Response(JSON.stringify(obj), { status, headers: { 'Content-Type': 'application/json' } });
  const realFetch = window.fetch.bind(window);
  window.fetch = async (url, opts = {}) => {
    const path = String(url).replace(/^https?:\/\/[^/]+/, '');
    if (!path.startsWith('/api/')) return realFetch(url, opts);
    try {
      const body = opts.body ? JSON.parse(opts.body) : {};
      if (path === '/api/meta') return json(200, meta());
      if (path === '/api/calc') return json(200, calc(body));
      if (path === '/api/detail') { const d = detail(body); return d ? json(200, d) : json(404, { error: '조합을 찾지 못했어요' }); }
      return json(404, { error: '없는 주소예요' });
    } catch (e) {
      if (e instanceof InputError) return json(400, { error: e.message });
      console.error(e); return json(500, { error: '잠시 후 다시 시도해 주세요' });
    }
  };
  window.__naegeumri = { meta, calc, detail };
})();
