**# Proyecto U4: Estación de monitoreo (simulada con USB)
 
Materia: Lenguajes de Interfaz.
 
Docente: Dr. José Luis Medina Jiménez.
 
Integrantes:
 
- José Ángel Grande Espinoza
- Jesús Iván Martínez Reyes
- Angel Ernesto Santos Plazola
  
Sistema de consola en MASM x86 de 32 bits con la biblioteca Irvine32 que simula una estación de monitoreo de temperatura. El programa espera a que se conecte una memoria USB, busca el perfil `sensor.ini` en su raíz, lee las temperaturas de `lecturas.csv`, las muestra en un renglón fijo de la consola con un color para cada estado y guarda `resultados.csv` en la misma memoria. El armado de cada renglón de resultados lo hace un módulo escrito en C (`modulo_csv.c`), llamado desde ensamblador con `INVOKE` y la convención STDCALL.
 
[CÓDIGO](main.asm)
 
[MÓDULO EN C](modulo_csv.c)
 
[USB](USB)
 
[REPORTE](Reporte_ProyectoU4.pdf)
 
## Archivos
 
| Archivo | Descripción |
|---|---|
| [main.asm](main.asm) | Programa principal en ensamblador |
| [modulo_csv.c](modulo_csv.c) | Función `ArmarLineaCSV` en C (programación híbrida) |
| [USB/sensor.ini](USB/sensor.ini) | Perfil: nombre del sitio e intervalo en ms |
| [USB/lecturas.csv](USB/lecturas.csv) | Temperaturas simuladas del sensor |
| USB/resultados.csv | Lo genera el programa en la memoria |
 
 
1. Clonar el repositorio:
```bash
git clone https://github.com/<usuario>/<repositorio>.git
```
 
2. Tener instalada la biblioteca Irvine32 en `C:\Irvine`.
3. Abrir el archivo `.sln` que está dentro de la carpeta `ProyectoU4`.
4. Verificar que la plataforma seleccionada sea **x86**.**
