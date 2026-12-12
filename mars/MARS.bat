@echo off
rem Abre la interfaz grafica de MARS 4.5.
rem Requiere Java en el PATH y MARS4_5.jar en esta misma carpeta.
rem Nota: si se pasa un .asm como argumento, MARS lo simula por linea de comandos
rem en vez de abrir la interfaz. Abre MARS y usa File > Open para cargar el programa.
javaw -jar "%~dp0MARS4_5.jar"
