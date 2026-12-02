#include <stdio.h>
int alertascalor = 0;
int diasnormales = 0;

int analizarclima(int temperaturas[]){
int totaltemperatura = 0;
for (int i = 0;i < 6; i++){
totaltemperatura += temperaturas[i];
if (temperaturas[i] >= 28){
alertascalor++;}else{ diasnormales++; }}
return totaltemperatura / 6;
}

int main()
{
int temperaturas[6] = {0};
int promediotemperatura = 0;
for (int i = 0;i < 6; i++){
printf("Ingresar las 6 temperaturas registradas en el dia: ");
scanf("%d", &temperaturas[i]);}
promediotemperatura = analizarclima(temperaturas);
printf("Temperatura promedio = %d\n", promediotemperatura);
printf("Dias alerta de calor: %d\n", alertascalor);
printf("Dias normales: %d\n",diasnormales);
    return 0;
}