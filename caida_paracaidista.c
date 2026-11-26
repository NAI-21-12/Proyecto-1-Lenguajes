#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

/* Aceleracion del modelo: dv/dt = g - (beta*g/W)*v. */
static double calcular_aceleracion(double v, double beta, double W, double g)
{
    return g - (beta * g / W) * v;
}

/*
 * Integra simultaneamente velocidad y posicion con RK4.
 * El paso que cruza la altura se interpola linealmente para estimar
 * la velocidad justo en el impacto.
 */
static bool simular_caida(double beta, double W, double altura_salto,
                          double h, double g, double *velocidad_impacto)
{
    const size_t max_pasos = 10000000u;
    double v = 0.0;
    double x = 0.0;
    size_t pasos;

    if (velocidad_impacto == NULL || !isfinite(beta) || beta < 0.0 ||
        !isfinite(W) || W <= 0.0 || !isfinite(altura_salto) ||
        altura_salto <= 0.0 || !isfinite(h) || h <= 0.0 ||
        !isfinite(g) || g <= 0.0) {
        return false;
    }

    for (pasos = 0; pasos < max_pasos; ++pasos) {
        const double k1v = calcular_aceleracion(v, beta, W, g);
        const double k1x = v;
        const double k2v = calcular_aceleracion(v + 0.5 * h * k1v,
                                                 beta, W, g);
        const double k2x = v + 0.5 * h * k1v;
        const double k3v = calcular_aceleracion(v + 0.5 * h * k2v,
                                                 beta, W, g);
        const double k3x = v + 0.5 * h * k2v;
        const double k4v = calcular_aceleracion(v + h * k3v, beta, W, g);
        const double k4x = v + h * k3v;
        const double v_siguiente =
            v + (h / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v);
        const double x_siguiente =
            x + (h / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x);

        if (!isfinite(v_siguiente) || !isfinite(x_siguiente) ||
            x_siguiente <= x) {
            return false;
        }

        if (x_siguiente >= altura_salto) {
            const double fraccion = (altura_salto - x) / (x_siguiente - x);
            *velocidad_impacto = v + fraccion * (v_siguiente - v);
            return isfinite(*velocidad_impacto);
        }

        v = v_siguiente;
        x = x_siguiente;
    }

    return false;
}

/* Busca beta entre dos valores que encierran la velocidad objetivo. */
static bool encontrar_beta(double W, double altura_salto, double v_objetivo,
                           double tolerancia, double g, double h,
                           double *beta_encontrado,
                           double *velocidad_verificada)
{
    double beta_bajo = 0.0;
    double beta_alto;
    double v_baja;
    double v_alta;
    int iteracion;

    if (beta_encontrado == NULL || velocidad_verificada == NULL ||
        !isfinite(v_objetivo) || v_objetivo <= 0.0 ||
        !isfinite(tolerancia) || tolerancia <= 0.0) {
        return false;
    }

    beta_alto = 2.0 * W / v_objetivo;
    if (!isfinite(beta_alto) ||
        !simular_caida(beta_bajo, W, altura_salto, h, g, &v_baja) ||
        !simular_caida(beta_alto, W, altura_salto, h, g, &v_alta) ||
        v_baja < v_objetivo || v_alta > v_objetivo) {
        return false;
    }

    for (iteracion = 0; iteracion < 100; ++iteracion) {
        const double beta_medio = beta_bajo + (beta_alto - beta_bajo) / 2.0;
        double v_medio;

        if (!simular_caida(beta_medio, W, altura_salto, h, g, &v_medio)) {
            return false;
        }
        if (fabs(v_medio - v_objetivo) <= tolerancia) {
            *beta_encontrado = beta_medio;
            *velocidad_verificada = v_medio;
            return true;
        }

        if (v_medio > v_objetivo) {
            beta_bajo = beta_medio;
        } else {
            beta_alto = beta_medio;
        }
    }

    return false;
}

int main(void)
{
    const double g = 9.81;
    const double h = 0.01;
    const double v_objetivo = 8.0 * 1000.0 / 3600.0;
    const double tolerancia = 0.0001;
    double masa_paracaidista;
    double masa_equipamiento;
    double altura_salto;
    double W;
    double beta;
    double velocidad_impacto;

    printf("Masa del paracaidista (kg): ");
    if (scanf("%lf", &masa_paracaidista) != 1) {
        fprintf(stderr, "Entrada no valida para la masa del paracaidista.\n");
        return EXIT_FAILURE;
    }
    printf("Masa de la impedimenta/equipamiento (kg): ");
    if (scanf("%lf", &masa_equipamiento) != 1) {
        fprintf(stderr, "Entrada no valida para la masa del equipamiento.\n");
        return EXIT_FAILURE;
    }
    printf("Altura de salto (m): ");
    if (scanf("%lf", &altura_salto) != 1) {
        fprintf(stderr, "Entrada no valida para la altura.\n");
        return EXIT_FAILURE;
    }

    if (!isfinite(masa_paracaidista) || masa_paracaidista <= 0.0 ||
        !isfinite(masa_equipamiento) || masa_equipamiento < 0.0 ||
        !isfinite(altura_salto) || altura_salto <= 0.0) {
        fprintf(stderr, "Las masas y la altura deben ser positivas "
                        "(el equipamiento puede ser cero).\n");
        return EXIT_FAILURE;
    }

    W = (masa_paracaidista + masa_equipamiento) * g;
    if (!isfinite(W) ||
        !encontrar_beta(W, altura_salto, v_objetivo, tolerancia, g, h,
                        &beta, &velocidad_impacto)) {
        fprintf(stderr, "No se pudo encontrar beta: revise los datos "
                        "o los limites de simulacion.\n");
        return EXIT_FAILURE;
    }

    printf("\nPeso total W: %.6f N\n", W);
    printf("Beta: %.10f kg/s (equivalente a N*s/m)\n", beta);
    printf("Velocidad de impacto: %.8f m/s (%.6f km/h)\n",
           velocidad_impacto, velocidad_impacto * 3.6);
    printf("Velocidad objetivo: %.8f m/s (tolerancia %.4f m/s)\n",
           v_objetivo, tolerancia);
    return EXIT_SUCCESS;
}
