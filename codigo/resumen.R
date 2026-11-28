# Se ejecuta al final de main.R; tambien permite volver a mostrar las cifras.
M <- read.csv('resultados/metricas.csv'); I <- read.csv('resultados/inferencia.csv')
SEN <- read.csv('resultados/sensibilidad_comun.csv'); U <- read.csv('resultados/umbrales.csv')
Q <- read.csv('resultados/calidad.csv'); P <- read.csv('resultados/pesos.csv')
source('codigo/config.R')
fnum <- function(x,d) formatC(x,format='f',digits=d,decimal.mark=',')
valores <- data.frame()
agregar <- function(id,seccion,valor,unidad,decimales,origen,calculo) {
  presentado <- if(is.character(valor)) valor else fnum(valor,decimales)
  valores <<- rbind(valores,data.frame(id=id,seccion=seccion,valor_R=as.character(valor),
    unidad=unidad,presentado=presentado,precision=if(is.character(valor)||decimales==0) 'Exacto' else 'Redondeado',
    origen=origen,calculo=calculo))
}
for(i in seq_len(nrow(Q))) agregar(Q$indicador[i],'Datos',Q$valor[i],'conteo',0,'calidad.csv','lectura')
agregar('datos_inicio','Datos',as.character(cfg$inicio),'fecha',0,'config.R','configuracion')
agregar('datos_fin','Datos',as.character(cfg$fin),'fecha',0,'config.R','configuracion')
agregar('periodo_final','Datos',as.character(cfg$final),'fecha',0,'config.R','configuracion')
agregar('costos','Metodo',paste(cfg$costos_pb,collapse=', '),'pb',0,'config.R','configuracion')
agregar('ventanas','Sensibilidad',paste(cfg$ventanas,collapse=', '),'dias',0,'config.R','configuracion')
agregar('ventana','Metodo',cfg$principal,'dias',0,'config.R','configuracion')
agregar('peso_ew','Metodo',100/length(unique(P$sector)),'%',2,'funciones.R: decisiones','pesos')
agregar('replicas','Inferencia',cfg$bootstrap,'replicas',0,'config.R','configuracion')
agregar('bloque','Inferencia',cfg$bloque,'dias esperados',0,'config.R','configuracion')
agregar('semilla','Inferencia',cfg$semilla,'semilla',0,'config.R','configuracion')
for(v in cfg$ventanas) {
  pp<-P[P$ventana==v & P$estrategia=='EW',]
  agregar(paste0('inicio_',v),'Datos',min(pp$fecha_aplicacion),'fecha',0,'pesos.csv','pesos')
  agregar(paste0('rebalanceos_',v),'Datos',length(unique(pp$fecha_decision)),'conteo',0,'pesos.csv','pesos')
}
for(costo in cfg$costos_pb) for(s in c('EW','GMV','ERC')) {
  x<-M[M$ventana==cfg$principal & M$costo_pb==costo & M$estrategia==s & M$periodo=='Final',]
  for(k in c('CAGR','VOL','SHARPE','MAX_DD','ROTACION_ANUAL','N')) {
    porcentaje<-k %in% c('CAGR','VOL','MAX_DD','ROTACION_ANUAL')
    agregar(paste('final',s,costo,k,sep='_'),'Resultados finales',x[[k]]*if(porcentaje)100 else 1,
      if(porcentaje)'%' else if(k=='N')'dias' else 'sin unidad',if(k=='N')0 else if(k=='SHARPE')4 else 2,
      paste0('metricas.csv: ventana=',cfg$principal,'; periodo=Final; estrategia=',s,'; costo_pb=',costo,'; ',k),'metricas')
  }
}
for(periodo in c('Completo','Desarrollo')) for(s in c('EW','GMV','ERC')) {
  x<-M[M$ventana==cfg$principal & M$costo_pb==cfg$costo_inferencia & M$estrategia==s & M$periodo==periodo,]
  agregar(paste(periodo,s,sep='_'),'Comparacion temporal',x$SHARPE,'sin unidad',4,
    paste('metricas.csv',periodo,s,paste(cfg$costo_inferencia,'pb')),'metricas')
}
for(v in cfg$ventanas) for(s in c('EW','GMV','ERC')) {
  x<-SEN[SEN$ventana==v & SEN$costo_pb==cfg$costo_inferencia & SEN$estrategia==s,]
  agregar(paste('sens',v,s,sep='_'),'Sensibilidad',x$SHARPE,'sin unidad',4,
    paste('sensibilidad_comun.csv',v,s,paste(cfg$costo_inferencia,'pb')),'metricas')
}
agregar('inicio_comun','Sensibilidad',SEN$inicio[1],'fecha',0,'sensibilidad_comun.csv','sensibilidad')
for(i in 1:2) for(k in c('diferencia_sharpe','inferior','superior','p_stepdown'))
  agregar(paste('inf',I$estrategia[i],k,sep='_'),'Inferencia',I[[k]][i],'sin unidad',4,
    paste('inferencia.csv',I$estrategia[i],k),'inferencia')
for(i in 1:2) agregar(paste('umbral',U$estrategia[i],sep='_'),'Aporte propio',U$estado[i],
  'texto',0,paste('umbrales.csv',U$estrategia[i]),'umbrales')
# Localiza sobre los archivos finales los bloques COMPLETOS y sus llamadas.
rango <- function(file,desde,hasta=NULL,cierre=0L) {
  l<-readLines(file,warn=FALSE);l[grepl('rango(',l,fixed=TRUE)]<-''
  a<-grep(desde,l,fixed=TRUE)[1]
  b<-(if(is.null(hasta)) a else grep(hasta,l,fixed=TRUE)[1])+cierre
  stopifnot(!is.na(a),!is.na(b),b>=a)
  paste0(file,':',a,if(b!=a)paste0('-',b) else '')
}
localizar <- function(tipo) switch(tipo,
  lectura=rango('codigo/main.R','ind <- leer_diario','a\',as.character(max(fechas))'),
  configuracion=paste0('codigo/config.R:1-',length(readLines('codigo/config.R',warn=FALSE))),
  pesos=paste(rango('codigo/funciones.R','decisiones <- function','list(ix=ix,W=W',1),
     rango('codigo/main.R','for(v in cfg$ventanas)','write.csv(pesos'),sep='; llamada: '),
  metricas=paste(rango('codigo/funciones.R','metricas <- function','ROTACION_ANUAL=sum',1),
    rango('codigo/main.R','res <- data.frame()','print(principal'),sep='; llamada: '),
  sensibilidad=rango('codigo/main.R','comun <- max','print(sens['),
  inferencia=paste(rango('codigo/funciones.R','inferencia <- function','superior=2*obs',1),
     rango('codigo/main.R','X <- sapply','print(inf'),sep='; llamada: '),
  umbrales=rango('codigo/main.R','curva <- data.frame()','print(umbral'))
valores$lineas_calculo <- vapply(valores$calculo,localizar,character(1))
valores$lineas_salida <- rango('codigo/resumen.R','for(j in seq_len(nrow(valores)))','valores$presentado[j],valores$unidad[j],')
write.csv(valores,'resultados/trazabilidad.csv',row.names=FALSE,fileEncoding='UTF-8')
cat('\nCIFRAS DEL INFORME (identificadores para la defensa)\n')
for(j in seq_len(nrow(valores))) cat(valores$id[j],': ',
  valores$presentado[j],valores$unidad[j],'\n',sep=' ')
