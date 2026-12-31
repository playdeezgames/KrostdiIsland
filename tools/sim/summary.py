"""Summarises the simulated lives in the files named on the command line."""
import sys
import json,statistics as st
rows={}
for f in sys.argv[1:]:
    for l in open(f):
        try:r=json.loads(l)
        except: continue
        rows.setdefault((r['pol'],r['start']),[]).append(r)
names={0:'forager',1:'shopper',2:'quester',3:'quester told tent',5:'casual',6:'casual, no quests (2014)'}
md=lambda x:round(st.median(x),1) if x else None
for p,R in sorted(rows.items()):
    print('\n##',names.get(p[0],p[0]),'start',p[1],'lives',len(R),'dead',sum(not r['alive'] for r in R),'stuck',sum(r['stuck'] for r in R))
    d=[r['game']/1440 for r in R if not r['alive']]
    print(' death days',sorted(round(x,1) for x in d))
    for k in ['first_berry','first_town','first_sale','tent']:
        v=[r[k] for r in R if r[k]>=0];q=sorted(v)
        print(' ',k,'median h',round(md(v)/60,1) if v else None,'p90',round(q[int(.9*(len(q)-1))]/60,1) if v else None,'never',len(R)-len(v))
    for k in ['meals','missed','berries','bought','sold','qb','qp','taken','beds','tents','nights','shops','towns','spent','earned','qmoney','money','presses','shop_presses','room_presses','screens','lost_starve','lost_sleep']:
        print('  ',k,md([r[k] for r in R]),end=';')
    print()
    print('  per day presses',md([r['presses']/(r['game']/1440) for r in R]),'tree share',md([100*r['tree']/r['game'] for r in R]))
    for k in ['hp','stock','cash']:
        print('  ',k,[ (md([r[k][d] for r in R if len(r[k])>d]),min([r[k][d] for r in R if len(r[k])>d],default=None)) for d in (0,1,2,3,4,6,9,14,19,24,29,39,49)])
