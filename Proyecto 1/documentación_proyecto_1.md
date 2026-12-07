# Documentación Técnica — Proyecto Programado 1
**Curso:** IC4700 Lenguajes de Programación (Segundo Semestre de 2026, Grupo 2)  
**Paradigma:** Imperativo / Procedimental (Programación Estructurada)  
**Lenguajes implementados:** C, Pascal y Fortran  

---

## 1. Nota Técnica sobre el Asistente de Programación

* **Asistente de programación utilizado:** GitHub Copilot integrado en Visual Studio Code (VS Code).
* **Justificación de uso:** Se empleó un único asistente de programación (GitHub Copilot en VS Code) debido a su capacidad para trabajar directamente sobre el espacio de trabajo, generar código estructurado en múltiples lenguajes clásicos (C, Pascal y Fortran) manteniendo consistencia entre las tres versiones y facilitar la refactorización modular para cumplir con las restricciones de bajo acoplamiento (*data coupling*) y alta cohesión (*functional/sequential binding*).
* **Modalidad / Suscripción:** *[COMPLETAR: Indicar si se utilizó versión gratuita, GitHub Copilot Pro / Education, o suscripción paga]*.
* **Desglose de uso de tokens y costo estimado:**
  * **Tokens de entrada (prompts):** *[COMPLETAR: Cantidad estimada o registrada]*
  * **Tokens de salida (respuestas generadas):** *[COMPLETAR: Cantidad estimada o registrada]*
  * **Total de tokens:** *[COMPLETAR]*
  * **Costo representado (en colones costarricenses, CRC):** *[COMPLETAR: ₡0.00 si fue plan educativo/gratuito, o el monto equivalente según el tipo de cambio vigente en Costa Rica]*.

---

## 2. Secuencia de Prompts Suministrados

### Parte A — Prompts suministrados (Integrante 1)

#### Prompt 1: Generación inicial del algoritmo estructurado en C, Pascal y Fortran
> Actúa como un desarrollador experto en programación científica y lenguajes imperativos/procedimentales clásicos. Necesito que implementes en **C**, **Pascal** y **Fortran** el algoritmo estructurado que diseñamos para resolver el problema de la caída amortiguada de un paracaidista utilizando **Runge-Kutta de cuarto orden (RK4)** acoplado y **bisección** para hallar la constante de resistencia del aire (β).
>
> ### 1. Especificaciones del problema y modelo matemático
> - **Sistema de EDOs de primer orden:**
>   - dv/dt = g - ((β * g) / W) * v
>   - dx/dt = v
> - **Condiciones iniciales en t = 0:** v = 0 m/s, x = 0 m.
> - **Parámetros de entrada del usuario (3 valores):**
>   1. Peso/masa del paracaidista (kg, ej. 80)
>   2. Peso/masa de la impedimenta/equipamiento (kg, ej. 50)
>   3. Altura de salto (m, ej. 1500)
> - **Conversión y constantes:**
>   - Gravedad g = 9.81 m/s² (o usar W = (m_paracaidista + m_impedimenta) * g).
>   - Velocidad objetivo al llegar al suelo: 8 km/h, convertida a m/s (8 * 1000 / 3600 ≈ 2.2222 m/s).
>   - El algoritmo debe encontrar automáticamente el valor de β mediante bisección hasta que la velocidad de impacto esté dentro de una tolerancia dada (ej. 0.0001 m/s).
>
> ### 2. Restricciones de diseño y mantenibilidad
> - **Programación estructurada estricta:** Usa únicamente secuencias, condicionales y bucles estructurados. Prohibido usar `goto`, variables globales mutables o saltos no estructurados.
> - **Acoplamiento y cohesión (Coupling & Binding):**
>   - Divide la solución en 4 subprogramas/módulos bien definidos y cohesivos:
>     1. Cálculo de aceleración / derivada de velocidad: `calcular_aceleracion(v, beta, W, g)`
>     2. Simulación de caída con RK4 hasta alcanzar la altura de salto (con interpolación lineal final en el impacto): `simular_caida(beta, W, altura_salto, h, g)`
>     3. Búsqueda de β por bisección: `encontrar_beta(W, altura_salto, v_objetivo, tolerancia, g)`
>     4. Programa principal: lectura de los 3 parámetros, validación básica, cálculo de W, invocación de la búsqueda e impresión clara de resultados (β en kg/s o N·s/m y velocidad de impacto verificada en m/s y km/h).
>   - Comunica los módulos exclusivamente mediante paso de parámetros (*Data Coupling*).
> - **Mantenibilidad y pruebas:**
>   - Incluye comentarios claros explicando el propósito de cada bloque y fórmula clave.
>   - Respeta las convenciones idiomáticas y estándares modernos/portables de cada lenguaje:
>     - **C:** Estándar C99/C11 (`-Wall -Wextra` sin advertencias), usando `double` para precisión numérica.
>     - **Pascal:** Estándar ISO/Free Pascal (`fpc`), diferenciando claramente `function` y `procedure`, usando `Double` o `Real`.
>     - **Fortran:** Estándar Fortran 90/95/2003 (`gfortran -Wall -Wextra`), usando `implicit none`, `real(kind=8)` (o `double precision`), `intent(in)` en argumentos de entrada y separando `function` y `subroutine`.
>
> ### 3. Formato de entrega solicitado
> 1. Entrega primero el código completo en **C**, luego en **Pascal**, y finalmente en **Fortran**, cada uno en su bloque de código correspondiente y listo para compilar y ejecutar.
> 2. Al final, incluye una breve sección de **verificación y pruebas** indicando los comandos de compilación sugeridos y el valor de β obtenido para el caso de prueba (80 kg + 50 kg, 1500 m, ~8 km/h).

---

### Parte B — Prompts de corrección y refinamiento (Integrante 2)
*[ESPACIO RESERVADO PARA AGREGAR LOS PROMPTS UTILIZADOS POR EL COMPAÑERO PARA REFINAR EL COUPLING, BINDING, VALIDACIONES Y CORRECCIONES EN C, PASCAL Y FORTRAN]*

#### Prompt 2: *[Título breve del prompt del compañero]*
> *[Pegar aquí el texto exacto del prompt suministrado a GitHub Copilot]*

---

## 3. Resultado Experimental (Pregunta de Investigación Física)

Para los parámetros de prueba establecidos en el enunciado:
* **Masa del paracaidista:** $80\text{ kg}$
* **Masa del equipamiento (impedimenta):** $50\text{ kg}$
* **Masa total ($m$):** $130\text{ kg}$ $\rightarrow$ **Peso total ($W$):** $130 \times 9.81 = 1275.3\text{ N}$
* **Altura de salto:** $1500\text{ m}$
* **Velocidad objetivo de aterrizaje:** $8\text{ km/h} \approx 2.222222\text{ m/s}$

**Constante de resistencia obtenida ($\beta$):**  
$$\beta \approx 573.885\text{ kg/s} \quad (\text{o }\text{N}\cdot\text{s/m})$$