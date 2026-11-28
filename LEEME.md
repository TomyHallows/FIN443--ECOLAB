# EcoLab - E2

## Pregunta y datos
¿Las carteras de mínima varianza y paridad de riesgo superan a una cartera equiponderada en Sharpe neto de costos fuera de muestra sobre diez sectores estadounidenses entre 2007 y 2025?

EW, mínima varianza long-only (GMV) y ERC; ventana principal de 252 días, rebalanceo mensual, deriva entre rebalanceos y pesos aplicados al día siguiente. Desarrollo hasta 2015 y evaluación final 2016-2025. Costos hipotéticos de 0, 10, 25 y 50 pb por unidad de compras más ventas, autofinanciados e incluyendo la inversión inicial.

Kenneth French Data Library: bloque de retornos diarios ponderados por capitalización de **10 Industry Portfolios** y RF de **Fama/French Research Data Factors (Daily)**. Se incluyen los originales descargados el 24-11-2026, sus ZIP y procedencia con SHA-256. Cabeceras: versión CRSP 202609. Retornos originales en porcentaje, convertidos a fracciones.

Fuente: https://mba.tuck.dartmouth.edu/pages/faculty/ken.french/data_library.html

Son portafolios de investigación y datos revisables, no ETF ni una base point-in-time. Los costos son escenarios de reasignación, no costos observados de sus activos subyacentes.

## Ejecutar
Desde la raíz de esta carpeta:

```sh
Rscript codigo/main.R
```

En RStudio, abrir `codigo/main.R` y pulsar **Source**. El programa localiza su raíz. Usa solo R base; no requiere Python, conexión, paquetes adicionales ni rutas personales. La revisión local se ejecutó con R 4.5.1. Límite del enunciado: 15 minutos.

Genera pesos, retornos, métricas, sensibilidad, costos, inferencia, controles y figuras en `resultados/`. También regenera `informe.pdf` (8 páginas), la guía de defensa y la trazabilidad CSV/PDF de `documentacion/`. Los CSV conservan fracciones y punto decimal; el informe redondea los números para presentación.

## Parámetros y defensa
Editar `codigo/config.R` y ejecutar nuevamente. `principal` debe estar en `ventanas`; `costo_inferencia` debe estar en `costos_pb`. Este costo se usa también en las comparaciones temporales, figuras e informe. Ejemplos: principal 126; o sustituir 25 por 30 tanto en `costos_pb` como en `costo_inferencia`. El bloque puede cambiarse sin romper la trazabilidad; la anualización usa `anual`.

Estas modificaciones demuestran sensibilidad, no autorizan elegir retrospectivamente el diseño con mejor resultado final. Los productos del diseño principal deben conservarse al entregar.

## Validación
- `resultados/pruebas.csv`: once controles agrupados del comando.
- `resultados/diagnostico_optimizacion.csv`: restricciones, KKT y contribuciones ERC por cierre.
- `resultados/auditoria_independiente.json`: recálculo con tenencias monetarias y costos por bisección desde los originales; alcance real en la bitácora.
- `resultados/trazabilidad.csv` y su PDF en `documentacion/`: identificadores, valores y líneas actuales de cálculo/salida.
- `documentacion/validacion_portable.txt`: ejecución limpia y cambios realmente probados.

La ejecución principal requiere solo R. La auditoría de desarrollo usa Python con NumPy/Pandas; su fuente está en `documentacion/auditoria_independiente.py` y no es necesaria para producir resultados.

## Referencias y pendientes humanos
La propuesta fue aprobada según el correo del profesor compartido por Joaquín. Cederburg se excluyó del conjunto final. `referencias_E2.csv` contiene quince artículos, tres por integrante. Los números 11-13 reemplazan los artículos ocupados por Anderson et al. (2012), DeMiguel et al. (2020) y Hautsch y Voigt (2019), asignados a José Tomás Morán.

Los quince DOI no aparecen en la copia del foro del 25-11-2026, 09:47. Esto no reserva artículos ni descarta publicaciones posteriores. Registrar un mensaje por artículo y confirmar prioridad y lecturas personales. Cuartiles JIF JCR 2024, publicados en junio de 2025, con categoría y evidencia documental; no son AIS ni SJR.

Cada integrante debe aportar desde su propia cuenta de GitHub, confirmar contribuciones reales y preparar sus tres artículos. El ZIP de origen no contiene historial Git. No se han fabricado commits, lecturas ni acuerdos del grupo.

La entrega es **el enlace al repositorio** en Webcursos, buzón E2, hasta el 28-11-2026 a las 23:59. Cada integrante envía individualmente la evaluación de pares al profesor según el enunciado. Defensa: 30-11-2026. Esta revisión no se ha publicado ni enviado.

Los PDF de artículos se conservan fuera del repositorio para lectura, sin presumir permiso de redistribución. El CSV contiene los RUT exigidos. `PROPUESTA_E2.md` y `ACTIVIDAD_2.md` conservan antecedentes históricos.
