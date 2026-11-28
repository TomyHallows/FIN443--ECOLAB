# Documentos derivados de los CSV y de referencias_E2.csv. Solo R base.
# El informe se regenera tambien al cambiar la configuracion para la defensa.
generar_documentos <- function() {
  m <- read.csv('resultados/metricas.csv'); inf <- read.csv('resultados/inferencia.csv')
  sens <- read.csv('resultados/sensibilidad_comun.csv'); u <- read.csv('resultados/umbrales.csv')
  pesos <- read.csv('resultados/pesos.csv'); diario <- read.csv('resultados/retornos_diarios.csv')
  cal <- read.csv('resultados/calidad.csv'); refs <- read.csv('referencias_E2.csv',check.names=FALSE,encoding='UTF-8')
  panel <- read.csv('datos/panel_2006_2025.csv'); fechas_panel <- as.Date(panel$fecha)
  traza <- read.csv('resultados/trazabilidad.csv',check.names=FALSE)
  stopifnot(nrow(refs)>=15,!anyDuplicated(tolower(refs$doi)))
  final <- m[m$ventana==cfg$principal & m$periodo=='Final',]
  base <- final[final$costo_pb==cfg$costo_inferencia,]
  estrategias <- c('EW','GMV','ERC'); base <- base[match(estrategias,base$estrategia),]
  ganan <- estrategias[-1][base$SHARPE[-1]>base$SHARPE[1]]
  conclusion <- if(!length(ganan)) 'GMV y ERC no superan a EW en Sharpe neto en este tramo.' else
    paste(paste(ganan,collapse=' y '),'obtiene(n) un Sharpe neto observado mayor que EW en este tramo; esto no establece significancia estadistica.')
  numero <- function(x,d=2) formatC(x,format='f',digits=d,decimal.mark=',',big.mark='.')
  pct <- function(x) paste0(numero(100*x),'%')
  limpio <- function(s) {
    s<-enc2utf8(s)
    desde<-c('asignacion','minima','optimizacion','capitalizacion','investigacion','comparacion',
      'version','composicion','separacion','cronologica','historicamente','historica','analisis',
      'Construccion','construccion','dias','dia','estimacion','condicion','logaritmica','busqueda',
      'definicion','incertidumbre','parametros','financiacion','inversion','despues','comision',
      'metricas','Evaluacion','evaluacion','rotacion','contribucion','configuracion','numero',
      'periodo','periodos','teorica','estadistica','estadistico','basicos','basico','correccion',
      'adaptacion','validacion','Validacion','replicas','maximo','maxima','raiz','graficos',
      'ultimo','ultima','ultimas','ultimos','anualizacion','conclusion','Conclusion','sensibilidad',
      'geometricos','geometrico','hipotesis','suposicion','implementacion','seleccion',
      'Joaquin','Gutierrez','Tomas','Cristobal','Jose','Moran','Guia','guia','codigo',
      'articulos','articulo','pagina','paginas','minimos','ambito','diseno','anos','Categorias',
      'identificacion','numeracion','seccion','secciones','especificacion')
    hasta<-c('asignaci\u00f3n','m\u00ednima','optimizaci\u00f3n','capitalizaci\u00f3n','investigaci\u00f3n','comparaci\u00f3n',
      'versi\u00f3n','composici\u00f3n','separaci\u00f3n','cronol\u00f3gica','hist\u00f3ricamente','hist\u00f3rica','an\u00e1lisis',
      'Construcci\u00f3n','construcci\u00f3n','d\u00edas','d\u00eda','estimaci\u00f3n','condici\u00f3n','logar\u00edtmica','b\u00fasqueda',
      'definici\u00f3n','incertidumbre','par\u00e1metros','financiaci\u00f3n','inversi\u00f3n','despu\u00e9s','comisi\u00f3n',
      'm\u00e9tricas','Evaluaci\u00f3n','evaluaci\u00f3n','rotaci\u00f3n','contribuci\u00f3n','configuraci\u00f3n','n\u00famero',
      'per\u00edodo','per\u00edodos','te\u00f3rica','estad\u00edstica','estad\u00edstico','b\u00e1sicos','b\u00e1sico','correcci\u00f3n',
      'adaptaci\u00f3n','validaci\u00f3n','Validaci\u00f3n','r\u00e9plicas','m\u00e1ximo','m\u00e1xima','ra\u00edz','gr\u00e1ficos',
      '\u00faltimo','\u00faltima','\u00faltimas','\u00faltimos','anualizaci\u00f3n','conclusi\u00f3n','Conclusi\u00f3n','sensibilidad',
      'geom\u00e9tricos','geom\u00e9trico','hip\u00f3tesis','suposici\u00f3n','implementaci\u00f3n','selecci\u00f3n',
      'Joaqu\u00edn','Guti\u00e9rrez','Tom\u00e1s','Crist\u00f3bal','Jos\u00e9','Mor\u00e1n','Gu\u00eda','gu\u00eda','c\u00f3digo',
      'art\u00edculos','art\u00edculo','p\u00e1gina','p\u00e1ginas','m\u00ednimos','\u00e1mbito','dise\u00f1o','a\u00f1os','Categor\u00edas',
      'identificaci\u00f3n','numeraci\u00f3n','secci\u00f3n','secciones','especificaci\u00f3n')
    stopifnot(length(desde)==length(hasta))
    for(i in seq_along(desde))
      s<-gsub(paste0('(?<![[:alpha:]/_])',desde[i],'(?![[:alpha:]./_])'),hasta[i],s,perl=TRUE)
    s<-gsub('[\u2013\u2014\u2212]','-',s)
    s<-gsub('[\u2018\u2019]',"'",s);gsub('[\u201c\u201d]','"',s)
  }
  azul <- '#183C50'; teal <- '#007F86'; gris <- '#EEF3F5'
  pagina <- 0; y <- .90
  nueva <- function(titulo,subtitulo=NULL) {
    par(mar=c(0,0,0,0),fig=c(0,1,0,1),new=FALSE,cex=1)
    plot.new();plot.window(xlim=c(0,1),ylim=c(0,1),xaxs='i',yaxs='i')
    pagina <<- pagina+1;y <<- .90
    text(.075,.955,limpio(titulo),adj=c(0,1),font=2,cex=1.32,col=azul)
    if(!is.null(subtitulo)) text(.075,.925,limpio(subtitulo),adj=c(0,1),cex=.71,col=azul)
    segments(.075,.052,.93,.052,col=teal)
    text(.075,.038,'EcoLab - FIN443 - E2',adj=c(0,0),cex=.65,col=azul)
    text(.93,.038,pagina,adj=c(1,0),cex=.65,col=azul)
  }
  # Se usa el ancho real del dispositivo, no un numero fijo de caracteres.
  lineas <- function(s,ancho=.85,cex=.83,font=1) {
    palabras <- strsplit(limpio(s),'[[:space:]]+')[[1]];salida<-character();actual<-''
    for(w in palabras) {
      candidato<-if(nzchar(actual))paste(actual,w) else w
      if(nzchar(actual) && strwidth(candidato,cex=cex,font=font)>ancho) {
        salida<-c(salida,actual);actual<-w
      } else actual<-candidato
    }
    c(salida,actual)
  }
  texto <- function(s,cex=.83,font=1,col=azul,espacio=.010) {
    l<-lineas(s,cex=cex,font=font);paso<-.018
    stopifnot(y-length(l)*paso>.065)
    for(a in l) {text(.075,y,a,adj=c(0,1),cex=cex,font=font,col=col);y<<-y-paso}
    y<<-y-espacio
  }
  seccion <- function(s) {y<<-y-.006;texto(s,cex=.96,font=2,col=teal,espacio=.006)}
  tabla <- function(encabezados,filas,anchos=NULL,cex=.76) {
    filas<-as.matrix(filas);if(is.null(anchos)) anchos<-rep(.85/ncol(filas),ncol(filas))
    stopifnot(abs(sum(anchos)-.85)<1e-7)
    xs<-c(.075,.075+cumsum(anchos));todos<-rbind(encabezados,filas)
    for(i in seq_len(nrow(todos))) {
      listas<-lapply(seq_len(ncol(todos)),function(j)lineas(todos[i,j],anchos[j]-.012,cex,if(i==1)2 else 1))
      h<-max(lengths(listas))*.016+.014;stopifnot(y-h>.065)
      rect(xs[1],y-h,tail(xs,1),y,col=if(i==1)azul else if(i%%2==0)gris else 'white',border=NA)
      for(j in seq_along(listas)) for(k in seq_along(listas[[j]]))
        text(xs[j]+.006,y-.007-(k-1)*.016,limpio(listas[[j]][k]),adj=c(0,1),cex=cex,
             font=if(i==1)2 else 1,col=if(i==1)'white' else azul)
      y<<-y-h
    }
    segments(xs[1],y,tail(xs,1),y,col=teal);y<<-y-.018
  }
  referencia <- function(i) {
    # Revista y volumen en cursiva; la numeracion conecta con el CSV.
    cita<-limpio(refs$cita_apa[i]);j<-regexpr(refs$revista[i],cita,fixed=TRUE)[1]
    fuente<-rep(1,nchar(cita))
    if(j>0) {
      resto<-substring(cita,j);p<-regexpr(', [0-9]+',resto)
      fin<-if(p[1]>0) j+p[1]+attr(p,'match.length')-2 else j+nchar(refs$revista[i])-1
      fuente[j:fin]<-3
    }
    pref<-paste0('[',refs$n[i],'] ');cita<-paste0(pref,cita);fuente<-c(rep(1,nchar(pref)),fuente)
    posiciones<-gregexpr('[^[:space:]]+',cita)[[1]];largo<-attr(posiciones,'match.length');x<-.075
    for(k in seq_along(posiciones)) {
      w<-substr(cita,posiciones[k],posiciones[k]+largo[k]-1);f<-fuente[posiciones[k]]
      a<-strwidth(paste0(w,' '),cex=.77,font=f)
      if(x+a>.93) {x<-.09;y<<-y-.016}
      stopifnot(y>.075);text(x,y,w,adj=c(0,1),cex=.77,font=f,col=azul);x<-x+a
    }
    y<<-y-.029
  }
  grafico <- function(x,Y,etiquetas) {
    x<-as.numeric(x);x0<-.13;x1<-.91;y0<-.16;y1<-.57
    xr<-range(x);yr<-range(c(1,Y));yy<-pretty(yr,5);yr<-range(c(yr,yy))
    xx<-function(v)x0+(v-xr[1])/diff(xr)*(x1-x0)
    zz<-function(v)y0+(v-yr[1])/diff(yr)*(y1-y0)
    for(a in yy) {segments(x0,zz(a),x1,zz(a),col='#DCE5E9');text(x0-.015,zz(a),numero(a,1),adj=1,cex=.68,col=azul)}
    ticks<-seq(xr[1],xr[2],length.out=5)
    text(xx(ticks),y0-.025,format(as.Date(ticks,origin='1970-01-01'),'%Y'),cex=.70,col=azul)
    colores<-c('#2563EB','#D97706','#059669')
    for(j in seq_len(ncol(Y))) lines(xx(x),zz(Y[,j]),col=colores[j],lwd=1.6)
    segments(x0,y0,x1,y0,col=azul);segments(x0,y0,x0,y1,col=azul)
    for(j in seq_along(etiquetas)) {
      a<-x0+(j-1)*.24;segments(a,y1+.04,a+.04,y1+.04,col=colores[j],lwd=2)
      text(a+.05,y1+.04,etiquetas[j],adj=0,cex=.75,col=azul)
    }
    text(.06,(y0+y1)/2,'Riqueza desde 1',srt=90,cex=.77,col=azul)
    text((x0+x1)/2,y0-.06,'Fecha',cex=.77,col=azul)
  }
  pdf('informe.pdf',width=8.27,height=11.69,family='Helvetica',encoding='ISOLatin1.enc',
      title='EcoLab - Asignacion de activos y costos',author='EcoLab')
  on.exit(dev.off(),add=TRUE)
  nueva('EcoLab: asignacion de activos y costos','Joaquin Gutierrez - Tomas Hallows - Cristobal Jara - Santiago Liu - Jose Tomas Moran')
  seccion('1. Pregunta y datos')
  texto('\u00bfLas carteras de minima varianza y paridad de riesgo superan a una cartera equiponderada en Sharpe neto de costos fuera de muestra sobre diez sectores estadounidenses entre 2007 y 2025?')
  texto(paste0('En el tramo final, a ',cfg$costo_inferencia,' pb, los Sharpe de EW, GMV y ERC son ',
      paste(numero(base$SHARPE,4),collapse=', '),', respectivamente. ',conclusion,' Una menor volatilidad no garantiza un mayor Sharpe; el resultado no demuestra dominancia universal de una estrategia.'))
  texto(paste0('Se utilizan ',nrow(panel),' observaciones diarias y ',ncol(panel)-2,' sectores de Kenneth French, desde ',min(fechas_panel),' hasta ',max(fechas_panel),'. Se conserva exclusivamente el bloque de retornos ponderados por capitalizacion y se alinea la tasa libre de riesgo diaria por fecha. Faltantes: ',cal$valor[cal$indicador=='faltantes'],'; fechas duplicadas: ',cal$valor[cal$indicador=='duplicados'],'.'))
  texto(paste0('Los sectores son ',paste(setdiff(names(panel),c('fecha','RF')),collapse=', '),'. Son portafolios de investigacion: EW equipondera sectores, no sus acciones subyacentes. Los datos originales expresan retornos y RF en porcentaje; el programa los divide por 100. RF procede de los factores diarios de Fama/French.'))
  pp<-pesos[pesos$ventana==cfg$principal & pesos$estrategia=='EW',]
  texto(paste0('La primera aplicacion de pesos de la ventana principal es ',min(pp$fecha_aplicacion),'; hay ',length(unique(pp$fecha_decision)),' decisiones mensuales. Desarrollo termina antes de ',cfg$final,' y el tramo final comienza desde esa fecha. Las posiciones se mantienen al pasar de un tramo al otro.'))
  texto('La comparacion entre optimizacion y reglas simples motiva usar EW como referencia. Kritzman et al. [9] cuestionan extrapolar resultados adversos a toda optimizacion; Tu y Zhou [10] estudian combinaciones con 1/N. No se implementan esas combinaciones.')
  seccion('Procedencia y alcance')
  texto('Fuente: Kenneth French Data Library, 10 Industry Portfolios (Daily) y Fama/French Research Data Factors (Daily). Los originales conservados se descargaron el 24-11-2026 y sus cabeceras identifican la version CRSP 202609. La composicion sectorial utiliza clasificaciones SIC. Fuente y SHA-256: datos/originales/procedencia.json.')
  texto('Las series pueden revisarse historicamente. El ejercicio usa una version actual conservada, no una base point-in-time. La separacion cronologica impide usar retornos posteriores al decidir los pesos, pero no elimina revisiones historicas del proveedor ni convierte el analisis en una prueba prospectiva.')

  nueva('Metodo y convenciones financieras')
  seccion('2. Construccion de las carteras')
  texto(paste0('En cada ultimo dia disponible del mes se estima la covarianza muestral con las ultimas ',cfg$principal,' observaciones, incluido ese cierre. Los pesos se aplican al dia siguiente y se dejan variar con los retornos entre rebalanceos. No se opera en el ultimo dia de la muestra.'))
  tabla(c('Cartera','Regla'),rbind(c('EW','Igual capital por sector al rebalancear.'),
       c('GMV','Minimizar la varianza con pesos no negativos y suma uno; conjunto activo y control KKT.'),
       c('ERC','Igualar las contribuciones relativas w_i(Sigma w)_i / (w\'Sigma w).')),c(.11,.74))
  texto('ERC minimiza x\'Sigma x/2 - suma(b_i log x_i), con x positivo y presupuestos iguales. La condicion de primer orden implica x_i(Sigma x)_i = b_i; al normalizar x se obtienen contribuciones relativas iguales. Se usa Newton con busqueda de paso para este caso convexo long-only. Feng y Palomar [5] respalda la definicion de paridad; no se replica SCRIP general.')
  texto('Markowitz [1] fundamenta la varianza de cartera. Jagannathan y Ma [2] y DeMiguel et al. [8] relacionan restricciones y regularizacion. Best y Grauer [15] y Kan y Zhou [14] analizan el error de estimar medias: GMV y ERC no requieren pronosticos de retornos esperados. Garlappi et al. [3] contextualiza la incertidumbre, sin implementar su modelo multi-prior.')
  seccion('3. Costos y metricas')
  texto(paste0('Escenarios: ',paste(cfg$costos_pb,collapse=', '),' pb por unidad transada. El volumen suma compras y ventas y no se divide por dos. Se incluye la compra inicial. Para autofinanciar el costo se resuelve q + c suma(|q w_objetivo - w_previo|) = 1; el retorno neto es q(1+r_bruto)-1. Los pesos previos derivan con los retornos, como en la convencion de operaciones de DeMiguel et al. [12]; nuestra financiacion exacta es una implementacion distinta.'))
  texto(paste0('CAGR compone la riqueza y utiliza dias calendario/365,25. Volatilidad usa desviacion muestral diaria por raiz de ',cfg$anual,'. Sharpe usa media de excesos diarios sobre RF dividida por su desviacion muestral, por la misma raiz. La maxima caida incluye riqueza inicial de 1; se presenta con signo negativo. Rotacion anual es volumen de compras mas ventas dividido por los a\u00f1os calendario del tramo.'))
  texto('Anderson et al. [11] muestra que fechas y costos pueden alterar comparaciones de paridad de riesgo. Los costos aqui son escenarios de reasignacion, no cotizaciones ni costos internos de ETF. Hautsch y Voigt [13] justifica un limite importante: nuestros pesos no se eligen incorporando el costo al objetivo; descontarlo despues no equivale a optimizarlo conjuntamente.')

  nueva('Resultados fuera de muestra')
  seccion('4. Evaluacion final')
  texto(paste0('Tramo: ',base$inicio[1],' a ',base$fin[1],'; ',base$N[1],' retornos por estrategia. Ventana principal: ',cfg$principal,' dias. Tasas y rotacion en porcentaje; Sharpe sin unidad. Las cifras del informe se redondean, sin truncar los CSV.'))
  ff<-final[order(match(final$costo_pb,cfg$costos_pb),match(final$estrategia,estrategias)),]
  tabla(c('Costo pb','Cartera','CAGR %','Vol. %','Sharpe','Caida %','Rot. %'),
        cbind(ff$costo_pb,ff$estrategia,numero(100*ff$CAGR),numero(100*ff$VOL),numero(ff$SHARPE,4),numero(100*ff$MAX_DD),numero(100*ff$ROTACION_ANUAL)),
        c(.09,.09,.13,.13,.13,.13,.15))
  texto(paste0('A ',cfg$costo_inferencia,' pb, GMV tiene volatilidad ',pct(base$VOL[2]),' frente a ',pct(base$VOL[1]),' de EW. La comparacion de Sharpe considera tambien la media del exceso de retorno. Las rotaciones anuales de EW, GMV y ERC son ',paste(pct(base$ROTACION_ANUAL),collapse=', '),'. Un mismo costo unitario afecta de manera distinta a estrategias que operan cantidades diferentes.'))
  texto('Estas cifras proceden de resultados/metricas.csv. El comando tambien imprime las cifras con identificadores y genera resultados/trazabilidad.csv. La configuracion corresponde al dise\u00f1o documentado del proyecto; los resultados del tramo final se reportan sin elegir retrospectivamente un nuevo ganador.')

  nueva('Comparacion temporal y riqueza')
  t<-sapply(estrategias,function(s)m$SHARPE[m$ventana==cfg$principal & m$costo_pb==cfg$costo_inferencia & m$estrategia==s][match(c('Completo','Desarrollo','Final'),m$periodo[m$ventana==cfg$principal & m$costo_pb==cfg$costo_inferencia & m$estrategia==s])])
  tabla(c(paste('Periodo,',cfg$costo_inferencia,'pb'),'EW Sharpe','GMV Sharpe','ERC Sharpe'),
        cbind(c('Completo','Desarrollo','Final'),apply(t,2,numero,4)),c(.31,.18,.18,.18))
  texto('La comparacion por tramos permite observar cambios de ranking. La figura reinicia la riqueza en 1 antes del primer retorno final, conservando las posiciones anteriores y sin cobrar otra compra inicial artificial. Son resultados retrospectivos; no prueban estabilidad futura.')
  ds<-diario[diario$ventana==cfg$principal & diario$costo_pb==cfg$costo_inferencia & as.Date(diario$fecha)>=cfg$final,]
  fs<-as.Date(ds$fecha[ds$estrategia=='EW']); Y<-sapply(estrategias,function(s)cumprod(1+ds$retorno[ds$estrategia==s]))
  anterior<-tail(fechas_panel[fechas_panel<min(fs)],1)
  grafico(c(anterior,fs),rbind(rep(1,3),Y),estrategias)

  nueva('Inferencia y aporte propio')
  seccion('5. Comparaciones predefinidas')
  texto(paste0('Se comparan GMV-EW y ERC-EW, con ventana ',cfg$principal,' y costo ',cfg$costo_inferencia,' pb en el tramo final. Bootstrap estacionario conjunto: ',cfg$bootstrap,' replicas, bloque geometrico de longitud esperada ',cfg$bloque,' dias y semilla ',cfg$semilla,'. Se mantiene el emparejamiento temporal entre carteras.'))
  tabla(c('Diferencia','Observada','IC 95% inf.','IC 95% sup.','p ajustado'),
        cbind(inf$estrategia,numero(inf$diferencia_sharpe,4),numero(inf$inferior,4),numero(inf$superior,4),numero(inf$p_stepdown,4)),c(.14,.17,.18,.18,.18))
  texto(paste0('Los intervalos son basicos y puntuales, no simultaneos. Los valores p son unilaterales para superioridad, ajustados mediante un maximo centrado stepdown en las dos comparaciones. ',
      if(any(inf$p_stepdown<.05 & inf$diferencia_sharpe>0)) 'Alguna comparacion alcanza el 5% bajo estos supuestos; debe interpretarse junto con sus limites.' else 'No se encuentra evidencia de superioridad al 5%; esto tampoco demuestra igualdad de desempe\u00f1o.'))
  texto('Politis y Romano [7] fundamenta el remuestreo de bloques geometricos. Romano y Wolf [4] fundamenta la correccion conjunta secuencial. Ledoit y Wolf [6] motiva considerar dependencia y colas pesadas. Esta es una adaptacion no studentizada: no reproduce su intervalo studentizado ni corrige la busqueda de todas las ventanas y costos. Depende de estacionariedad y dependencia debil.')
  seccion('6. Umbral de costos')
  texto(paste0('Se aplica el mismo costo unitario a cada alternativa y a EW. La grilla de ',min(cfg$grilla_pb),' a ',max(cfg$grilla_pb),' pb busca el primer cambio de una ventaja positiva a no positiva; si existe, se refina la raiz. Si no hay ventaja inicial o cruce, se conserva NA en lugar de inventar un umbral.'))
  tabla(c('Alternativa','Diferencia a costo 0','Estado'),cbind(u$estrategia,numero(u$diferencia_costo0,4),u$estado),c(.14,.24,.47))
  texto(paste0(if(all(u$diferencia_costo0<=0)) 'Ambas alternativas parten con una diferencia no positiva incluso sin costos: no existe una ventaja inicial que pueda perderse en un umbral positivo. ' else 'La tabla distingue ausencia de ventaja inicial, ausencia de cruce en la banda y cruce encontrado. ',
      'La curva completa queda en resultados/curva_costos.csv y costos.pdf. Reportar la ausencia de cruce tambien es parte del aporte propio.'))

  nueva('Sensibilidad, validacion y conclusion')
  seccion('7. Sensibilidad en fechas comparables')
  ss<-sens[sens$costo_pb==cfg$costo_inferencia,]
  st<-sapply(estrategias,function(s)ss$SHARPE[ss$estrategia==s][match(cfg$ventanas,ss$ventana[ss$estrategia==s])])
  tabla(c('Ventana dias','EW Sharpe','GMV Sharpe','ERC Sharpe'),cbind(cfg$ventanas,apply(st,2,numero,4)),c(.25,.20,.20,.20))
  texto(paste0('La sensibilidad abarca el intervalo comun completo desde ',ss$inicio[1],' hasta ',ss$fin[1],', a ',cfg$costo_inferencia,' pb. Conserva la trayectoria y los costos de cada estrategia, incluida la inversion inicial cuando corresponde; no elige una nueva estrategia con estos resultados. El tramo final de cada ventana se conserva por separado en metricas.csv.'))
  seccion('Validacion')
  texto('El comando ejecuta once controles agrupados: casos analiticos GMV/ERC y frontera GMV; financiacion inicial; ausencia de costo sin operacion; compras mas ventas; deriva manual; costo cero; invariancia al modificar el futuro; permutacion de activos; restricciones, KKT y contribuciones ERC. Los registros identifican cada control, sin confundir que el programa corra con validar todas las cifras.')
  texto('La revision independiente en Python contrasta los retornos diarios, metricas y costos. La enumeracion de las caras del simplex comprueba GMV en fechas seleccionadas. La prueba portable ejecuta R limpio desde otra carpeta. Los archivos de validacion describen que se ejecuto y conservan sus tolerancias; los datos ocultos o futuros no estan disponibles.')
  seccion('Limites y conclusion')
  texto('Los sectores no son instrumentos directamente negociables. Se omiten impuestos, diferenciales, impacto, capacidad, financiacion y operaciones internas de los sectores. La historia es revisable, la covarianza cambia con la ventana y la inferencia no resuelve cambios estructurales. Los articulos [3], [8], [9], [11], [13], [14] y [15] contextualizan decisiones y limites; no se atribuyen sus modelos al codigo.')
  texto(paste0('A ',cfg$costo_inferencia,' pb en el tramo final: ',conclusion,' El aporte consiste en cuantificar costos, comparar ventanas sobre fechas comunes y documentar un resultado reproducible. La conclusion se limita a este universo y periodo.'))
  texto('La tabla de referencias distingue fuentes y paginas. El registro en el foro, la lectura individual completa y los aportes personales en GitHub deben confirmarse por el grupo; no se presentan como verificados por una asignacion de lecturas.',cex=.76)

  nueva('Referencias (1 de 2)','Numeracion identica a referencias_E2.csv; responsables y pasajes en la tabla de verificacion.')
  for(i in 1:8) referencia(i)
  nueva('Referencias (2 de 2)')
  for(i in 9:nrow(refs)) referencia(i)
  texto('Cuartiles JIF de JCR 2024, listado publicado en junio de 2025. Se declaran categoria y a\u00f1o; no se confunden con AIS o SJR. Las versiones de autor de los tres reemplazos estan identificadas por su fecha y paginacion en referencias_E2.csv.',cex=.75)
  dev.off();on.exit(NULL)

  # Gu\u00eda de cifras: cada fila es una salida real del R, con sus bloques de calculo.
  file.copy('resultados/trazabilidad.csv','documentacion/trazabilidad_informe.csv',overwrite=TRUE)
  pdf('documentacion/trazabilidad_informe.pdf',width=8.27,height=11.69,family='Helvetica',encoding='ISOLatin1.enc')
  on.exit(dev.off(),add=TRUE);pagina<-0
  nueva('Trazabilidad de las cifras del informe')
  for(i in seq_len(nrow(traza))) {
    if(y<.20) nueva('Trazabilidad de las cifras (continuacion)')
    texto(paste0(traza$id[i],': ',traza$presentado[i],' ',traza$unidad[i]),font=2,cex=.75,espacio=.003)
    texto(paste0(traza$origen[i],'. Calculo: ',traza$lineas_calculo[i],'. Salida: ',traza$lineas_salida[i]),cex=.69,espacio=.008)
  }
  dev.off();on.exit(NULL)
  pdf('documentacion/guia_defensa.pdf',width=8.27,height=11.69,family='Helvetica',encoding='ISOLatin1.enc')
  on.exit(dev.off(),add=TRUE);pagina<-0
  nueva('Guia breve para la defensa de EcoLab')
  seccion('Explicar la pregunta y el resultado')
  texto(paste0('Comparamos EW, GMV long-only y ERC sobre sectores estadounidenses. Estimamos con ',cfg$principal,' dias, rebalanceamos mensualmente y aplicamos los pesos al dia siguiente. A ',cfg$costo_inferencia,' pb en el tramo final, los Sharpe son ',paste(numero(base$SHARPE,4),collapse=', '),'. ',conclusion))
  seccion('Ejecutar y encontrar una cifra')
  texto('Desde la raiz: Rscript codigo/main.R. En RStudio abrir codigo/main.R y pulsar Source. Buscar un resultado en resultados/metricas.csv y su identificador en resultados/trazabilidad.csv. El CSV y PDF de trazabilidad indican las lineas actuales del bloque de calculo y su llamada.')
  seccion('Cambiar el dise\u00f1o en vivo')
  texto('Editar codigo/config.R y volver a ejecutar el comando. Ventana principal debe pertenecer a ventanas; costo_inferencia debe pertenecer a costos_pb. Por ejemplo, cambiar principal a 126 o sustituir 25 por 30 en ambos campos de costo. El informe y las figuras se regeneran desde los nuevos resultados. Estos cambios son demostraciones de sensibilidad: no reemplazan retrospectivamente el dise\u00f1o principal por el que mejor resulte.')
  seccion('Entender los costos')
  texto('Comparar el nuevo objetivo con los pesos que efectivamente se mantienen, despues de su deriva. Se cuentan compras mas ventas. En la primera inversion se parte de caja y el costo se financia reduciendo el capital invertido. Una cartera sin operacion no paga costo. El costo unitario representa un escenario, no una comision observada.')
  seccion('Articulos y aportes personales')
  texto('Cada integrante debe explicar al menos sus tres articulos: pregunta, datos, hallazgo y uso concreto. Los articulos 11, 12 y 13 fueron reemplazados por Anderson et al. (2012), DeMiguel et al. (2020) y Hautsch y Voigt (2019). Los tres siguen asignados a Jose Tomas Moran; consultar las hojas exactas y fuentes en referencias_E2.csv. La asignacion no certifica lectura.')
  texto('Todos deben poder explicar una funcion, ubicar una cifra y justificar el backtest. Registrar aportes reales con la propia cuenta de GitHub y acordar contribuciones.md. No fabricar commits, lecturas ni evaluaciones de compa\u00f1eros.')
  dev.off();on.exit(NULL)
  cat('Informe (8 paginas), guia y trazabilidad PDF regenerados desde los resultados.\n')
}
