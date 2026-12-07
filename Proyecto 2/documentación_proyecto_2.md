# Documentación Técnica — Proyecto Programado 2
**Curso:** IC4700 Lenguajes de Programación (Segundo Semestre de 2026, Grupo 2)  
**Paradigma:** Funcional  
**Lenguajes implementados:** Haskell y Scheme  

---

## 1. Nota Técnica sobre el Asistente de Programación

* **Asistente de programación utilizado:** GitHub Copilot integrado en Visual Studio Code (VS Code).
* **Justificación de uso:** Se mantuvo el uso exclusivo de GitHub Copilot en VS Code como asistente de programación para asegurar continuidad con el modelo matemático y la estructura modular definida en el Proyecto 1, traduciendo los subprogramas imperativos a funciones puras y recursión de cola en Haskell y Scheme.
* **Modalidad / Suscripción:** *[COMPLETAR: Indicar si se utilizó versión gratuita, GitHub Copilot Pro / Education, o suscripción paga]*.
* **Desglose de uso de tokens y costo estimado:**
  * **Tokens de entrada (prompts):** *[COMPLETAR: Cantidad estimada o registrada]*
  * **Tokens de salida (respuestas generadas):** *[COMPLETAR: Cantidad estimada o registrada]*
  * **Total de tokens:** *[COMPLETAR]*
  * **Costo representado (en colones costarricenses, CRC):** *[COMPLETAR: ₡0.00 si fue plan educativo/gratuito, o el monto equivalente según el tipo de cambio vigente en Costa Rica]*.

---

## 2. Secuencia de Prompts Suministrados

### Parte A — Prompts suministrados (Integrante 1)

#### Prompt 1: Implementación funcional del algoritmo en Haskell y Scheme
> Actúa como un desarrollador experto en programación científica y lenguajes funcionales (**Haskell** y **Scheme**). Necesito que implementes en **Haskell** y **Scheme** el algoritmo estructurado que diseñamos para resolver el problema de la caída amortiguada de un paracaidista utilizando **Runge-Kutta de cuarto orden (RK4)** acoplado y **bisección** para hallar la constante de resistencia del aire (β).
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
>   - Gravedad g = 9.81 m/s² y peso total W = (m_paracaidista + m_impedimenta) * g.
>   - Velocidad objetivo al llegar al suelo: 8 km/h, convertida a m/s (8 * 1000 / 3600 ≈ 2.2222 m/s).
>   - El algoritmo debe encontrar automáticamente el valor de β mediante bisección hasta que la velocidad de impacto esté dentro de una tolerancia dada (ej. 0.0001 m/s).
>
> ### 2. Restricciones de diseño y mantenibilidad
> - **Programación pura y recursión estructurada:** Evita estado mutable global y efectos secundarios innecesarios dentro de la lógica matemática; aísla la lectura/impresión de datos en la capa de entrada/salida (`IO` en Haskell y procedimientos de I/O en Scheme).
> - **Modularidad, acoplamiento y cohesión:**
>   - Estructura la solución en las mismas 4 responsabilidades lógicas, comunicadas estrictamente mediante argumentos de función:
>     1. Cálculo de aceleración / derivada de velocidad: `calcular_aceleracion` (`v`, `beta`, `W`, `g`)
>     2. Simulación de caída con RK4 hasta alcanzar la altura de salto (con interpolación lineal final en el impacto): `simular_caida` (`beta`, `W`, `altura_salto`, `h`, `g`)
>     3. Búsqueda de β por bisección: `encontrar_beta` (`W`, `altura_salto`, `v_objetivo`, `tolerancia`, `g`)
>     4. Programa principal: lectura de los 3 parámetros, validación básica, cálculo de W, invocación de la búsqueda e impresión clara de resultados (β en kg/s o N·s/m y velocidad de impacto verificada en m/s y km/h).
> - **Mantenibilidad y estándares:**
>   - Incluye comentarios claros explicando cada función y paso clave de RK4 y bisección.
>   - **Haskell:** Código portable en Haskell 2010 / GHC (`-Wall`), usando `Double` para precisión numérica y signaturas de tipo explícitas en todas las funciones.
>   - **Scheme:** Código estándar R7RS (o compatible con Guile / Racket / Chicken), usando números de punto flotante (`inexact`) y recursión de cola (`tail recursion`) en los bucles iterativos de simulación y bisección.
>
> ### 3. Formato de entrega solicitado
> 1. Entrega primero el código completo en **Haskell**, luego en **Scheme**, cada uno en su bloque de código correspondiente y listo para compilar o ejecutar.
> 2. Al final, incluye una breve sección de **verificación y pruebas** indicando los comandos de ejecución/compilación sugeridos y el valor de β obtenido para el caso de prueba (80 kg + 50 kg, 1500 m, ~8 km/h).

---

### Parte B — Prompts de corrección y refinamiento (Integrante 2)
*[ESPACIO RESERVADO PARA AGREGAR LOS PROMPTS UTILIZADOS POR EL COMPAÑERO EN HASKELL Y SCHEME]*

#### Prompt 2: *[Título breve del prompt del compañero]*
> *[Pegar aquí el texto exacto del prompt suministrado a GitHub Copilot]*

---

## 3. Función Matemática que Describe los Programas

Sea $m_p \in \mathbb{R}^+$ la masa del paracaidista, $m_e \in \mathbb{R}^+_0$ la masa de la impedimenta y $H \in \mathbb{R}^+$ la altura de salto, con constantes físicas $g = 9.81\text{ m/s}^2$, paso de integración $h = 0.01\text{ s}$, velocidad objetivo $v_{\text{obj}} = \frac{20}{9}\text{ m/s}$ ($8\text{ km/h}$) y tolerancia $\varepsilon = 10^{-4}\text{ m/s}$.

El peso total del sistema se define como:
$$W(m_p, m_e) = (m_p + m_e)g$$

### 3.1. Campo vectorial del sistema dinámico (EDOs)
Para un coeficiente de resistencia $\beta \ge 0$, la tasa de cambio de la velocidad y la posición vertical está dada por la función vectorial $F_\beta : \mathbb{R}^2 \to \mathbb{R}^2$:
$$F_\beta(v, x) = \begin{pmatrix} a_\beta(v) \\ v \end{pmatrix}, \quad \text{donde } a_\beta(v) = g - \frac{\beta g}{W}v$$

### 3.2. Operador de paso de Runge-Kutta de cuarto orden (RK4)
Dado un estado $s_n = (v_n, x_n)$ en el instante $t_n = n h$ con $s_0 = (0, 0)$, el operador de transición $\Phi_{\beta, h} : \mathbb{R}^2 \to \mathbb{R}^2$ calcula $s_{n+1} = \Phi_{\beta, h}(s_n)$ mediante:
$$\begin{aligned}
k_1 &= F_\beta(s_n) \\
k_2 &= F_\beta\!\left(s_n + \frac{h}{2}k_1\right) \\
k_3 &= F_\beta\!\left(s_n + \frac{h}{2}k_2\right) \\
k_4 &= F_\beta(s_n + h k_3) \\
\Phi_{\beta, h}(s_n) &= s_n + \frac{h}{6}(k_1 + 2k_2 + 2k_3 + k_4)
\end{aligned}$$

### 3.3. Función de velocidad de impacto $V_{\text{imp}}(\beta)$
Sea $N(\beta) = \min \{ n \in \mathbb{N} \mid x_n \ge H \}$ el primer índice discreto donde la trayectoria alcanza o supera el suelo $H$, donde $(v_n, x_n) = \Phi_{\beta, h}^{(n)}(0, 0)$. La velocidad de impacto aproximada por interpolación lineal en $x = H$ es:
$$V_{\text{imp}}(\beta) = v_{N(\beta)-1} + \left(\frac{H - x_{N(\beta)-1}}{x_{N(\beta)} - x_{N(\beta)-1}}\right)\left(v_{N(\beta)} - v_{N(\beta)-1}\right)$$

### 3.4. Función global del programa $\mathcal{P}(m_p, m_e, H)$
El programa completo define una función parcial $\mathcal{P} : \mathbb{R}^+ \times \mathbb{R}^+_0 \times \mathbb{R}^+ \rightharpoonup \mathbb{R}^+$ que determina el coeficiente de resistencia $\beta^*$ mediante el método de bisección sobre el intervalo inicial $\left[0, \frac{2W}{v_{\text{obj}}}\right]$, hallando la raíz de $E(\beta) = V_{\text{imp}}(\beta) - v_{\text{obj}}$:
$$\mathcal{P}(m_p, m_e, H) = \beta^* \quad \text{tal que} \quad \left| V_{\text{imp}}(\beta^*) - v_{\text{obj}} \right| \le \varepsilon$$