validar <- function(R,fechas,dec,cfg) {
  S <- diag(c(1,4,9))
  stopifnot(max(abs(gmv(S)-(1/diag(S))/sum(1/diag(S))))<1e-9)
  stopifnot(max(abs(erc(S)-(1/sqrt(diag(S)))/sum(1/sqrt(diag(S)))))<1e-7)
  stopifnot(max(abs(gmv(matrix(c(1,2,2,9),2))-c(1,0)))<1e-9)
  f <- financiar(c(0,0),c(.5,.5),.01)
  stopifnot(abs(f['q']-1/1.01)<1e-12)
  stopifnot(financiar(c(.5,.5),c(.5,.5),.01)['q']==1)
  stopifnot(financiar(c(1,0),c(0,1),0)['volumen']==2)
  fechas2 <- as.Date('2020-01-01')+0:2
  mini <- list(ix=1L,W=array(c(.5,.5),c(1,2,1)))
  tr <- trayectoria(rbind(c(0,0),c(.1,0),c(0,.1)),fechas2,mini,1)
  stopifnot(abs(tr$bruto[1]-.05)<1e-12,abs(tr$bruto[2]-(.5/1.05)*.1)<1e-12)
  stopifnot(max(abs(netear(tr,0)$retorno-tr$bruto))<1e-12)
  # Modificar solamente futuro y recalcular decisiones: prefijo identico.
  corte <- which(fechas>=as.Date('2010-01-01'))[1]
  R2 <- R; R2[seq.int(corte,nrow(R)),] <- R2[seq.int(corte,nrow(R)),]*1.7+.001
  d2 <- decisiones(R2,fechas,cfg$principal,cfg$invertir)
  j <- which(dec$ix<corte)
  stopifnot(max(abs(d2$W[j,,,drop=FALSE]-dec$W[j,,,drop=FALSE]))<1e-12)
  S <- cov(R[1:252,]); perm <- rev(seq_len(ncol(R)))
  stopifnot(max(abs(gmv(S[perm,perm])[perm]-gmv(S)))<1e-8)
  stopifnot(max(abs(erc(S[perm,perm])[perm]-erc(S)))<1e-8)
  z <- dec$diagnostico
  stopifnot(max(z$error_suma)<1e-8,min(z$minimo)>-1e-10,
            max(z$kkt)<1e-8,max(z$error_erc)<1e-7)
  data.frame(prueba=c('GMV diagonal analitica','ERC diagonal analitica',
    'GMV solucion en frontera','Costo inicial autofinanciado','Sin operacion sin costo',
    'Volumen compras mas ventas','Deriva manual','Costo cero',
    'Invariancia al futuro','Permutacion de activos GMV y ERC',
    'Restricciones, KKT y contribuciones ERC'),resultado='APROBADA')
}
