# Todas las tasas y pesos internos son fracciones, nunca porcentajes.
leer_diario <- function(archivo, marcador=NULL) {
  s <- readLines(archivo, warn=FALSE)
  if (!is.null(marcador)) s <- s[seq.int(grep(marcador,s,fixed=TRUE)[1]+1L,length(s))]
  inicio <- which(grepl('^,[A-Za-z]',s))[1]
  filas <- which(grepl('^[0-9]{8},',s) & seq_along(s)>inicio)
  # Solo el primer bloque: excluye el bloque equiponderado del proveedor.
  fin <- filas[which(c(diff(filas)!=1,TRUE))[1]]
  d <- read.csv(text=paste(s[inicio:fin],collapse='\n'),check.names=FALSE)
  names(d)[1] <- 'fecha'
  d$fecha <- as.Date(as.character(d$fecha),'%Y%m%d')
  stopifnot(!anyNA(d),!anyDuplicated(d$fecha),all(diff(d$fecha)>0))
  d
}

# QP de minima varianza long-only: conjunto activo y condiciones KKT.
gmv <- function(S) {
  S <- S/mean(diag(S)); n <- nrow(S); w <- rep(1/n,n); F <- seq_len(n)
  for (iter in 1:500) {
    v <- solve(S[F,F,drop=FALSE],rep(1,length(F)))
    z <- numeric(n); z[F] <- v/sum(v)
    if (any(z[F] < -1e-12)) {
      neg <- F[z[F] < -1e-12]; alpha <- min(w[neg]/(w[neg]-z[neg]))
      w <- w+alpha*(z-w); F <- F[w[F]>1e-11]
    } else {
      w <- z; grad <- as.vector(S%*%w); lam <- sum(w*grad)
      I <- setdiff(seq_len(n),F)
      if (!length(I) || min(grad[I]-lam)>=-1e-10) return(w)
      F <- c(F,I[which.min(grad[I]-lam)])
    }
  }
  stop('GMV no convergio')
}

# ERC resuelve el problema convexo de presupuestos iguales, luego normaliza.
erc <- function(S) {
  S <- S/mean(diag(S)); n <- nrow(S); b <- rep(1/n,n)
  x <- 1/sqrt(diag(S)); x <- x/sqrt(sum(x*(S%*%x)))
  f <- function(x) sum(x*(S%*%x))/2-sum(b*log(x))
  for (i in 1:100) {
    g <- as.vector(S%*%x)-b/x
    if (max(abs(g))<1e-11) break
    step <- solve(S+diag(b/x^2),g); a <- 1
    while (any(x-a*step<=0) || f(x-a*step)>f(x)-1e-4*a*sum(g*step)) {
      a <- a/2; if(a<1e-14) break
    }
    x <- x-a*step
    rc <- x*as.vector(S%*%x)
    if(max(abs(rc/sum(rc)-b))<1e-10) break
  }
  w <- x/sum(x); rc <- w*as.vector(S%*%w)
  stopifnot(max(abs(rc/sum(rc)-b))<1e-7)
  w
}

decisiones <- function(R,fechas,ventana,invertir) {
  cierre <- which(c(format(fechas[-length(fechas)],'%Y-%m') !=
                    format(fechas[-1],'%Y-%m'),FALSE))
  ix <- cierre[cierre>=ventana & fechas[cierre]>=invertir]
  W <- array(NA_real_,c(length(ix),ncol(R),3),
             dimnames=list(NULL,colnames(R),c('EW','GMV','ERC')))
  diag <- data.frame()
  for (j in seq_along(ix)) {
    i <- ix[j]; S <- cov(R[(i-ventana+1):i,,drop=FALSE])
    stopifnot(min(eigen(S,symmetric=TRUE,only.values=TRUE)$values)>0)
    W[j,,1] <- rep(1/ncol(R),ncol(R)); W[j,,2] <- gmv(S); W[j,,3] <- erc(S)
    w <- W[j,,2]; g <- as.vector(S%*%w); lam <- sum(w*g)
    rc <- W[j,,3]*as.vector(S%*%W[j,,3])
    diag <- rbind(diag,data.frame(fecha=fechas[i],ventana=ventana,
      error_suma=max(abs(apply(W[j,,,drop=FALSE],3,sum)-1)),
      minimo=min(W[j,,]),kkt=max(abs(g[w>1e-8]-lam),pmax(lam-g,0)),
      error_erc=max(abs(rc/sum(rc)-1/ncol(R)))))
  }
  list(ix=ix,W=W,diagnostico=diag)
}

# Costos exactos autofinanciados: q+c*sum(abs(q*objetivo-previo))=1.
# Se cuentan compras Y ventas. Una reasignacion 100% supone volumen 2.
financiar <- function(previo,objetivo,costo) {
  if(costo==0) return(c(q=1,volumen=sum(abs(objetivo-previo))))
  q <- 1
  for(i in 1:100) {
    nuevo <- 1-costo*sum(abs(q*objetivo-previo))
    if(abs(nuevo-q)<1e-14) {q<-nuevo;break}; q<-nuevo
  }
  vol <- sum(abs(q*objetivo-previo))
  stopifnot(q>0,abs(q+costo*vol-1)<1e-12)
  c(q=q,volumen=vol)
}

trayectoria <- function(R,fechas,dec,s) {
  ix <- seq.int(dec$ix[1]+1,nrow(R)); n <- length(ix); p <- ncol(R)
  bruto <- numeric(n); previo <- objetivo <- matrix(0,n,p)
  reb <- logical(n); w <- numeric(p)
  for(j in seq_along(ix)) {
    i <- ix[j]; k <- match(i-1,dec$ix); previo[j,] <- w
    if(!is.na(k)) {w <- dec$W[k,,s];reb[j]<-TRUE}
    objetivo[j,] <- w; bruto[j] <- sum(w*R[i,])
    w <- w*(1+R[i,])/(1+bruto[j])
  }
  list(fecha=fechas[ix],ix=ix,bruto=bruto,previo=previo,objetivo=objetivo,reb=reb)
}

netear <- function(tr,costo_pb) {
  q <- rep(1,length(tr$bruto)); vol <- numeric(length(q))
  for(j in which(tr$reb)) {
    a <- financiar(tr$previo[j,],tr$objetivo[j,],costo_pb/10000)
    q[j] <- a['q']; vol[j] <- a['volumen']
  }
  data.frame(fecha=tr$fecha,retorno=q*(1+tr$bruto)-1,
             bruto=tr$bruto,costo=1-q,volumen=vol,rebalanceo=tr$reb)
}

metricas <- function(d,rf,fecha_anterior,anual=252) {
  r <- d$retorno; exceso <- r-rf
  anos <- as.numeric(tail(d$fecha,1)-fecha_anterior)/365.25
  riqueza <- c(1,cumprod(1+r)); caida <- riqueza/cummax(riqueza)-1
  c(CAGR=tail(riqueza,1)^(1/anos)-1,VOL=sd(r)*sqrt(anual),
    SHARPE=mean(exceso)/sd(exceso)*sqrt(anual),MAX_DD=min(caida),
    ROTACION_ANUAL=sum(d$volumen)/anos,N=length(r))
}

# Bootstrap estacionario conjunto: mantiene la dependencia entre estrategias.
# Intervalos basicos y stepdown maximo centrado para dos hipotesis unilaterales.
inferencia <- function(X,B,bloque,semilla,anual=252) {
  set.seed(semilla); n <- nrow(X)
  sharpe <- function(x) apply(x,2,function(y)mean(y)/sd(y)*sqrt(anual))
  dif <- function(x) {s<-sharpe(x);s[-1]-s[1]}
  obs <- dif(X); boot <- matrix(NA_real_,B,2)
  for(b in seq_len(B)) {
    idx <- integer(n); idx[1] <- sample.int(n,1)
    reinicio <- runif(n)<1/bloque; nuevos <- sample.int(n,n,replace=TRUE)
    for(t in 2:n) idx[t] <- if(reinicio[t]) nuevos[t] else idx[t-1]%%n+1
    boot[b,] <- dif(X[idx,,drop=FALSE])
  }
  centrado <- sweep(boot,2,obs,'-'); orden <- order(obs,decreasing=TRUE)
  p <- numeric(2); anterior <- 0
  for(k in 1:2) {
    restantes <- orden[k:2]
    mx <- apply(centrado[,restantes,drop=FALSE],1,max)
    anterior <- max(anterior,(1+sum(mx>=obs[orden[k]]))/(B+1));p[orden[k]]<-anterior
  }
  data.frame(estrategia=c('GMV','ERC'),diferencia_sharpe=obs,
    inferior=2*obs-apply(boot,2,quantile,.975),
    superior=2*obs-apply(boot,2,quantile,.025),p_stepdown=p)
}
