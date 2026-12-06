#include <stdio.h>

/* Contadores globales: cuentan mediciones del dia, no dias. */
int alertasCalor = 0;
int medicionesNormales = 0;

int analizarclima(int temperaturas[]) {
    int sumaTemperaturas = 0;

    for (int i = 0; i < 6; i++) {
        sumaTemperaturas += temperaturas[i];

        if (temperaturas[i] >= 28) {
            alertasCalor++;
        } else {
            medicionesNormales++;
        }
    }

    /* Division entera: se descarta la parte decimal, igual que en MIPS. */
    return sumaTemperaturas / 6;
}

int main() {
    int temperaturas[6] = {0};
    int promedioTemperatura = 0;

    for (int i = 0; i < 6; i++) {
        printf("Ingrese la medicion %d de 6: ", i + 1);
        scanf("%d", &temperaturas[i]);
    }

    promedioTemperatura = analizarclima(temperaturas);

    printf("Temperatura promedio = %d\n", promedioTemperatura);
    printf("Mediciones con alerta de calor (>= 28 C): %d\n", alertasCalor);
    printf("Mediciones normales (< 28 C): %d\n", medicionesNormales);

    return 0;
}
