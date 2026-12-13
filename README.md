# Proyecto MIPS - Monitor de sensores de temperatura

Laboratorio de **Arquitectura de Computadores**: un mismo algoritmo implementado en
**C** como referencia de alto nivel y en **assembler MIPS de 32 bits** para el
simulador **MARS**.

## Descripción

El programa simula el monitoreo de un sensor de temperatura que registra **6
mediciones diarias** en grados Celsius. La funcion `analizarclima` recorre las 6
mediciones, las suma, cuenta cuantas estuvieron en **alerta de calor** (>= 28 C)
y cuantas fueron **normales** (< 28 C), y devuelve el **promedio entero** de
temperatura.

El promedio usa division entera, por lo que se descarta la parte decimal, igual
que `suma / 6` en C y que la instruccion `div` de MIPS.

## Estructura del repositorio

```
monitor.c                 Implementacion de referencia en C
mars/temperaturas.asm     Implementacion en assembler MIPS
mars/MARS.bat             Lanzador de MARS (Windows)
.vscode/                  Configuracion de compilacion y depuracion en VS Code
```

## Requisitos

- **GCC** (MinGW-w64) para compilar el C.
- **Java 8 o superior** (probado con JDK 21) para ejecutar MARS.
- **MARS 4.5**: descargar `Mars4_5.jar` desde
  <https://dpetersanderson.github.io/download.html> y guardarlo como
  `mars/MARS4_5.jar`.

## Ejecucion en C

```powershell
gcc -Wall -Wextra -g monitor.c -o monitor.exe
.\monitor.exe
```

En VS Code se puede compilar con `Ctrl + Shift + B` o depurar con `F5`.

## Ejecucion en MARS

1. Abrir `mars/MARS.bat` (o MARS directamente).
2. `File > Open` y seleccionar `mars/temperaturas.asm`.
3. `Run > Assemble` (`F3`) y `Run > Go` (`F5`).
4. Ingresar las 6 temperaturas, una por linea.

Tambien se puede simular por consola (una temperatura por linea):

```powershell
java -jar mars/MARS4_5.jar nc mars/temperaturas.asm
```

> Nota: si se pasa el archivo `.asm` como argumento, MARS lo simula en modo
> consola en vez de abrir la interfaz grafica. Para la interfaz, abrir MARS y
> cargar el archivo con `File > Open`.

## Casos de prueba

| Caso | Entrada | Promedio | Alertas | Normales |
|---|---|---|---|---|
| Mixto | 25 27 28 30 20 26 | 26 | 2 | 4 |
| Todo normal | 20 21 22 23 24 25 | 22 | 0 | 6 |
| Todo alerta | 28 29 30 31 32 33 | 30 | 6 | 0 |
| Borde (28 exacto) | 27 27 27 27 27 28 | 27 | 1 | 5 |
| Temperaturas negativas | -5 0 28 30 10 20 | 13 | 2 | 4 |
| Truncamiento | 10 10 10 10 10 21 | 11 | 0 | 6 |

Ambas implementaciones entregan los mismos resultados en todos los casos.

## Mapeo con la arquitectura

| Instruccion | Componentes involucrados |
|---|---|
| `sll`, `add`, `addi` | Register File, ALU |
| `lw`, `sw` | ALU (direccion), Data Memory, Register File |
| `slt`, `slti`, `beq`, `bne` | ALU, Control Unit, PC |
| `jal`, `jr` | PC, Register File (`$ra`), stack en Data Memory |
| `div`, `mflo` | ALU, registros HI/LO |
| `syscall` | Registros `$v0`/`$a0`, entrada/salida del simulador |

El detalle completo (componentes, rutas y senales de control) esta en
[`docs/mapeo-datapath.md`](docs/mapeo-datapath.md).

## Integrantes

- Bastian Gonzalez
- Alonso Santibañez
