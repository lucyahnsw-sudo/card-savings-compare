// 내금리 MVP 프론트: 화면 상태 하나로 돌리는 단일 페이지
// 데이터는 모두 /api/meta, /api/calc, /api/detail 에서 받는다 (server.py)

const $app = document.getElementById('app');
const won = n => Math.round(n).toLocaleString('ko-KR');
// 부호 붙인 금액: 이득이면 +, 손해면 − (마이너스 기호)
const signed = n => (Math.round(n) < 0 ? '−' : '+') + Math.abs(Math.round(n)).toLocaleString('ko-KR');
const man = n => (n % 10000 === 0 ? `${n / 10000}만` : `${(n / 10000).toFixed(1)}만`) + ' 원';
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));

const svgI = d => `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
// 소비처 라인 아이콘 (이모지 대신)
const ICON = {'교통': svgI('<rect x="5" y="3" width="14" height="14" rx="3"/><path d="M5 11h14M8 21l1.5-4M16 21l-1.5-4"/><circle cx="8.5" cy="14" r=".6"/><circle cx="15.5" cy="14" r=".6"/>'),
  '통신': svgI('<rect x="7" y="2.5" width="10" height="19" rx="2.5"/><path d="M11 18.5h2"/>'),
  '커피': svgI('<path d="M5 8h11v5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5z"/><path d="M16 9.5h1.5a2.5 2.5 0 0 1 0 5H16M8 3.5v2M11 3v2.5"/>'),
  '쇼핑': svgI('<path d="M5 8h14l-1 12H6z"/><path d="M9 8V6.5a3 3 0 0 1 6 0V8"/>'),
  '해외결제': svgI('<circle cx="12" cy="12" r="8.5"/><path d="M3.5 12h17M12 3.5c2.5 2.3 3.5 5.3 3.5 8.5s-1 6.2-3.5 8.5c-2.5-2.3-3.5-5.3-3.5-8.5s1-6.2 3.5-8.5z"/>'),
  '배달': svgI('<circle cx="6.5" cy="17" r="2.5"/><circle cx="17.5" cy="17" r="2.5"/><path d="M9 17h6M14 7h3l2.5 7.5M4 13h7l3-6"/>'),
  '디지털구독': svgI('<rect x="3" y="5" width="18" height="12" rx="2"/><path d="M10 9l4 2-4 2zM8 20.5h8"/>'),
  '간편결제': svgI('<rect x="3" y="6" width="18" height="12" rx="2.5"/><path d="M3 10h18M7 14.5h3"/>'),
  '마트/편의점': svgI('<path d="M3 4h2.5l2 11h10.5l2-8H6.5"/><circle cx="9" cy="19" r="1.3"/><circle cx="17" cy="19" r="1.3"/>'),
  '공과금': svgI('<path d="M6 3h12v18l-3-2-3 2-3-2-3 2z"/><path d="M9 8h6M9 12h6"/>'),
  '주유': svgI('<path d="M5 20V5a2 2 0 0 1 2-2h5a2 2 0 0 1 2 2v15M3.5 20h12M5 10h9"/><path d="M14 8l3 3v6a1.5 1.5 0 0 0 3 0V9l-2.5-2.5"/>'),
  '음식점': svgI('<path d="M7 3v8M5 3v4.5a2 2 0 0 0 4 0V3M7 11v10M16.5 21V3c-2 1.5-3 4-3 7h3"/>'),
  '뷰티/패션': svgI('<path d="M9.5 3h5v5h-5zM8 8h8l1 13H7z"/>'),
  '영화': svgI('<path d="M4 7.5V6a1.5 1.5 0 0 1 1.5-1.5h13A1.5 1.5 0 0 1 20 6v1.5a2 2 0 0 0 0 4V13a2 2 0 0 0 0 4v1.5a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 4 18.5V17a2 2 0 0 0 0-4v-1.5a2 2 0 0 0 0-4z"/><path d="M10 4.5v15" stroke-dasharray="2 2"/>')};
const COND_HELP = {'자동이체':'공과금이나 카드값을 이 통장에서 빠져나가게 할 수 있어요','첫거래':'처음 거래하는 은행이어도 괜찮아요',
  '비대면가입':'앱으로 가입할 수 있어요','마케팅동의':'은행 광고 수신에 동의할 수 있어요','청약보유':'주택청약 통장이 있어요'};

const state = {
  meta: null, screen: 'splash', onboard: 0,
  picked: [], spending: {}, bank: undefined, conditions: [],
  saving: 0, term: null, result: null, detail: null, selected: null,
};

const BACK = `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M15 18l-6-6 6-6"/></svg>`;
const topBar = (title, back) => `<div class="top">${back ? `<button class="icon-btn" data-go="${back}" aria-label="이전">${BACK}</button>` : ''}<span class="title">${title}</span></div>`;
const head = (step, title, sub) => `<div class="head">${step ? `<span class="step"><b>${step}</b> / 3</span>` : ''}<h1>${title}</h1>${sub ? `<p>${sub}</p>` : ''}</div>`;
// 카드 앞면 이미지: public/card-images.js의 CARD_IMAGES[카드 이름]. 없으면 기본 카드 그림
const cardImg = (name) => (window.CARD_IMAGES || {})[name] || '';
const cardThumb = (name) => cardImg(name) ? `<img class="card-thumb" src="${cardImg(name)}" alt="" loading="lazy" onerror="this.remove()">` : `<span class="card-thumb card-thumb-empty" aria-hidden="true"></span>`;
const cardArt = (label, name) => `<div class="art" aria-hidden="true">
  ${cardImg(name) ? `<img class="card-photo" src="${cardImg(name)}" alt="" style="left:calc(50% - 16px);top:60px" onerror="this.remove()">` : `<div class="card" style="left:calc(50% - 84px);top:60px;width:168px;height:108px;transform:rotate(-10deg)"><div class="chipgold"></div></div>`}
  <div class="coin" style="left:calc(50% + 40px);top:140px;width:58px;height:58px">${label || '%'}</div></div>`;

const store = {
  get(k) { try { return JSON.parse(localStorage.getItem(k)); } catch { return null; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch {} },
};
const SVG = (d, w = 22, sw = 2) => `<svg width="${w}" height="${w}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${d}</svg>`;
const I = {
  home: '<path d="M4 11l8-7 8 7v9H4z"/><path d="M10 20v-5h4v5"/>',
  bars: '<path d="M6 20V10M12 20V4M18 20v-7"/>',
  calc: '<rect x="5" y="3" width="14" height="18" rx="2"/><path d="M9 7h6M9 11h2M13 11h2M9 15h2M13 15h2"/>',
  search: '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
  clock: '<circle cx="12" cy="12" r="8"/><path d="M12 7v5l3 2"/>',
  up: '<path d="M5 17l5-5 3 3 6-7"/><path d="M15 8h4v4"/>',
};
const cardPic = (url, w, h, alt = '') => url
  ? `<img class="cardimg" src="${esc(url)}" alt="${esc(alt)}" width="${w}" height="${h}" style="width:${w}px;height:${h}px" referrerpolicy="no-referrer" onerror="this.outerHTML='<span class=&quot;cardph&quot; style=&quot;width:${w}px;height:${h}px&quot;></span>'">`
  : `<span class="cardph" style="width:${w}px;height:${h}px" aria-hidden="true"></span>`;
const tabbar = cur => `<nav class="tabbar" aria-label="하단 메뉴">
  <button data-go="home" ${cur === 'home' ? 'aria-current="page"' : ''}>${SVG(I.home)}홈</button>
  <button data-go="results" ${cur === 'results' ? 'aria-current="page"' : ''} ${state.result && state.result.combos && state.result.combos.length ? '' : 'disabled'}>${SVG(I.bars)}내 조합</button>
  <button data-act="startCalc">${SVG(I.calc)}계산</button></nav>`;

function go(screen) { state.screen = screen; render(); window.scrollTo(0, 0); }

// ---------------------------------------------------------------- API
async function api(path, body) {
  const res = await fetch(path, body ? {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify(body)} : {});
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw Object.assign(new Error(data.error || '서버 오류'), {status: res.status});
  return data;
}
const payload = () => ({
  spending: Object.fromEntries(state.picked.map(id => [id, state.spending[id] || 0])),
  salary_bank_id: state.bank || null, conditions: state.conditions,
  monthly_saving: state.saving, term: state.term,
});
const totalSpend = () => state.picked.reduce((s, id) => s + (state.spending[id] || 0), 0);

async function runCalc() {
  go('loading');
  try {
    const [r] = await Promise.all([api('/api/calc', payload()), new Promise(ok => setTimeout(ok, 700))]);
    state.result = r;
    if (r.combos && r.combos.length) store.set('last', {at: Date.now(), input: payload(), picked: state.picked, spending: state.spending,
      bank: state.bank, conditions: state.conditions, result: r});
    go(r.status === 'no_result' ? 'noResult' : r.status === 'low_spend' ? 'lowSpend' : 'results');
  } catch (e) {
    state.error = e.message; go('fail');
  }
}
async function openDetail(i) {
  state.selected = state.result.combos[i]; state.detail = null; go('detail');
  try {
    state.detail = await api('/api/detail', {...payload(), card_id: state.selected.card_id, option_id: state.selected.option_id});
  } catch (e) { state.detail = {error: e.message}; }
  if (state.screen === 'detail') render();
}

// ---------------------------------------------------------------- 화면
const screens = {
  splash: () => `<section class="screen splash" id="splash"><h1>최고금리 말고<br>내가 받을<br>진짜 금리</h1>
    <div class="pc o" aria-hidden="true"></div><div class="pc w" aria-hidden="true"><i></i><div><span>내 금리</span><b>4.25%</b></div></div>
    <div class="pill" aria-hidden="true">+0.3%p</div><div class="name">내금리</div></section>`,

  home: () => {
    const last = store.get('last'), seen = new Set();
    const combos = last ? last.result.combos.map((c, i) => ({...c, idx: i})).filter(c => !seen.has(c.card_id) && seen.add(c.card_id)).slice(0, 5) : [];
    const sp = last ? last.result.total_spending : 0;
    const d = last ? new Date(last.at) : null;
    const top1 = combos[0];
    return `<section class="screen home">
      <div class="home-top">
        <div class="home-bar"><span class="logo">${SVG(I.up, 22, 2.2)}내금리</span></div>
        <div class="home-hero"><p>카드 바꾸면 적금 금리가 오른다?</p>
          <h1>내 소비로 받을 수 있는<br><em>진짜 금리</em> 확인하기</h1>
          <span class="mini" aria-hidden="true">${top1 && (cardImg(top1.card_name) || top1.image_url) ? `<img src="${esc(cardImg(top1.card_name) || top1.image_url)}" alt="" referrerpolicy="no-referrer" onerror="this.remove()">` : ''}</span><span class="plus" aria-hidden="true">+0.3%p</span></div>
      </div>
      <div class="calc-card">
        <div class="calc-tabs" role="tablist"><button role="tab" aria-selected="true">카드+적금</button></div>
        <div class="calc-body">
          <button class="cell" data-act="startCalc"><span>한 달 카드 소비</span><b>${last ? man(sp) : '입력하기'}</b></button>
          <div class="calc-row">
            <button class="cell v" data-act="startCalc"><span>월 납입</span><b>${last ? man(last.input.monthly_saving) : '-'}</b></button>
            <button class="cell v" data-act="startCalc"><span>기간</span><b>${last ? last.input.term + '개월' : '-'}</b></button>
          </div>
          <button class="btn" data-act="startCalc">${SVG(I.search, 18, 2.2)}내 금리 계산하기</button>
        </div>
      </div>
      <div class="h-sec"><h2>최근 계산 내역</h2>
        ${last ? `<button class="recent" data-act="openLast"><span class="ic" style="color:var(--accent-ink)">${SVG(I.clock, 18)}</span>
          <span class="tx"><b>월 ${man(sp)} · ${last.input.term}개월</b><small>${d.getMonth() + 1}.${String(d.getDate()).padStart(2, '0')} · 조합 ${last.result.combos.length}개</small></span>
          <span class="g">월 ${won(top1.monthly_gain)}원</span></button>`
        : `<div class="empty">아직 계산한 내역이 없어요</div>`}</div>
      ${combos.length ? `<div class="h-sec"><h2>내 조건 추천 조합 <button data-act="openLast">전체보기</button></h2>
        <div class="hscroll">${combos.map(c => `<button class="rec" data-act="openLast" data-idx="${c.idx}"><span class="im">${cardPic(cardImg(c.card_name) || c.image_url, 96, 60, c.card_name)}</span>
          <span class="tx"><small>${esc(c.card_name)}</small><small>+ ${esc(c.product_name)}</small><b>월 ${won(c.monthly_gain)}원</b></span></button>`).join('')}</div></div>` : ''}
      ${tabbar('home')}</section>`;
  },

  onboard: () => {
    const slides = [
      ['카드 혜택, 실적을 못 채우면<br>0원이에요', '내 지출로 실제 받는 혜택만 계산해요', '0원'],
      ['적금 최고금리는<br>조건을 다 채워야 나와요', '내가 채울 수 있는 조건만 넣어서 계산해요', '%'],
      ['카드와 적금을 같이 보면<br>순위가 바뀌어요', '한 달에 실제로 남는 돈 순서로 보여드려요', '+'],
    ];
    const [t, s, c] = slides[state.onboard];
    return `<section class="screen">${topBar('', null)}${cardArt(c)}
      ${head('', t, s)}<div class="dots">${slides.map((_, i) => `<i class="${i === state.onboard ? 'on' : ''}"></i>`).join('')}</div>
      <div class="grow"></div><div class="foot"><button class="btn" data-act="onboardNext">${state.onboard < 2 ? '다음' : '시작하기'}</button></div></section>`;
  },

  intro: () => `<section class="screen">${topBar('정보 입력', 'onboard')}${cardArt('3')}
    ${head('', '세 가지만 알려주세요', '어디에 얼마 쓰는지, 월급 통장, 모을 금액이면 돼요.<br>입력한 내용은 계산에만 쓰고 저장하지 않아요.')}
    <div class="grow"></div><div class="foot"><button class="btn" data-go="pick">시작하기</button></div></section>`,

  pick: () => {
    const cats = state.meta.categories;
    return `<section class="screen">${topBar('정보 입력', 'intro')}
      ${head(1, '한 달에 어디에 돈을 쓰나요?', '자주 쓰는 곳을 모두 골라 주세요')}
      <div class="chips">${cats.map(c => `<button class="chip" data-pick="${c.id}" aria-pressed="${state.picked.includes(c.id)}"><span class="ico">${ICON[c.name] || ''}</span>${esc(c.name)}</button>`).join('')}</div>
      <div class="grow"></div><div class="foot"><button class="btn" data-go="amount" ${state.picked.length ? '' : 'disabled'}>${state.picked.length ? `${state.picked.length}곳 고름 · 다음` : '다음'}</button></div></section>`;
  },

  amount: () => {
    const cats = state.meta.categories.filter(c => state.picked.includes(c.id));
    const total = totalSpend();
    return `<section class="screen">${topBar('정보 입력', 'pick')}
      ${head(1, '한 달에 얼마 쓰나요?', '대략적인 금액이면 충분해요')}
      <div class="fields">${cats.map(c => `<div class="field"><label for="amt-${c.id}"><span class="ico">${ICON[c.name] || ''}</span>${esc(c.name)}</label>
        <input id="amt-${c.id}" data-amt="${c.id}" inputmode="numeric" placeholder="0" value="${state.spending[c.id] ? won(state.spending[c.id]) : ''}"><span class="unit">원</span></div>`).join('')}
        <div class="total"><span>월 합계</span><b id="sum">${won(total)}원</b></div>
        ${state.amountError ? `<span class="err" role="alert">${state.amountError}</span>` : ''}</div>
      <div class="grow"></div><div class="foot"><button class="btn" data-act="amountNext">다음</button></div></section>`;
  },

  bank: () => `<section class="screen">${topBar('정보 입력', 'amount')}
    ${head(2, '월급은 어느 은행으로 받나요?', '급여이체 우대금리를 계산할 때 써요')}
    <div class="list">${state.meta.banks.map(b => `<button class="row" data-bank="${b.id}" aria-pressed="${state.bank === b.id}">${esc(b.name)}</button>`).join('')}
      <button class="row" data-bank="0" aria-pressed="${state.bank === 0}">없어요 · 아직 정하지 않았어요</button></div>
    <div class="grow"></div><div class="foot"><button class="btn" data-go="cond" ${state.bank === undefined ? 'disabled' : ''}>다음</button></div></section>`,

  cond: () => `<section class="screen">${topBar('정보 입력', 'bank')}
    ${head(2, '할 수 있는 것을 골라 주세요', '고른 조건만 우대금리에 넣어요. 카드 실적은 고른 카드로 자동 계산해요.')}
    <div class="list">${state.meta.conditions.map(c => `<button class="row" role="checkbox" data-cond="${c.id}" aria-checked="${state.conditions.includes(c.id)}">
      <span>${esc(c.name)}<small>${COND_HELP[c.name] || ''}</small></span><span class="box" aria-hidden="true">${state.conditions.includes(c.id) ? '✓' : ''}</span></button>`).join('')}</div>
    <div class="grow"></div><div class="foot"><button class="btn" data-go="saving">${state.conditions.length ? `${state.conditions.length}개 고름 · 다음` : '해당 없음 · 다음'}</button></div></section>`,

  saving: () => `<section class="screen">${topBar('정보 입력', 'cond')}
    ${head(3, '매달 얼마씩 모을까요?', '')}
    <div class="big ${state.savingError ? 'invalid' : ''}"><label for="save" class="sr" style="position:absolute;width:1px;height:1px;overflow:hidden">매달 넣을 금액</label>
      <div class="wrap"><input id="save" inputmode="numeric" placeholder="0" value="${state.saving ? won(state.saving) : ''}" aria-invalid="${!!state.savingError}" ${state.savingError ? 'aria-describedby="save-err"' : ''}><span class="won">원</span></div>
      ${state.savingError ? `<span class="err" id="save-err" role="alert">${state.savingError}</span>` : ''}
      <div class="quick">${[100000, 300000, 500000, 1000000].map(v => `<button data-quick="${v}">${man(v)}</button>`).join('')}</div></div>
    <div class="grow"></div><div class="foot"><button class="btn" data-act="savingNext">다음</button></div></section>`,

  term: () => `<section class="screen">${topBar('정보 입력', 'saving')}
    ${head(3, '얼마 동안 모을까요?', '같은 기간 적금끼리만 비교해요')}
    <div class="list">${state.meta.terms.map(t => `<button class="row" data-term="${t.term}" aria-pressed="${state.term === t.term}">
      <span>${t.term}개월<small>적금 ${t.products}개</small></span><span style="font-size:13px">총 ${man(state.saving * t.term)}</span></button>`).join('')}</div>
    <div class="grow"></div><div class="foot"><span class="hint">월 ${man(state.saving)} · 세후 이자로 계산해요</span>
      <button class="btn" data-act="calc" ${state.term ? '' : 'disabled'}>결과 보기</button></div></section>`,

  loading: () => `<section class="screen" style="justify-content:center;gap:20px;text-align:center">
    <div class="spinner" role="progressbar" aria-label="계산 중"></div>
    <h1>카드와 적금을<br>하나씩 맞춰보고 있어요</h1><p class="lead">실적, 월 한도, 우대조건까지 계산 중이에요</p></section>`,

  results: () => {
    const r = state.result, [best, ...rest] = r.combos;
    const cardNet = best.card_benefit - best.fee_month, sum = Math.max(1, Math.max(0, cardNet) + best.interest_month);
    return `<section class="screen">${topBar('결과', 'term').replace('</div>', `<button class="icon-btn right" data-go="home" aria-label="홈으로">${SVG(I.home)}</button></div>`)}
      <p class="hint" style="padding:12px 24px 0">월 지출 ${man(r.total_spending)} · 매달 ${man(r.input.monthly_saving)} · ${r.input.term}개월 <button class="link" data-go="amount">수정</button></p>
      <button class="best-card" data-detail="0">${cardPic(cardImg(best.card_name) || best.image_url, 112, 70, best.card_name + ' 카드')}
        <span class="tx"><span class="rk">1위</span><span class="nm">${esc(best.card_name)}<small>+ ${esc(best.bank)} ${esc(best.product_name)} ${best.my_rate}%</small></span>
        <span class="amt">월 ${signed(best.monthly_gain)}원</span></span></button>
      <div class="bar" aria-hidden="true"><i style="width:${Math.max(0, cardNet) / sum * 100}%;background:var(--accent)"></i><i style="width:${best.interest_month / sum * 100}%;background:var(--save)"></i></div>
      <div class="legend"><span><b style="background:var(--accent)"></b>카드 ${won(cardNet)}원</span><span><b style="background:var(--save)"></b>적금 ${won(best.interest_month)}원</span></div>
      ${rest.length ? `<div class="box2"><h2>다른 조합 <small style="font-size:12px;font-weight:400;color:var(--mute)">한 달에 남는 돈</small></h2>
        ${rest.slice(0, state.showAll ? rest.length : 4).map((c, i) => `<button class="combo" data-detail="${i + 1}"><span class="rank">${i + 2}</span>${cardPic(cardImg(c.card_name) || c.image_url, 48, 30)}
          <span class="txt"><span class="t1">${esc(c.card_name)}</span><span class="t2">${esc(c.bank)} ${esc(c.product_name)} · ${c.my_rate}%</span></span>
          <span class="gain${c.monthly_gain < 0 ? ' loss' : ''}">${signed(c.monthly_gain)}원</span></button>`).join('')}
        ${!state.showAll && rest.length > 4 ? `<button class="link" data-act="showAll" style="padding-top:12px">${rest.length - 4}개 더 보기</button>` : ''}</div>` : ''}
      <p class="note">금융상품한눈에 공시 금리${state.meta.rates_as_of ? `(${esc(state.meta.rates_as_of)} 기준)` : ''}와 카드사 상품설명서 기준의 예상치예요. 실제 혜택은 세부 조건에 따라 달라질 수 있어요. 가입이나 신청은 각 금융사에서 직접 확인해 주세요.</p>
      <div class="grow"></div><div class="foot"><button class="btn" data-detail="0">1위 조합 자세히 보기</button><button class="btn ghost" data-go="home">홈으로 가기</button></div></section>`;
  },

  detail: () => {
    const c = state.selected, d = state.detail;
    const cardNet = c.card_benefit - c.fee_month, sum = Math.max(1, cardNet + c.interest_month);
    let body = `<div style="padding:40px"><div class="spinner"></div></div>`;
    if (d && d.error) body = `<p class="note">상세 내용을 불러오지 못했어요. ${esc(d.error)}</p>`;
    else if (d) {
      const cardBox = `<div class="box2"><h2>카드 혜택 <span>${won(cardNet)}원</span></h2>
        <p class="sub">${esc(c.card_company)} · 전월실적 ${c.min_spending ? man(c.min_spending) : '없음'} · 연회비 월 ${won(c.fee_month)}원</p>
        ${d.met_min_spending ? '' : `<p class="warnline">월 지출이 전월실적보다 적어서 혜택이 0원이에요</p>`}
        ${d.benefits.map(b => `<div class="line ${b.amount ? '' : 'off'}"><span class="l">${esc(b.category === '국내전체' ? '어디서나' : b.category)} ${b.rate}%<small>${esc(b.description || '')}${b.limit ? ` · 월 한도 ${won(b.limit)}원` : ''}</small></span>
          <span class="r">${b.amount ? `+${won(b.amount)}원` : (b.spend ? '0원' : '지출 없음')}</span></div>`).join('')}
        ${d.base_rate ? `<p class="sub">업종 혜택률에는 어디서나 받는 ${d.base_rate}%가 포함돼 있어요. 겹치지 않게 나눠서 계산했어요.</p>` : ''}
        <div class="line"><span class="l">연회비 ÷ 12</span><span class="r">−${won(c.fee_month)}원</span></div></div>`;
      body = `<div class="box2"><h2>적금 이자 <span>월 ${won(c.interest_month)}원</span></h2>
        <p class="sub">${esc(c.bank)} · 기본 ${c.base_rate}% → 내 금리 ${c.my_rate}% (최고 ${c.max_rate}%) · 만기 세후 이자 ${won(c.interest)}원</p>
        ${c.max_limit && c.applied_saving < state.saving ? `<p class="warnline">이 적금은 한 달에 ${won(c.max_limit)}원까지만 넣을 수 있어서 ${won(c.applied_saving)}원으로 계산했어요</p>` : ''}
        ${c.join_member ? `<p class="sub">가입 대상: ${esc(c.join_member)}</p>` : ''}
        ${d.conditions.length ? d.conditions.map(p => `<div class="line ${p.met ? '' : 'off'}"><span class="l"><span><span class="tag ${p.met ? 'ok' : 'no'}">${p.met ? '충족' : '미충족'}</span>${esc(p.type)}</span>
          <small>${esc(p.description || '')}</small></span><span class="r">+${p.bonus_rate}%p</span></div>`).join('')
          : `<p class="sub">이 상품은 우대조건이 아직 정리되지 않아 기본금리로 계산했어요.</p>`}</div>` + cardBox;
    }
    return `<section class="screen">${topBar('조합 상세', 'results')}
      <div class="detail-hero">${cardImg(c.card_name) ? `<img class="detail-card" src="${cardImg(c.card_name)}" alt="${esc(c.card_name)} 카드 앞면" onerror="this.remove()">` : ''}<span class="lead" style="font-size:14px">${esc(c.card_name)} + ${esc(c.product_name)}</span><span class="amt">한 달 ${signed(c.monthly_gain)}원</span></div>
      <div class="bar" aria-hidden="true"><i style="width:${Math.max(0, cardNet) / sum * 100}%;background:var(--accent)"></i><i style="width:${c.interest_month / sum * 100}%;background:var(--save)"></i></div>
      <div class="legend"><span><b style="background:var(--accent)"></b>카드 ${won(cardNet)}원</span><span><b style="background:var(--save)"></b>적금 ${won(c.interest_month)}원</span></div>
      ${body}<div style="height:32px"></div></section>`;
  },

  lowSpend: () => {
    const r = state.result;
    return `<section class="screen">${topBar('결과', 'term')}${cardArt('30만')}
      ${head('', '지금 지출로는<br>카드 혜택이 크지 않아요', `월 <b style="color:var(--ink)">${man(r.needed_spending)}</b>을 더 쓰면<br>실적 조건이 있는 카드 혜택도 받기 시작해요`)}
      ${r.no_min_cards.length ? `<div class="box2"><h2>실적 조건 없는 카드</h2><p class="sub">혜택 − 연회비, 월</p>
        ${r.no_min_cards.map(c => `<div class="line ${c.net < 0 ? 'off' : ''}"><span class="l">${esc(c.card_name)}<small>혜택 ${won(c.card_benefit)} · 연회비 ${c.fee_month ? won(c.fee_month) : '없음'}</small></span>
          <span class="r" style="color:${c.net < 0 ? 'var(--warn)' : 'var(--accent)'}">${c.net >= 0 ? '+' : '−'}${won(Math.abs(c.net))}원</span></div>`).join('')}</div>` : ''}
      <div class="grow"></div><div class="foot"><span class="hint">지금은 적금 우대조건을 챙기는 쪽이 더 이득이에요</span>
        <button class="btn" data-go="results">그래도 전체 조합 보기</button></div></section>`;
  },

  noResult: () => {
    const r = state.result, alt = r.other_terms[0];
    return `<section class="screen">${topBar('결과', 'term').replace('</div>', `<button class="icon-btn right" data-go="home" aria-label="홈으로">${SVG(I.home)}</button></div>`)}${cardArt('?')}
      ${head('', `${r.input.term}개월 적금 중에는<br>맞는 조합이 없어요`, '기간을 바꾸거나 고른 조건을 바꾸면 다시 찾아볼게요')}
      <div class="grow"></div><div class="foot">${alt ? `<button class="btn" data-retry-term="${alt}">${alt}개월로 다시 보기</button>` : ''}
        <button class="btn ghost" data-go="cond">조건 다시 고르기</button></div></section>`;
  },

  fail: () => `<section class="screen">${topBar('결과', 'term')}${cardArt('↻')}
    ${head('', '계산을 마치지 못했어요', '잠시 후 다시 시도해 주세요.<br>입력한 내용은 그대로 남아 있어요.')}
    <p class="hint" style="padding-top:8px">${esc(state.error || '')}</p>
    <div class="grow"></div><div class="foot"><button class="btn" data-act="calc">다시 시도</button><button class="btn ghost" data-go="amount">입력 내용 확인</button></div></section>`,

  metaFail: () => `<section class="screen" style="justify-content:center;text-align:center;gap:12px;padding:24px">
    <h1>서버에 연결하지 못했어요</h1><p class="lead">python app/server.py 가 켜져 있는지, .env의 MySQL 정보가 맞는지 확인해 주세요.</p>
    <p class="hint">${esc(state.error || '')}</p></section>`,
};

function render() { $app.innerHTML = screens[state.screen](); }

// ---------------------------------------------------------------- 이벤트
const digits = s => parseInt(String(s).replace(/[^0-9]/g, '') || '0', 10);

$app.addEventListener('click', e => {
  const t = e.target.closest('button'); if (!t) return;
  const d = t.dataset;
  if (d.go) return go(d.go);
  if (d.pick) { const id = +d.pick; state.picked = state.picked.includes(id) ? state.picked.filter(x => x !== id) : [...state.picked, id]; return render(); }
  if (d.bank !== undefined) { state.bank = +d.bank; return render(); }
  if (d.cond) { const id = +d.cond; state.conditions = state.conditions.includes(id) ? state.conditions.filter(x => x !== id) : [...state.conditions, id]; return render(); }
  if (d.quick) { state.saving = +d.quick; state.savingError = ''; return render(); }
  if (d.term) { state.term = +d.term; return render(); }
  if (d.detail) return openDetail(+d.detail);
  if (d.retryTerm) { state.term = +d.retryTerm; return runCalc(); }
  switch (d.act) {
    case 'onboardNext': if (state.onboard < 2) { state.onboard++; render(); } else { store.set('onboarded', true); go('intro'); } break;
    case 'amountNext':
      state.amountError = totalSpend() > 0 ? '' : '금액을 한 곳 이상 입력해 주세요';
      state.amountError ? render() : go('bank'); break;
    case 'savingNext':
      state.savingError = state.saving >= 10000 ? '' : '1만 원 이상 입력해 주세요';
      state.savingError ? render() : go('term'); break;
    case 'calc': state.showAll = false; runCalc(); break;
    case 'showAll': state.showAll = true; render(); break;
    case 'startCalc': go(state.meta ? 'intro' : 'metaFail'); break;
    case 'openLast': {
      const last = store.get('last'); if (!last) break;
      Object.assign(state, {result: last.result, picked: last.picked, spending: last.spending, bank: last.bank,
        conditions: last.conditions, saving: last.input.monthly_saving, term: last.input.term});
      if (d.idx !== undefined) openDetail(+d.idx); else go('results');
      break;
    }
  }
});

$app.addEventListener('input', e => {
  const el = e.target;
  if (el.dataset.amt) {
    state.spending[+el.dataset.amt] = digits(el.value);
    el.value = state.spending[+el.dataset.amt] ? won(state.spending[+el.dataset.amt]) : '';
    document.getElementById('sum').textContent = won(totalSpend()) + '원';
  }
  if (el.id === 'save') { state.saving = digits(el.value); el.value = state.saving ? won(state.saving) : ''; }
});

// ---------------------------------------------------------------- 시작
const SPLASH_MIN = 2500, SPLASH_FADE = 400;
const wait = ms => new Promise(ok => setTimeout(ok, ms));
const fadeSplash = async () => {
  const el = document.getElementById('splash');
  if (el && !matchMedia('(prefers-reduced-motion: reduce)').matches) { el.classList.add('out'); await wait(SPLASH_FADE); }
};
render();
Promise.all([api('/api/meta'), wait(SPLASH_MIN - SPLASH_FADE)])
  .then(async ([m]) => { state.meta = m; await fadeSplash(); go(store.get('onboarded') ? 'home' : 'onboard'); })
  .catch(async err => { state.error = err.message; await fadeSplash(); go('metaFail'); });
