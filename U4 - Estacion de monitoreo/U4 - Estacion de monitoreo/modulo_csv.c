/*
  MATERIA: LENGUAJE DE INTERFACES
  ALUMNO: JESUS IVAN MARTINEZ REYES, JOSE ANGEL GRANDE ESPINOZA, ANGEL ERNESTO SANTOS PLAZOLA

  HORARIO: 8:00 - 9:00 AM
  DOCENTE: Dr: JOSE LUIS MEDINA JIMENEZ
  PRACTICA # : PROYECTO UNIDAD 4 - ESTACION DE MONITOREO (SIMULADO CON USB)
  DESCRIPCION: Modulo en C del proyecto (programacion hibrida).
  Arma un renglon de resultados.csv con el formato:
      sitio,numero,temperatura + CR LF
  Lo llama main.asm con INVOKE usando la convencion STDCALL:
  los argumentos llegan por la pila, el resultado regresa en EAX
  y esta funcion es la que retira los argumentos de la pila.
*/

int __stdcall ArmarLineaCSV(char* destino, const char* sitio, int numero, const char* temp)
{
    int largo = 0;          /* posicion actual en destino */
    int i;
    char digitos[11];       /* digitos del numero, salen al reves */
    int cantidad = 0;

    /* 1. copiar el nombre del sitio */
    i = 0;
    while (sitio[i] != '\0') {
        destino[largo] = sitio[i];
        largo++;
        i++;
    }
    destino[largo] = ',';
    largo++;

    /* 2. convertir el numero de lectura a texto */
    do {
        digitos[cantidad] = (char)('0' + numero % 10);
        cantidad++;
        numero = numero / 10;
    } while (numero > 0);

    while (cantidad > 0) {  /* se copian al derecho */
        cantidad--;
        destino[largo] = digitos[cantidad];
        largo++;
    }
    destino[largo] = ',';
    largo++;

    /* 3. copiar la temperatura tal como venia en lecturas.csv */
    i = 0;
    while (temp[i] != '\0') {
        destino[largo] = temp[i];
        largo++;
        i++;
    }

    /* 4. fin de renglon CR LF */
    destino[largo] = '\r';
    largo++;
    destino[largo] = '\n';
    largo++;
    destino[largo] = '\0';

    return largo;           /* queda en EAX para main.asm */
}