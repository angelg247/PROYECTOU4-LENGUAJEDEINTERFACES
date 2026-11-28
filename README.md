# Proyecto U4: Estación de monitoreo (simulada con USB)
 
Materia: Lenguajes de Interfaz.
 
Docente: Dr. José Luis Medina Jiménez.
 
Integrantes:
 
- José Ángel Grande Espinoza
- Jesús Iván Martínez Reyes
- Angel Ernesto Santos Plazola
  
Sistema de consola en MASM x86 de 32 bits con la biblioteca Irvine32 que simula una estación de monitoreo de temperatura. El programa espera a que se conecte una memoria USB, busca el perfil `sensor.ini` en su raíz, lee las temperaturas de `lecturas.csv`, las muestra en un renglón fijo de la consola con un color para cada estado y guarda `resultados.csv` en la misma memoria. El armado de cada renglón de resultados lo hace un módulo escrito en C (`modulo_csv.c`), llamado desde ensamblador con `INVOKE` y la convención STDCALL.
 
[ESTACION DE MONITOREO](https://github.com/angelg247/PROYECTOU4-LENGUAJEDEINTERFACES/blob/main/U4%20-%20Estacion%20de%20monitoreo/U4%20-%20Estacion%20de%20monitoreo/Main.asm)
 
[MÓDULO EN C](https://github.com/angelg247/PROYECTOU4-LENGUAJEDEINTERFACES/blob/main/U4%20-%20Estacion%20de%20monitoreo/U4%20-%20Estacion%20de%20monitoreo/modulo_csv.c)

[REPORTE](https://github.com/angelg247/PROYECTOU4-LENGUAJEDEINTERFACES/blob/main/Reporte_EstacionDeMonitoreo_U4.pdf)

ARCHIVOS PARA RAÍZ USB

[LECTURAS.CSV](https://github.com/angelg247/PROYECTOU4-LENGUAJEDEINTERFACES/blob/main/lecturas.csv)

[SENSOR.INI](https://github.com/angelg247/PROYECTOU4-LENGUAJEDEINTERFACES/blob/main/sensor.ini)

 
# Compilación y ejecución
 
1. Clonar el repositorio:
```bash
git clone https://github.com/<usuario>/<repositorio>.git
```
 
2. Abrir el archivo `.sln` que está dentro de la carpeta `U4 - ESTACION DE MONITOREO`.
3. Verificar que la plataforma seleccionada sea **x86**.
4. propiedades de **C/C++**:
   - Generación de código > Comprobaciones básicas en tiempo de ejecución: `Predeterminadas`.
   - Generación de código > Comprobación de seguridad: `Deshabilitar (/GS-)`.
   - General > Comprobaciones SDL: `No`.
   - Avanzadas > Omitir nombre de biblioteca predeterminado: `Sí (/Zl)`.
5. Copiar `sensor.ini` y `lecturas.csv` a la raíz de una memoria USB.
6. Compilar con **Ctrl + Shift + B** 

