# Protocolo fijado antes de ejecutar resultados, 24-11-2026.
cfg <- list(inicio=as.Date('2006-01-01'), fin=as.Date('2025-12-31'),
            invertir=as.Date('2007-01-01'), final=as.Date('2016-01-01'),
            ventanas=c(126L,252L,504L), principal=252L,
            costos_pb=c(0,10,25,50), costo_inferencia=25,
            grilla_pb=seq(0,50,by=0.1), bootstrap=1999L,
            bloque=20L, semilla=443L, anual=252)
