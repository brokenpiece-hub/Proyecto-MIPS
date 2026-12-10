# ==============================================================================
# Arquitectura de Computadores - Laboratorio MIPS
# Programa: Monitor de sensores de temperatura
# Equivalente en C: monitor.c
#
# Entrada : 6 temperaturas (una por linea)
# Salida  : promedio entero, mediciones con alerta (>= 28) y normales (< 28)
#
# Ejecutar en MARS: Run > Assemble (F3), luego Run > Go (F5)
# ==============================================================================

.data
    # 1. Declaraciones en memoria estatica
    temperaturas:       .space 24       # Arreglo de 6 enteros (6 * 4 bytes = 24 bytes)
    alertasCalor:       .word 0         # int alertasCalor = 0
    medicionesNormales: .word 0         # int medicionesNormales = 0

    # Textos para consola
    msg_pedir:      .asciiz "Ingrese la medicion "
    msg_de:         .asciiz " de 6: "
    msg_prom:       .asciiz "\nTemperatura promedio = "
    msg_alerta:     .asciiz "\nMediciones con alerta de calor (>= 28 C): "
    msg_normal:     .asciiz "\nMediciones normales (< 28 C): "

.text
.globl main

main:
    # Inicializacion de variables del ciclo de lectura
    addi $s0, $zero, 0                  # i = 0
    addi $s1, $zero, 6                  # limite = 6

loop_lectura:
    slt  $t0, $s0, $s1                  # $t0 = 1 si (i < 6), sino 0
    beq  $t0, $zero, fin_lectura        # Si i >= 6, salir del ciclo

    # printf("Ingrese la medicion ")
    la   $a0, msg_pedir
    li   $v0, 4
    syscall

    # printf("%d", i + 1)
    addi $a0, $s0, 1
    li   $v0, 1
    syscall

    # printf(" de 6: ")
    la   $a0, msg_de
    li   $v0, 4
    syscall

    # scanf("%d", &temperaturas[i])
    li   $v0, 5                         # Codigo syscall 5: leer entero
    syscall                             # El entero leido queda en $v0

    # Calcular direccion temperaturas[i] y guardar
    sll  $t1, $s0, 2                    # $t1 = i * 4 (desplazamiento en bytes)
    la   $t2, temperaturas              # $t2 = direccion base del arreglo
    add  $t2, $t2, $t1                  # $t2 = direccion de temperaturas[i]
    sw   $v0, 0($t2)                    # temperaturas[i] = valor leido

    addi $s0, $s0, 1                    # i++
    j    loop_lectura

fin_lectura:
    # promediotemperatura = analizarclima(temperaturas)
    la   $a0, temperaturas              # Argumento $a0 = direccion base de temperaturas[]
    jal  analizarclima                  # Llama a la funcion y guarda retorno en $ra
    move $s2, $v0                       # $s2 = promediotemperatura (retorno en $v0)

    # Imprimir temperatura promedio
    la   $a0, msg_prom
    li   $v0, 4
    syscall
    move $a0, $s2
    li   $v0, 1
    syscall

    # Imprimir mediciones con alerta de calor
    la   $a0, msg_alerta
    li   $v0, 4
    syscall
    la   $t0, alertasCalor              # $t0 = direccion de la variable global
    lw   $a0, 0($t0)                    # Carga el valor desde RAM
    li   $v0, 1
    syscall

    # Imprimir mediciones normales
    la   $a0, msg_normal
    li   $v0, 4
    syscall
    la   $t0, medicionesNormales        # $t0 = direccion de la variable global
    lw   $a0, 0($t0)                    # Carga el valor desde RAM
    li   $v0, 1
    syscall

    # Fin del programa (return 0)
    li   $v0, 10
    syscall

# ==============================================================================
# FUNCION: int analizarclima(int temperaturas[])
# Argumento: $a0 = direccion base del arreglo temperaturas
# Retorno:   $v0 = sumaTemperaturas / 6
#
# Convencion de llamadas: guarda $ra y los registros $s que usa.
# ==============================================================================
analizarclima:
    # Reservar espacio en el stack y guardar registros
    addi $sp, $sp, -16
    sw   $ra, 0($sp)                    # Guardamos $ra (direccion de retorno)
    sw   $s0, 4($sp)                    # Guardamos $s0 (indice i)
    sw   $s1, 8($sp)                    # Guardamos $s1 (sumaTemperaturas)
    sw   $s2, 12($sp)                   # Guardamos $s2 (limite 6)

    addi $s0, $zero, 0                  # i = 0
    addi $s1, $zero, 0                  # sumaTemperaturas = 0
    addi $s2, $zero, 6                  # limite = 6

loop_analisis:
    slt  $t0, $s0, $s2                  # $t0 = 1 si (i < 6)
    beq  $t0, $zero, fin_analisis       # Si i >= 6, terminar ciclo

    # Leer temperaturas[i] desde memoria
    sll  $t1, $s0, 2                    # $t1 = i * 4
    add  $t1, $a0, $t1                  # $t1 = direccion de temperaturas[i]
    lw   $t2, 0($t1)                    # $t2 = temperaturas[i]

    # sumaTemperaturas += temperaturas[i]
    add  $s1, $s1, $t2

    # Seleccion: if (temperaturas[i] >= 28)
    slti $t3, $t2, 28                   # $t3 = 1 si (temperaturas[i] < 28)
    bne  $t3, $zero, rama_else          # Si es < 28, saltar al else

rama_if:
    la   $t4, alertasCalor              # $t4 = direccion de alertasCalor
    lw   $t5, 0($t4)                    # Cargar alertasCalor de memoria
    addi $t5, $t5, 1                    # alertasCalor++
    sw   $t5, 0($t4)                    # Guardar en memoria
    j    fin_if

rama_else:
    la   $t4, medicionesNormales        # $t4 = direccion de medicionesNormales
    lw   $t5, 0($t4)                    # Cargar medicionesNormales de memoria
    addi $t5, $t5, 1                    # medicionesNormales++
    sw   $t5, 0($t4)                    # Guardar en memoria

fin_if:
    addi $s0, $s0, 1                    # i++
    j    loop_analisis

fin_analisis:
    # return sumaTemperaturas / 6
    div  $s1, $s2                       # Divide $s1 / $s2 (cociente en LO)
    mflo $v0                            # Mueve el cociente entero al registro de retorno

    # Restaurar registros desde el stack
    lw   $ra, 0($sp)
    lw   $s0, 4($sp)
    lw   $s1, 8($sp)
    lw   $s2, 12($sp)
    addi $sp, $sp, 16

    jr   $ra                            # Retornar a main
