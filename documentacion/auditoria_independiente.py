"""Recalculo independiente desde los CSV originales; no usa funciones R."""
from pathlib import Path
from itertools import combinations
import csv, io, json, sys, hashlib
import numpy as np
import pandas as pd

sys.stdout.reconfigure(encoding='utf-8')
root=Path(__file__).resolve().parent.parent
p=root if (root/'codigo/config.R').exists() else root/'EcoLab'
verification=p/'documentacion' if p==root else root/'verificacion'

def french(path, marker=None):
    lines=path.read_text(encoding='utf-8-sig').splitlines()
    start=next(i for i,l in enumerate(lines) if marker and marker in l)+1 if marker else 0
    header=next(i for i in range(start,len(lines)) if lines[i].startswith(','))
    records=[]
    for row in csv.reader(lines[header+1:]):
        if not records and (not row or not row[0].isdigit()):continue
        if not row or not row[0].isdigit():break
        records.append(row)
    names=next(csv.reader([lines[header]]));names[0]='fecha'
    d=pd.DataFrame(records,columns=names)
    d['fecha']=pd.to_datetime(d['fecha'],format='%Y%m%d')
    for c in names[1:]:d[c]=pd.to_numeric(d[c])
    assert not d.isna().any().any() and not d.fecha.duplicated().any()
    return d

ind=french(p/'datos/originales/10_Industry_Portfolios_Daily.csv','Average Value Weighted Returns -- Daily')
ind=ind[(ind.fecha>='2006-01-01')&(ind.fecha<='2025-12-31')].reset_index(drop=True)
fac=french(p/'datos/originales/F-F_Research_Data_Factors_daily.csv').set_index('fecha')
dates=ind.fecha.to_numpy();names=ind.columns[1:];R=ind[names].to_numpy()/100
rf=fac.loc[ind.fecha,'RF'].to_numpy()/100
panel=pd.read_csv(p/'datos/panel_2006_2025.csv')
assert np.array_equal(pd.to_datetime(panel.fecha).to_numpy(),dates)
assert np.max(np.abs(panel[names].to_numpy()-R))<1e-14
assert np.max(np.abs(panel.RF.to_numpy()-rf))<1e-14
weights=pd.read_csv(p/'resultados/pesos.csv',parse_dates=['fecha_decision','fecha_aplicacion'])
daily=pd.read_csv(p/'resultados/retornos_diarios.csv',parse_dates=['fecha'])
metrics=pd.read_csv(p/'resultados/metricas.csv')
results=[];max_kkt=max_erc=max_enumeracion=max_erc_coordenadas=0.
max_returns=max_metrics=max_costs=max_volume=0.
all_periods=ind.fecha.dt.to_period('M').to_numpy()
ends=np.flatnonzero(all_periods[:-1]!=all_periods[1:])
period_start=np.datetime64('2016-01-01')

def exhaustive(S):
    best=None;value=np.inf;n=len(S)
    for size in range(1,n+1):
        for subset in combinations(range(n),size):
            subset=np.array(subset)
            x=np.linalg.solve(S[np.ix_(subset,subset)],np.ones(size));x=x/x.sum()
            if x.min() < -1e-10:continue
            w=np.zeros(n);w[subset]=x;v=w@S@w
            if v<value:value=v;best=w
    return best,value

def erc_coordinate(S):
    n=len(S);b=np.full(n,1/n);x=1/np.sqrt(np.diag(S));S=S/np.diag(S).mean()
    for _ in range(20000):
        for i in range(n):
            a=S[i]@x-S[i,i]*x[i]
            x[i]=(-a+np.sqrt(a*a+4*S[i,i]*b[i]))/(2*S[i,i])
        rc=x*(S@x)
        if np.max(np.abs(rc/rc.sum()-b))<1e-12:return x/x.sum()
    raise AssertionError('ERC independiente no converge')

def performance(ret,vols,idx):
    years=(dates[idx[-1]]-dates[idx[0]-1])/np.timedelta64(1,'D')/365.25
    wealth=np.r_[1.,np.cumprod(1+ret)];excess=ret-rf[idx]
    return dict(CAGR=wealth[-1]**(1/years)-1,VOL=np.std(ret,ddof=1)*np.sqrt(252),
                SHARPE=np.mean(excess)/np.std(excess,ddof=1)*np.sqrt(252),
                MAX_DD=np.min(wealth/np.maximum.accumulate(wealth)-1),
                ROTACION_ANUAL=vols.sum()/years,N=len(idx))

for window in [126,252,504]:
    ends_w=ends[(ends>=window-1)&(dates[ends]>=np.datetime64('2007-01-01'))]
    samples={0,len(ends_w)//2,len(ends_w)-1}
    W={s:{} for s in ['EW','GMV','ERC']}
    for j,i in enumerate(ends_w):
        S=np.cov(R[i-window+1:i+1],rowvar=False,ddof=1)
        assert np.linalg.eigvalsh(S).min()>0
        for s in W:
            df=weights[(weights.ventana==window)&(weights.estrategia==s)&(weights.fecha_decision==pd.Timestamp(dates[i]))].set_index('sector')
            w=df.loc[names,'peso'].to_numpy()
            assert len(df)==len(names) and abs(w.sum()-1)<1e-10 and w.min()>-1e-10
            assert (df.fecha_aplicacion==pd.Timestamp(dates[i+1])).all()
            W[s][i+1]=w
        w=W['GMV'][i+1];g=S@w;lam=w@g
        max_kkt=max(max_kkt,float(np.max(np.maximum(lam-g,0))),float(np.max(np.abs(g[w>1e-8]-lam))))
        w=W['ERC'][i+1];rc=w*(S@w)
        max_erc=max(max_erc,float(np.max(np.abs(rc/rc.sum()-1/len(w)))))
        assert np.max(np.abs(W['EW'][i+1]-1/len(names)))<1e-12
        if j in samples:
            x,value=exhaustive(S)
            max_enumeracion=max(max_enumeracion,abs(value-W['GMV'][i+1]@S@W['GMV'][i+1]))
            x=erc_coordinate(S)
            max_erc_coordenadas=max(max_erc_coordenadas,float(np.max(np.abs(x-W['ERC'][i+1]))))
    idx=np.arange(ends_w[0]+1,len(dates))
    for strategy in W:
        for pb in [0,10,25,50]:
            holdings=np.zeros(len(names));cash=1.;rets=[];costs=[];volume=[]
            for i in idx:
                before=holdings.sum()+cash
                cost=trade=0.
                if i in W[strategy]:
                    goal=W[strategy][i];c=pb/10000
                    if c==0:invest=before
                    else:
                        lo=0.;hi=before
                        for _ in range(50):
                            mid=(lo+hi)/2
                            if mid+c*np.abs(mid*goal-holdings).sum()>before:hi=mid
                            else:lo=mid
                        invest=(lo+hi)/2
                    trade=np.abs(invest*goal-holdings).sum()/before
                    cost=1-invest/before
                    holdings=invest*goal;cash=0.
                holdings=holdings*(1+R[i])
                rets.append((holdings.sum()+cash)/before-1);costs.append(cost);volume.append(trade)
            rets=np.array(rets);costs=np.array(costs);volume=np.array(volume)
            existing=daily[(daily.ventana==window)&(daily.estrategia==strategy)&(daily.costo_pb==pb)]
            assert np.array_equal(existing.fecha.to_numpy(),dates[idx])
            max_returns=max(max_returns,float(np.max(np.abs(existing.retorno.to_numpy()-rets))))
            max_costs=max(max_costs,float(np.max(np.abs(existing.costo.to_numpy()-costs))))
            max_volume=max(max_volume,float(np.max(np.abs(existing.volumen.to_numpy()-volume))))
            for period in ['Completo','Desarrollo','Final']:
                mask=np.ones(len(idx),dtype=bool) if period=='Completo' else (dates[idx]<period_start if period=='Desarrollo' else dates[idx]>=period_start)
                oracle=performance(rets[mask],volume[mask],idx[mask])
                stored=metrics[(metrics.ventana==window)&(metrics.estrategia==strategy)&(metrics.costo_pb==pb)&(metrics.periodo==period)].iloc[0]
                for k,v in oracle.items():max_metrics=max(max_metrics,float(abs(stored[k]-v)))
            results.append(dict(ventana=window,estrategia=strategy,costo_pb=pb,dias=len(idx)))
assert max_returns<1e-12 and max_metrics<1e-10 and max_costs<1e-12 and max_volume<1e-10
assert max_kkt<1e-8 and max_erc<1e-7 and max_enumeracion<1e-15 and max_erc_coordenadas<1e-8
ans=dict(estado='APROBADO',series=len(results),retornos_comparados=sum(x['dias'] for x in results),metricas_comparadas=len(metrics)*6,
         retornos_error_max=max_returns,metricas_error_max=max_metrics,costos_error_max=max_costs,volumen_error_max=max_volume,
         kkt_error_max=max_kkt,erc_error_max=max_erc,gmv_varianza_error_max=max_enumeracion,erc_pesos_error_max=max_erc_coordenadas,
         metodo='Python numpy desde los CSV originales; tenencias monetarias y costos por biseccion; KKT y ERC en 669 cierres; GMV por enumeracion exhaustiva y ERC por coordenadas en nueve cierres.')
(verification/'auditoria_nueva.json').write_text(json.dumps(ans,ensure_ascii=False,indent=2),encoding='utf-8')
(p/'resultados/auditoria_independiente.json').write_text(json.dumps(ans,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(ans,ensure_ascii=False,indent=2))
