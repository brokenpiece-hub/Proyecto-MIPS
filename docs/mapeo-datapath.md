# Mapeo al camino de datos (datapath)

Programa: **Monitor de sensores de temperatura** — `mars/temperaturas.asm`
Arquitectura: **MIPS 32 bits, ciclo único** (modelo Patterson & Hennessy, el que
usa MARS en `Settings > Datapath`).

Este documento responde a la pregunta de la rubrica: *para cada instruccion del
programa, que componente del procesador interviene y por que camino viaja el
dato*.

---

## 1. El camino de datos en una imagen

```
 PC ──► Instruction Memory ──► IR (instruccion)
                                  │
          ┌───────────────────────┼───────────────────────┐
          ▼                       ▼                       ▼
     Control Unit           Register File            Sign-extend
     (decodifica)          (lee rs, rt / escribe rd)   (inmediato)
          │                       │   ▲                   │
          │                       ▼   │                   ▼
          └──────────────►        ALU  ◄──────── MUX (ALUSrc)
                                  │
                                  ▼
                            Data Memory
                                  │
                                  ▼
                    MUX (MemtoReg) ──► Register File (escritura)
                                  │
                                  ▼
                        MUX (PCSrc) ──► PC (siguiente instruccion)
```

- **PC**: registro que guarda la direccion de la instruccion actual.
- **Instruction Memory**: entrega la instruccion (no se escribe en ejecucion).
- **Control Unit**: mira el opcode y genera las senales (`RegWrite`, `MemRead`,
  `MemWrite`, `Branch`, `Jump`, `ALUSrc`, ...).
- **Register File**: 32 registros; 2 puertos de lectura y 1 de escritura.
- **ALU**: sumas, restas, comparaciones y desplazamientos.
- **Data Memory**: arreglo `temperaturas[]`, variables globales y el stack.
- **MUX**: seleccionan el camino segun la instruccion.

---

## 2. Tabla principal: instruccion → componentes → ruta

Las instrucciones se agrupan porque las que son del mismo tipo recorren el mismo
camino. La columna "Donde aparece" indica el lugar del `.asm`.

| # | Instruccion (ejemplo real) | Tipo | Componentes que actuan | Ruta de datos / senales |
|---|---|---|---|---|
| 1 | `la $a0, msg_pedir`<br>`li $v0, 4`<br>`move $s2, $v0` | Pseudo-instruccion | PC, Instruction Memory, Control, Register File, ALU | MARS las expande: `la` → `lui` + `ori`; `li` → `addi`; `move` → `addu`. Carga una constante en un registro: ALU calcula y `RegWrite=1` escribe el resultado. |
| 2 | `addi $s0, $zero, 0`<br>`addi $s0, $s0, 1` | I (aritmetica) | Register File, ALU | Lee `rs` (`$zero` o `$s0`), el inmediato se extiende de signo, `ALUSrc=1`, la ALU suma, `RegWrite=1` escribe en `rt`. Se usa para `i = 0` y `i++`. |
| 3 | `sll $t1, $s0, 2` | R (desplazamiento) | Register File, ALU | Lee `$s0` (indice `i`), la ALU desplaza 2 bits a la izquierda → `i * 4` (offset en bytes), `RegWrite=1` escribe `$t1`. Es la multiplicacion por 4 sin usar multiplicador. |
| 4 | `add $t2, $t2, $t1`<br>`add $s1, $s1, $t2` | R (aritmetica) | Register File, ALU | Lee dos registros, `ALUSrc=0`, la ALU suma, `RegWrite=1`. Se usa para la direccion `base + offset` y para acumular `sumaTemperaturas`. |
| 5 | `lw $t2, 0($t1)`<br>`lw $a0, 0($t0)` | I (carga) | PC, Instruction Memory, Control, Register File, ALU, Data Memory | Lee la base (`$t1` o `$t0`), `ALUSrc=1` y la ALU calcula la direccion efectiva `base + 0`. `MemRead=1` lee Data Memory, `MemtoReg=1` y `RegWrite=1` guardan el dato en `rt`. |
| 6 | `sw $v0, 0($t2)`<br>`sw $t5, 0($t4)` | I (almacenamiento) | Register File, ALU, Data Memory | Lee la base y el dato, la ALU calcula `base + 0`, `MemWrite=1` escribe en Data Memory. **No** escribe en el Register File (`RegWrite=0`). Aqui se guardan `temperaturas[i]` y los contadores globales. |
| 7 | `slt $t0, $s0, $s1`<br>`slti $t3, $t2, 28` | R / I (comparacion) | Register File, ALU | La ALU resta y activa la salida "menor que" (comparacion **con signo**), el resultado (0 o 1) se escribe en `rd`/`rt`. Genera la condicion del `for` y del `if (temp >= 28)`. |
| 8 | `beq $t0, $zero, fin_lectura`<br>`bne $t3, $zero, rama_else` | I (salto condicional) | Register File, ALU, Control, sumador de branch, MUX del PC | Lee los dos registros, la ALU los resta. Si `beq`: salta cuando `Zero=1`; si `bne`: cuando `Zero=0`. El sumador calcula `PC+4 + (offset<<2)` y el MUX del PC elige entre `PC+4` y el destino. |
| 9 | `j loop_lectura`<br>`j fin_if` | J (salto) | Control, MUX del PC, PC | `Jump=1`, el MUX del PC toma los 26 bits de la instruccion, los desplaza 2 y los concatena con los 4 bits altos de `PC+4`. No toca registros ni memoria de datos. |
| 10 | `jal analizarclima` | J (llamada) | PC, Instruction Memory, Control, Register File, MUX del PC | Igual que `j`, pero ademas `RegWrite=1` escribe **`$ra = PC+4`** en el Register File. Es la direccion de retorno que luego se guarda en el stack. |
| 11 | `jr $ra` | R (retorno) | Register File, MUX del PC, PC | Lee `$ra` y lo pone como proximo PC (`PCSrc` viene del registro). No escribe nada. |
| 12 | `div $s1, $s2`<br>`mflo $v0` | R (division) | ALU, registros **HI/LO**, Register File | `div` divide `$s1` por `$s2`: el cociente queda en **LO** y el resto en **HI**. `mflo` copia LO a `$v0` con `RegWrite=1`. Asi se obtiene el promedio entero. |
| 13 | `syscall` | Excepcion / E/S | Registros `$v0` y `$a0`, manejador de MARS | No recorre el datapath clasico: la instruccion genera una excepcion y el simulador ejecuta el servicio. `$v0` indica que hacer (1 = imprimir entero, 4 = imprimir string, 5 = leer entero, 10 = terminar) y `$a0` lleva el argumento. |

---

## 3. Senales de control por instruccion

Esta tabla es la que suele preguntar el profesor: con el opcode, que senales se
activan.

| Instruccion | RegDst | ALUSrc | MemtoReg | RegWrite | MemRead | MemWrite | Branch | Jump | ALUOp |
|---|---|---|---|---|---|---|---|---|---|
| R-type (`add`, `slt`, `jr`) | 1 | 0 | 0 | 1* | 0 | 0 | 0 | 0 | 10 |
| `sll` | 1 | 0 | 0 | 1 | 0 | 0 | 0 | 0 | 10 |
| `addi`, `slti` | 0 | 1 | 0 | 1 | 0 | 0 | 0 | 0 | 00 |
| `lw` | 0 | 1 | 1 | 1 | 1 | 0 | 0 | 0 | 00 |
| `sw` | X | 1 | X | 0 | 0 | 1 | 0 | 0 | 00 |
| `beq` | X | 0 | X | 0 | 0 | 0 | 1 | 0 | 01 |
| `bne` | X | 0 | X | 0 | 0 | 0 | 1** | 0 | 01 |
| `j` | X | X | X | 0 | 0 | 0 | 0 | 1 | X |
| `jal` | X | X | X | 1 | 0 | 0 | 0 | 1 | X |
| `jr` | X | X | X | 0 | 0 | 0 | 0 | 0*** | X |

- `X` = no importa (valor indiferente).
- `*` en `jr` no se escribe registro: `RegWrite=0`.
- `**` en `bne` se usa la senal `Zero` negada (salta cuando la resta **no** da 0).
- `***` `jr` usa otro MUX de PC que toma la direccion desde el Register File.
- `ALUOp` es la senal gruesa de la Control Unit: `00` = sumar (para `lw`/`sw`/`addi`),
  `01` = restar (para comparar en `beq`/`bne`), `10` = mirar el campo `funct` de la
  instruccion (para las R-type).

---

## 4. Las tres rutas que hay que saber explicar de memoria

### 4.1 `lw $t2, 0($t1)` — leer `temperaturas[i]`

1. El **PC** entrega la direccion a **Instruction Memory**.
2. La instruccion llega a la **Control Unit**, que activa `MemRead`, `MemtoReg=1`,
   `ALUSrc=1`, `RegWrite=1`.
3. El **Register File** entrega `$t1` (direccion de `temperaturas[i]`).
4. La **ALU** suma `$t1 + 0` → direccion efectiva.
5. **Data Memory** entrega el valor guardado en esa direccion.
6. El MUX `MemtoReg` lo manda al **Register File**, que lo escribe en `$t2`.
7. El PC pasa a `PC+4`.

### 4.2 `beq` / `bne` — decidir si se sale del ciclo

1. **Register File** entrega los dos registros comparados.
2. La **ALU** los resta; si son iguales, `Zero = 1`.
3. La **Control Unit** activa `Branch=1` (para `beq`) o la variante negada (para `bne`).
4. La compuerta AND combina `Branch` con `Zero` (o `~Zero`).
5. El **sumador de branch** calcula `PC+4 + (offset<<2)`.
6. El **MUX del PC** elige `PC+4` si no se salta, o la direccion calculada si se salta.

### 4.3 `jal` / `jr` — llamar y volver de `analizarclima`

- **`jal`**: la Control Unit activa `Jump=1`; el MUX del PC salta a la funcion y,
  en paralelo, `RegWrite=1` guarda `PC+4` en **`$ra`**.
- **Dentro de la funcion**, `sw $ra, 0($sp)` copia `$ra` a **Data Memory** (stack),
  porque `$ra` es un solo registro y podria perderse con otra llamada.
- **`jr $ra`**: el Register File entrega `$ra` y el MUX del PC lo usa como
  siguiente direccion. El `lw $ra, 0($sp)` previo restaura el valor.

---

## 5. El stack de `analizarclima`

`addi $sp, $sp, -16` reserva 16 bytes (4 palabras) al inicio de la funcion:

```
 direccion mayor
   ┌──────────────┐
   │  $sp + 12    │  $s2 = 6            (limite del ciclo)
   ├──────────────┤
   │  $sp + 8     │  $s1 = suma         (sumaTemperaturas)
   ├──────────────┤
   │  $sp + 4     │  $s0 = i            (indice)
   ├──────────────┤
   │  $sp + 0     │  $ra                (direccion de retorno)  ◄── $sp
   └──────────────┘
 direccion menor
```

- El stack **crece hacia abajo**: por eso el frame se reserva con `-16` y se
  libera con `+16`.
- Se guardan `$s0`, `$s1` y `$s2` porque son **registros "salvados"**: la funcion
  que los usa debe devolverlos como los recibio (convencion de llamadas).
- `$ra` se guarda aunque `analizarclima` no llame a otra funcion: deja la funcion
  preparada para crecer y demuestra el uso correcto del stack (punto evaluado).
- Los valores temporales (`$t0`–`$t5`, `$a0`, `$v0`) **no** se guardan: la
  convencion dice que el que llama no puede confiar en ellos.

---

## 6. Como mostrarlo en MARS (para la demo)

| Que mostrar | Donde |
|---|---|
| Instrucciones expandidas (`la`, `li`, `move`) | `Settings > Show pseudo-instructions` o el panel *Text Segment* |
| Registros cambiando | Panel **Registers** (columna derecha) |
| Arreglo `temperaturas[]` y contadores | Panel **Data Segment**, direccion `0x10010000` (`temperaturas`), `0x10010018` (`alertasCalor`) |
| Stack | Data Segment en `0x7fffeff0` aprox., o el panel que muestra `$sp` |
| Cociente y resto de `div` | Registros **HI** y **LO** |
| Salto condicional | Breakpoint en `beq`/`bne` y observar `Zero` en la ALU |

Secuencia sugerida: `F3` (Assemble) → breakpoint en `analizarclima` → `F5` (Go) →
entrar paso a paso con `F7`/`F8` → mostrar `$a0`, `$sp`, `$ra` y el stack → seguir
hasta `div` y mostrar `LO`.

---

## 7. Resumen de una linea por instruccion (chuleta)

| Instruccion | Idea para decir en voz alta |
|---|---|
| `addi` | "La ALU suma el inmediato y el resultado vuelve al registro." |
| `sll` | "Desplazar 2 bits equivale a multiplicar por 4: calculo el offset del arreglo." |
| `add` | "Sumo base + offset para obtener la direccion, o acumulo la temperatura." |
| `lw` | "ALU calcula la direccion, Data Memory entrega el dato y se escribe en el registro." |
| `sw` | "ALU calcula la direccion y Data Memory guarda el dato; no se escribe registro." |
| `slt`/`slti` | "La ALU compara con signo y deja 0 o 1." |
| `beq`/`bne` | "La ALU resta; la senal Zero, combinada con Branch, decide el MUX del PC." |
| `j` | "El PC salta directo usando los 26 bits de la instruccion." |
| `jal` | "Salta a la funcion y guarda PC+4 en $ra." |
| `jr` | "El PC toma el valor de $ra: vuelvo a main." |
| `div`/`mflo` | "El cociente queda en LO y lo copio a $v0." |
| `syscall` | "MARS intercepta la instruccion y hace la entrada/salida." |
