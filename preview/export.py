import json, subprocess
def q(sql):
    out = subprocess.run(['sudo','mysql','finance_db','-B','-e',sql],capture_output=True,text=True,check=True).stdout.strip().split('\n')
    h = out[0].split('\t'); rows=[]
    for line in out[1:]:
        r = {}
        for k,v in zip(h,line.split('\t')):
            if v=='NULL': v=None
            else:
                try: v = int(v)
                except ValueError:
                    try: v = float(v)
                    except ValueError: pass
            r[k]=v
        rows.append(r)
    return rows
D = {
 'categories': q("SELECT category_id id, name, base_excluded FROM benefit_categories ORDER BY category_id"),
 'banks': q("SELECT company_id id, name FROM fin_companies"),
 'types': q("SELECT type_id id, name FROM pref_condition_types ORDER BY type_id"),
 'cards': q("SELECT card_id, company_id, card_name, card_type, min_spending, annual_fee FROM cards WHERE is_active"),
 'benefits': q("SELECT benefit_id, card_id, category_id, rate, monthly_limit, description FROM card_benefits ORDER BY benefit_id"),
 'products': q("SELECT product_id, company_id, product_name, max_limit, join_member, pref_review_needed FROM deposit_products WHERE is_active"),
 'options': q("SELECT option_id, product_id, save_term, rsrv_type, intr_rate_type, base_rate, max_rate FROM rate_options"),
 'prefs': q("SELECT pc_id, product_id, type_id, bonus_rate, description, required_amount, card_company_id FROM product_pref_conditions ORDER BY pc_id"),
 'rates_as_of': q("SELECT DATE_FORMAT(MAX(collected_on),'%Y-%m-%d') d FROM rate_history")[0]['d'],
}
open('data.json','w').write(json.dumps(D,ensure_ascii=False,separators=(',',':')))
print({k:len(v) if isinstance(v,list) else v for k,v in D.items()})
