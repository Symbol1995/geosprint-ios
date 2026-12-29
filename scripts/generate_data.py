#!/usr/bin/env python3
"""Transform GeoNames countryInfo.txt (CC BY 4.0) into the app's offline quiz pack.
Selected countries with stable, unambiguous listed facts; no territories or contested capitals.
https://www.geonames.org/export/; https://creativecommons.org/licenses/by/4.0/
"""
import json,csv,pathlib
root=pathlib.Path(__file__).resolve().parents[1]
# Intentionally conservative. Exclude countries with contested or changing capitals/currencies,
# and exclude entities with no clear national flag or no comparable currency.
codes='AD AE AG AL AM AO AR AT AU AZ BA BB BD BE BF BH BI BN BR BS BT BW BY BZ CA CD CF CG CH CI CL CM CN CO CR CU CV CY CZ DE DJ DK DM DO DZ EC EE EG ER ES ET FI FJ FR GA GB GD GE GH GM GN GQ GR GT GW GY HN HR HT HU IE IS IT JM JO JP KE KG KH KI KM KN KR KW LA LB LC LI LR LS LT LU LV MA MC MD ME MG MH MK ML MN MR MT MU MV MX MZ NA NE NG NI NL NO NP NR NZ OM PA PE PG PH PK PL PT PW PY QA RO RS RW SA SB SC SE SG SI SK SL SM SN SR SV TD TG TH TJ TL TN TO TT TV TZ UA UG US UY UZ VA VC VE VN VU WS ZM'.split()
# Remove countries with ambiguous seats or stale countryInfo values; adjust only verified stable facts.
exclude=set('BO ZA LK MY SZ KZ ID BG IL PS TW XK SD YE SO SS GQ ZW AF RU TR MM LR PA EC SV CU NR'.split())
rows=[]
for row in csv.reader((root/'scripts/countryInfo.txt').open(encoding='utf-8'),delimiter='\t'):
 if not row or row[0].startswith('#') or row[0] not in codes or row[0] in exclude: continue
 iso,_,_,_,name,capital,_,_,continent,domain,currency,currencyName,*rest=row
 languages=row[15].split(','); language=languages[0].split('-')[0]
 if not (capital and currency and language and continent in {'AF','AS','EU','NA','SA','OC'}):continue
 rows.append(dict(code=iso,name=name,capital=capital,continent=continent,currency=currency,currencyName=currencyName,language=language))
rows.sort(key=lambda r:r['code'])
assert len(rows)>=130 and len({r['code'] for r in rows})==len(rows)
(root/'Resources/countries.json').write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n')
print('Validated',len(rows),'countries')
