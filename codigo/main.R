# EcoLab E2. Desde la raiz: Rscript codigo/main.R
# En RStudio: abrir este archivo y pulsar Source. Solo requiere R base.
raiz <- if(file.exists('codigo/config.R')) '.' else {
  args <- commandArgs(FALSE); a <- grep('^--file=',args,value=TRUE)
  archivo <- if(length(a)) sub('^--file=','',a[1]) else {
    candidatos <- lapply(sys.frames(),function(x)x$ofile)
    candidatos <- Filter(Negate(is.null),candidatos)
    if(length(candidatos)) candidatos[[1]] else stop('Abrir codigo/main.R con Source')
  }
  dirname(dirname(normalizePath(archivo,mustWork=TRUE)))
}
setwd(raiz); options(digits=12); inicio_ejecucion <- proc.time()[3]
source('codigo/config.R'); source('codigo/funciones.R'); source('codigo/pruebas.R')
stopifnot(cfg$principal %in% cfg$ventanas,cfg$costo_inferencia %in% cfg$costos_pb,
          all(cfg$costos_pb>=0),all(cfg$costos_pb<10000),all(cfg$ventanas>=2),
          cfg$inicio<cfg$invertir,cfg$invertir<cfg$final,cfg$final<cfg$fin,
          cfg$bootstrap>=99,cfg$bloque>=1,cfg$anual>0)
dir.create('resultados',showWarnings=FALSE)
ind <- leer_diario('datos/originales/10_Industry_Portfolios_Daily.csv',
                   'Average Value Weighted Returns -- Daily')
fac <- leer_diario('datos/originales/F-F_Research_Data_Factors_daily.csv')
ind <- ind[ind$fecha>=cfg$inicio & ind$fecha<=cfg$fin,]
fac <- fac[match(ind$fecha,fac$fecha),]
stopifnot(!anyNA(fac),identical(ind$fecha,fac$fecha),ncol(ind)>=3)
R <- as.matrix(ind[,-1]); stopifnot(!anyNA(R),!any(R %in% c(-99.99,-999)),all(R> -100))
R <- R/100; rf <- fac$RF/100; fechas <- ind$fecha
write.csv(data.frame(fecha=fechas,R,RF=rf),'datos/panel_2006_2025.csv',row.names=FALSE)
write.csv(data.frame(indicador=c('filas','sectores','faltantes','duplicados'),
                    valor=c(nrow(R),ncol(R),sum(is.na(R)),sum(duplicated(fechas)))),
          'resultados/calidad.csv',row.names=FALSE)
cat('Datos:',nrow(R),'dias;',ncol(R),'sectores;',as.character(min(fechas)),
    'a',as.character(max(fechas)),'\n')
dec <- tray <- series <- list(); diagnosticos <- data.frame(); pesos <- data.frame()
for(v in cfg$ventanas) {
  cat('Calculando ventana',v,'\n'); key <- as.character(v)
  dec[[key]] <- decisiones(R,fechas,v,cfg$invertir)
  diagnosticos <- rbind(diagnosticos,dec[[key]]$diagnostico)
  for(s in 1:3) {
    nombre <- c('EW','GMV','ERC')[s]; id <- paste(v,nombre,sep='_')
    tray[[id]] <- trayectoria(R,fechas,dec[[key]],s)
    for(c in cfg$costos_pb) series[[paste(id,c,sep='_')]] <- netear(tray[[id]],c)
    for(j in seq_along(dec[[key]]$ix)) {
      ix <- dec[[key]]$ix[j]
      pesos <- rbind(pesos,data.frame(ventana=v,estrategia=nombre,
        fecha_decision=fechas[ix],fecha_aplicacion=fechas[ix+1],
        sector=colnames(R),peso=dec[[key]]$W[j,,s]))
    }
  }
}
write.csv(pesos,'resultados/pesos.csv',row.names=FALSE)
write.csv(diagnosticos,'resultados/diagnostico_optimizacion.csv',row.names=FALSE)
pruebas <- validar(R,fechas,dec[[as.character(cfg$principal)]],cfg)
stopifnot(max(diagnosticos$error_suma)<1e-8,min(diagnosticos$minimo)>-1e-10,
          max(diagnosticos$error_erc)<1e-7,max(diagnosticos$kkt)<1e-8)
write.csv(pruebas,'resultados/pruebas.csv',row.names=FALSE); print(pruebas,row.names=FALSE)
res <- data.frame(); diarios <- data.frame()
for(id in names(series)) {
  partes <- strsplit(id,'_',fixed=TRUE)[[1]]; v<-as.integer(partes[1]);s<-partes[2];c<-as.numeric(partes[3])
  d <- series[[id]]
  diarios <- rbind(diarios,data.frame(ventana=v,estrategia=s,costo_pb=c,d))
  for(periodo in c('Completo','Desarrollo','Final')) {
    usar <- if(periodo=='Completo') rep(TRUE,nrow(d)) else
      if(periodo=='Desarrollo') d$fecha<cfg$final else d$fecha>=cfg$final
    x <- d[usar,]; i <- match(x$fecha,fechas)
    m <- metricas(x,rf[i],fechas[min(i)-1],cfg$anual)
    res <- rbind(res,data.frame(ventana=v,estrategia=s,costo_pb=c,periodo=periodo,
       inicio=min(x$fecha),fin=max(x$fecha),as.list(m)))
  }
}
write.csv(diarios,'resultados/retornos_diarios.csv',row.names=FALSE)
write.csv(res,'resultados/metricas.csv',row.names=FALSE)
principal <- res[res$ventana==cfg$principal,]
cat('\nMETRICAS PRINCIPALES (fracciones; Sharpe sin unidad)\n');print(principal,row.names=FALSE)
# Sensibilidad sobre las MISMAS fechas, conservando trayectoria y costos reales.
comun <- max(vapply(tray,function(t)as.numeric(min(t$fecha)),numeric(1)))
sens <- data.frame()
for(id in names(series)) {
  a<-strsplit(id,'_',fixed=TRUE)[[1]]; d<-series[[id]];d<-d[as.numeric(d$fecha)>=comun,]
  i<-match(d$fecha,fechas);m<-metricas(d,rf[i],fechas[min(i)-1],cfg$anual)
  sens<-rbind(sens,data.frame(ventana=as.integer(a[1]),estrategia=a[2],costo_pb=as.numeric(a[3]),
    inicio=min(d$fecha),fin=max(d$fecha),as.list(m)))
}
write.csv(sens,'resultados/sensibilidad_comun.csv',row.names=FALSE)
cat('\nSENSIBILIDAD CON FECHAS COMUNES\n');print(sens[sens$costo_pb==cfg$costo_inferencia,],row.names=FALSE)
# Cruce de Sharpe final: ambas estrategias pagan el mismo costo por unidad.
curva <- data.frame(); umbral <- data.frame()
sh <- function(s,c) {
  d<-netear(tray[[paste(cfg$principal,s,sep='_')]],c);d<-d[d$fecha>=cfg$final,]
  x<-d$retorno-rf[match(d$fecha,fechas)];mean(x)/sd(x)*sqrt(cfg$anual)
}
for(c in cfg$grilla_pb) curva<-rbind(curva,data.frame(costo_pb=c,EW=sh('EW',c),GMV=sh('GMV',c),ERC=sh('ERC',c)))
for(s in c('GMV','ERC')) {
  delta <- curva[[s]]-curva$EW; cruces<-which(head(delta,-1)>0 & tail(delta,-1)<=0)
  estado <- if(delta[1]<=0) 'Sin ventaja inicial' else if(!length(cruces)) 'Sin cruce en 0-50 pb' else 'Cruce encontrado'
  raiz <- if(estado=='Cruce encontrado') uniroot(function(c)sh(s,c)-sh('EW',c),
    c(curva$costo_pb[cruces[1]],curva$costo_pb[cruces[1]+1]),tol=1e-9)$root else NA_real_
  umbral<-rbind(umbral,data.frame(estrategia=s,diferencia_costo0=delta[1],
    diferencia_costo50=tail(delta,1),umbral_pb=raiz,estado=estado))
}
write.csv(curva,'resultados/curva_costos.csv',row.names=FALSE)
write.csv(umbral,'resultados/umbrales.csv',row.names=FALSE)
cat('\nUMBRAL COSTOS, PERIODO FINAL\n');print(umbral,row.names=FALSE)
# Comparaciones predefinidas: GMV-EW y ERC-EW, 252 dias, costo 25 pb, final.
X <- sapply(c('EW','GMV','ERC'),function(s) {
  d<-series[[paste(cfg$principal,s,cfg$costo_inferencia,sep='_')]]
  d<-d[d$fecha>=cfg$final,];d$retorno-rf[match(d$fecha,fechas)]
})
inf <- inferencia(X,cfg$bootstrap,cfg$bloque,cfg$semilla,cfg$anual)
write.csv(inf,'resultados/inferencia.csv',row.names=FALSE)
cat('\nINFERENCIA: intervalos 95% puntuales; p unilateral ajustado por dos comparaciones\n');print(inf,row.names=FALSE)
# Graficos en archivos reproducibles; Source tambien puede abrirlos desde resultados/.
dibujar <- function() {
  colores<-c('#2563EB','#D97706','#059669')
  d<-series[[paste(cfg$principal,'EW',cfg$costo_inferencia,sep='_')]];f<-d$fecha>=cfg$final
  Y<-sapply(c('EW','GMV','ERC'),function(s)cumprod(1+series[[paste(cfg$principal,s,cfg$costo_inferencia,sep='_')]]$retorno[f]))
  matplot(d$fecha[f],Y,type='l',lty=1,col=colores,lwd=2,xlab='Fecha',ylab='Riqueza desde 1',main=paste('Evaluacion final: costo',cfg$costo_inferencia,'pb'))
  legend('topleft',c('EW','GMV','ERC'),col=colores,lty=1,bty='n')
}
pdf('resultados/riqueza.pdf',width=9,height=5);dibujar();dev.off()
png('resultados/riqueza.png',width=1600,height=900,res=160);dibujar();dev.off()
pdf('resultados/costos.pdf',width=9,height=5)
matplot(curva$costo_pb,curva[,c('EW','GMV','ERC')],type='l',lty=1,lwd=2,
 col=c('#2563EB','#D97706','#059669'),xlab='Costo por unidad transada (pb)',ylab='Sharpe neto',main=paste('Costo y Sharpe:',format(cfg$final,'%Y'),'-',format(max(fechas),'%Y')))
legend('topright',c('EW','GMV','ERC'),col=c('#2563EB','#D97706','#059669'),lty=1,bty='n');dev.off()
if(interactive()) dibujar()
source('codigo/resumen.R')
source('codigo/informe.R',encoding='UTF-8')
generar_documentos()
writeLines(capture.output(sessionInfo()),'resultados/sesion_R.txt')
write.csv(data.frame(archivo=names(tools::md5sum(c(list.files('codigo',full.names=TRUE,pattern='\\.R$'),
  list.files('datos/originales',full.names=TRUE,pattern='\\.csv$')))),
  md5=unname(tools::md5sum(c(list.files('codigo',full.names=TRUE,pattern='\\.R$'),
  list.files('datos/originales',full.names=TRUE,pattern='\\.csv$'))))),
  'resultados/huellas.csv',row.names=FALSE)
cat('\nEjecucion completa. Segundos:',proc.time()[3]-inicio_ejecucion,'\n')
