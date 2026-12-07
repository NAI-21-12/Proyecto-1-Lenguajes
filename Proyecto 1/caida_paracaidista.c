#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct {
    double velocidad;
    double posicion;
} Estado;

static bool leer_valor(const char *mensaje, const char *error, double *valor)
{
    printf("%s", mensaje);
    if (scanf("%lf", valor) == 1) {
        return true;
    }
    fprintf(stderr, "%s\n", error);
    return false;
}

static bool leer_datos(double *masa, double *equipamiento, double *altura)
{
    return leer_valor("Masa del paracaidista (kg): ",
                      "Entrada no valida para la masa del paracaidista.",
                      masa) &&
           leer_valor("Masa de la impedimenta/equipamiento (kg): ",
                      "Entrada no valida para la masa del equipamiento.",
                      equipamiento) &&
           leer_valor("Altura de salto (m): ",
                      "Entrada no valida para la altura.", altura);
}

static bool datos_validos(double masa, double equipamiento, double altura)
{
    return isfinite(masa) && masa > 0.0 &&
           isfinite(equipamiento) && equipamiento >= 0.0 &&
           isfinite(altura) && altura > 0.0;
}

static double calcular_aceleracion(double velocidad, double beta,
                                   double peso, double gravedad)
{
    return gravedad - (beta * gravedad / peso) * velocidad;
}

static bool parametros_validos(double beta, double peso, double altura,
                               double paso, double gravedad)
{
    return isfinite(beta) && beta >= 0.0 &&
           isfinite(peso) && peso > 0.0 &&
           isfinite(altura) && altura > 0.0 &&
           isfinite(paso) && paso > 0.0 &&
           isfinite(gravedad) && gravedad > 0.0;
}

static Estado avanzar_estado(Estado estado, double beta, double peso,
                             double paso, double gravedad)
{
    const double k1v = calcular_aceleracion(estado.velocidad, beta, peso,
                                            gravedad);
    const double k1x = estado.velocidad;
    const double k2v = calcular_aceleracion(estado.velocidad + 0.5 * paso * k1v,
                                            beta, peso, gravedad);
    const double k2x = estado.velocidad + 0.5 * paso * k1v;
    const double k3v = calcular_aceleracion(estado.velocidad + 0.5 * paso * k2v,
                                            beta, peso, gravedad);
    const double k3x = estado.velocidad + 0.5 * paso * k2v;
    const double k4v = calcular_aceleracion(estado.velocidad + paso * k3v,
                                            beta, peso, gravedad);
    const double k4x = estado.velocidad + paso * k3v;
    Estado siguiente = {
        estado.velocidad + (paso / 6.0) * (k1v + 2.0 * k2v + 2.0 * k3v + k4v),
        estado.posicion + (paso / 6.0) * (k1x + 2.0 * k2x + 2.0 * k3x + k4x)
    };

    return siguiente;
}

static double interpolar_velocidad(Estado actual, Estado siguiente,
                                   double altura)
{
    const double fraccion =
        (altura - actual.posicion) / (siguiente.posicion - actual.posicion);
    return actual.velocidad +
           fraccion * (siguiente.velocidad - actual.velocidad);
}

static bool simular_caida(double beta, double peso, double altura,
                          double paso, double gravedad, double *impacto)
{
    const size_t max_pasos = 10000000u;
    Estado estado = {0.0, 0.0};
    size_t pasos;

    if (impacto == NULL ||
        !parametros_validos(beta, peso, altura, paso, gravedad)) {
        return false;
    }

    for (pasos = 0; pasos < max_pasos; ++pasos) {
        const Estado siguiente =
            avanzar_estado(estado, beta, peso, paso, gravedad);

        if (!isfinite(siguiente.velocidad) || !isfinite(siguiente.posicion) ||
            siguiente.posicion <= estado.posicion) {
            return false;
        }
        if (siguiente.posicion >= altura) {
            *impacto = interpolar_velocidad(estado, siguiente, altura);
            return isfinite(*impacto);
        }
        estado = siguiente;
    }

    return false;
}

static bool preparar_intervalo_beta(double peso, double altura, double objetivo,
                                    double paso, double gravedad,
                                    double *bajo, double *alto)
{
    double velocidad_baja;
    double velocidad_alta;

    *bajo = 0.0;
    *alto = 2.0 * peso / objetivo;
    return isfinite(*alto) &&
           simular_caida(*bajo, peso, altura, paso, gravedad, &velocidad_baja) &&
           simular_caida(*alto, peso, altura, paso, gravedad, &velocidad_alta) &&
           velocidad_baja >= objetivo && velocidad_alta <= objetivo;
}

static bool refinar_beta(double peso, double altura, double objetivo,
                         double tolerancia, double paso, double gravedad,
                         double bajo, double alto, double *beta, double *impacto)
{
    int iteracion;

    for (iteracion = 0; iteracion < 100; ++iteracion) {
        const double medio = bajo + (alto - bajo) / 2.0;
        double velocidad;

        if (!simular_caida(medio, peso, altura, paso, gravedad, &velocidad)) {
            return false;
        }
        if (fabs(velocidad - objetivo) <= tolerancia) {
            *beta = medio;
            *impacto = velocidad;
            return true;
        }
        if (velocidad > objetivo) {
            bajo = medio;
        } else {
            alto = medio;
        }
    }

    return false;
}

static bool encontrar_beta(double peso, double altura, double objetivo,
                           double tolerancia, double gravedad, double paso,
                           double *beta, double *impacto)
{
    double bajo;
    double alto;

    if (beta == NULL || impacto == NULL || !isfinite(objetivo) ||
        objetivo <= 0.0 || !isfinite(tolerancia) || tolerancia <= 0.0 ||
        !preparar_intervalo_beta(peso, altura, objetivo, paso, gravedad,
                                 &bajo, &alto)) {
        return false;
    }
    return refinar_beta(peso, altura, objetivo, tolerancia, paso, gravedad,
                        bajo, alto, beta, impacto);
}

static void mostrar_resultados(double peso, double beta, double impacto,
                               double objetivo, double tolerancia)
{
    printf("\nPeso total W: %.6f N\n", peso);
    printf("Beta: %.10f kg/s (equivalente a N*s/m)\n", beta);
    printf("Velocidad de impacto: %.8f m/s (%.6f km/h)\n",
           impacto, impacto * 3.6);
    printf("Velocidad objetivo: %.8f m/s (tolerancia %.4f m/s)\n",
           objetivo, tolerancia);
}

int main(void)
{
    const double gravedad = 9.81;
    const double paso = 0.01;
    const double objetivo = 8.0 * 1000.0 / 3600.0;
    const double tolerancia = 0.0001;
    double masa, equipamiento, altura, peso, beta, impacto;

    if (!leer_datos(&masa, &equipamiento, &altura)) {
        return EXIT_FAILURE;
    }
    if (!datos_validos(masa, equipamiento, altura)) {
        fprintf(stderr, "Las masas y la altura deben ser positivas "
                        "(el equipamiento puede ser cero).\n");
        return EXIT_FAILURE;
    }

    peso = (masa + equipamiento) * gravedad;
    if (!isfinite(peso) ||
        !encontrar_beta(peso, altura, objetivo, tolerancia, gravedad, paso,
                        &beta, &impacto)) {
        fprintf(stderr, "No se pudo encontrar beta: revise los datos "
                        "o los limites de simulacion.\n");
        return EXIT_FAILURE;
    }

    mostrar_resultados(peso, beta, impacto, objetivo, tolerancia);
    return EXIT_SUCCESS;
}
