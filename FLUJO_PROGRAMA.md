# Flujo completo del programa de caída libre con paracaídas

Este documento explica el funcionamiento completo del programa desde la entrada de datos hasta la obtención del coeficiente de resistencia `beta`.

## Flujo general

```text
Datos del usuario
    ↓
Cálculo del peso total
    ↓
Preparación del intervalo de beta
    ↓
Refinamiento por bisección
    ↓
Velocidad de impacto aproximada
    ↓
Resultados mostrados
```

## Datos de ejemplo

Se utilizarán los siguientes datos:

```text
Masa del paracaidista: 80 kg
Masa del equipamiento: 20 kg
Altura del salto: 100 m
Gravedad: 9.81 m/s²
Paso de simulación: 0.01 s
Velocidad objetivo: 8 km/h
Tolerancia: 0.0001 m/s
```

---

## 1. Inicio de `main`

La función `main` declara las constantes principales:

```c
const double gravedad = 9.81;
const double paso = 0.01;
const double objetivo = 8.0 * 1000.0 / 3600.0;
const double tolerancia = 0.0001;
```

La velocidad objetivo se convierte de kilómetros por hora a metros por segundo:

```text
8 km/h = 8 × 1000 / 3600
        = 2.222222 m/s
```

---

## 2. Entrada de datos

La función `leer_datos` solicita al usuario:

```text
Masa del paracaidista (kg):
Masa del equipamiento (kg):
Altura de salto (m):
```

Para el ejemplo:

```text
Masa del paracaidista: 80
Masa del equipamiento: 20
Altura de salto: 100
```

La función `datos_validos` comprueba que:

- La masa sea mayor que cero.
- El equipamiento sea mayor o igual que cero.
- La altura sea mayor que cero.
- Los valores sean finitos.

Si alguno no cumple las condiciones, el programa termina con un mensaje de error.

---

## 3. Cálculo del peso

El peso total se obtiene multiplicando la masa total por la gravedad:

```c
peso = (masa + equipamiento) * gravedad;
```

En el ejemplo:

```text
Peso = (80 + 20) × 9.81
Peso = 981 N
```

El peso representa la fuerza gravitacional sobre el paracaidista y su equipamiento.

---

## 4. Preparación del intervalo de `beta`

El programa llama a `encontrar_beta` para calcular el valor de `beta` que produce la velocidad objetivo.

Primero, `preparar_intervalo_beta` establece:

```text
bajo = 0
alto = 2 × peso / objetivo
```

En el ejemplo:

```text
alto = 2 × 981 / 2.222222
     = 882.9 aproximadamente
```

Por tanto, el intervalo inicial es:

```text
0 ≤ beta buscado ≤ 882.9
```

### ¿Qué significan bajo y alto?

- `bajo` contiene un `beta` cuya velocidad de impacto es mayor que el objetivo.
- `alto` contiene un `beta` cuya velocidad de impacto es menor que el objetivo.
- La solución buscada se encuentra entre ambos.

---

## 5. Simulación con `beta = 0`

Se simula la caída sin resistencia aerodinámica:

```c
simular_caida(0.0, 981, 100, 0.01, 9.81, &velocidad_baja);
```

Sin resistencia, la velocidad de impacto teórica es:

```text
v = √(2gh)
v = √(2 × 9.81 × 100)
v = 44.29 m/s
```

Esta velocidad es mayor que el objetivo:

```text
44.29 m/s > 2.222222 m/s
```

Por eso, `beta = 0` sirve como límite `bajo`.

---

## 6. Simulación con `beta = 882.9`

Ahora se simula la caída con un valor alto de resistencia:

```c
simular_caida(882.9, 981, 100, 0.01, 9.81, &velocidad_alta);
```

La velocidad límite teórica aproximada es:

```text
velocidad límite = peso / beta
                  = 981 / 882.9
                  = 1.111 m/s
```

Esta velocidad es menor que el objetivo:

```text
1.111 m/s < 2.222222 m/s
```

Por eso, `882.9` sirve como límite `alto`.

Con los dos resultados se confirma que la solución está dentro del intervalo:

```text
beta bajo:  velocidad mayor que el objetivo
beta alto:  velocidad menor que el objetivo
```

---

## 7. Primera iteración de bisección

La función `refinar_beta` divide el intervalo:

```text
medio = bajo + (alto - bajo) / 2
medio = 0 + (882.9 - 0) / 2
medio = 441.45
```

Luego prueba:

```c
simular_caida(441.45, 981, 100, 0.01, 9.81, &velocidad);
```

La velocidad límite teórica de este valor sería:

```text
981 / 441.45 = 2.222 m/s
```

Este resultado está muy cerca del objetivo.

Si la diferencia fuera mayor que `0.0001 m/s`, el programa movería un límite:

```c
if (velocidad > objetivo) {
    bajo = medio;
} else {
    alto = medio;
}
```

- Si la velocidad calculada es mayor que el objetivo, necesita más resistencia: `bajo = medio`.
- Si la velocidad calculada es menor que el objetivo, necesita menos resistencia: `alto = medio`.

---

## 8. Funcionamiento de `simular_caida`

La función `simular_caida` comienza cada simulación con:

```text
velocidad inicial = 0 m/s
posición inicial  = 0 m
tiempo inicial    = 0 s
```

Cada iteración avanza `0.01 s`.

Los primeros pasos tendrían una forma similar a:

```text
Paso 0: velocidad = 0.000 m/s, posición = 0.000 m
Paso 1: velocidad = 0.098 m/s, posición = 0.001 m
Paso 2: velocidad = 0.196 m/s, posición = 0.002 m
```

Los valores exactos dependen de `beta`.

La simulación termina cuando:

- La posición calculada alcanza o supera la altura.
- Aparece un valor infinito o no válido.
- La posición deja de aumentar.
- Se supera el límite de 10 millones de pasos.

---

## 9. Cálculo de la aceleración

La función `calcular_aceleracion` aplica:

```text
a = g - (beta × g / peso) × v
```

Con `beta = 441.45`, `peso = 981 N` y `velocidad = 1 m/s`:

```text
a = 9.81 - (441.45 × 9.81 / 981) × 1
a = 9.81 - 4.416
a = 5.394 m/s²
```

Mientras aumenta la velocidad, disminuye la aceleración.

Si la velocidad alcanza:

```text
v = peso / beta
v = 981 / 441.45
v = 2.222 m/s
```

entonces:

```text
a = 9.81 - (441.45 × 9.81 / 981) × 2.222
a = 0
```

En ese punto se alcanza una velocidad límite aproximadamente constante.

---

## 10. Avance por Runge-Kutta de cuarto orden

La función `avanzar_estado` usa cuatro estimaciones:

```text
k1 = estado al inicio del intervalo
k2 = estado a mitad usando k1
k3 = estado a mitad usando k2
k4 = estado al final usando k3
```

Las nuevas velocidad y posición se calculan con:

```text
velocidad_nueva =
    velocidad +
    (paso / 6) × (k1v + 2k2v + 2k3v + k4v)

posición_nueva =
    posición +
    (paso / 6) × (k1x + 2k2x + 2k3x + k4x)
```

Este método obtiene mayor precisión que usar una sola aceleración durante todo el intervalo.

---

## 11. Interpolación al cruzar la altura

Puede suceder que el paso anterior quede antes de la altura y el siguiente quede después:

```text
estado anterior: posición = 99.994 m
estado siguiente: posición = 100.006 m
velocidad anterior: 2.2219 m/s
velocidad siguiente: 2.2222 m/s
altura objetivo: 100 m
```

Como el salto no termina exactamente en el último punto calculado, `interpolar_velocidad` calcula la fracción recorrida dentro del intervalo:

```text
fracción = (100 - 99.994) / (100.006 - 99.994)
         = 0.006 / 0.012
         = 0.5
```

Después calcula la velocidad interpolada:

```text
v = 2.2219 + 0.5 × (2.2222 - 2.2219)
  = 2.22205 m/s
```

Así se evita tomar simplemente la velocidad del paso que superó la altura.

---

## 12. Refinamiento completo por bisección

Las iteraciones pueden reducir el intervalo de esta manera:

```text
[0, 882.9]
[441.45, 882.9]
[441.45, 662.17]
[441.45, 551.81]
[441.45, 496.63]
[... continúa dividiendo el intervalo ...]
```

Cada iteración reduce el intervalo a la mitad.

La búsqueda termina cuando:

```text
|velocidad calculada - velocidad objetivo| ≤ 0.0001
```

Para el ejemplo, la solución teórica es aproximadamente:

```text
beta ≈ 441.45 kg/s
```

Internamente, el resultado puede tener más cifras decimales.

---

## 13. Resultados finales

La función `mostrar_resultados` imprime:

```text
Peso total W: 981.000000 N
Beta: 441.4500000000 kg/s (equivalente a N*s/m)
Velocidad de impacto: 2.22222222 m/s (8.000000 km/h)
Velocidad objetivo: 2.22222222 m/s (tolerancia 0.0001 m/s)
```

Las cifras finales pueden variar ligeramente según el comportamiento numérico de Runge-Kutta y el intervalo encontrado por la bisección.

---

## Resumen del proceso completo

```text
1. El usuario introduce masa, equipamiento y altura.
2. El programa calcula el peso total.
3. Se define una velocidad objetivo de 8 km/h.
4. Se calcula un intervalo inicial de valores beta.
5. beta = 0 produce una caída rápida.
6. Un beta grande produce una caída lenta.
7. La bisección prueba valores entre ambos límites.
8. Cada prueba simula la caída con Runge-Kutta.
9. Si se supera la altura, se interpola la velocidad exacta.
10. El intervalo se reduce hasta alcanzar la tolerancia.
11. El programa muestra el beta encontrado y la velocidad de impacto.
```
