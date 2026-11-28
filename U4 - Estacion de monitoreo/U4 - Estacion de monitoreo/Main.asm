;MATERIA: LENGUAJE DE INTERFACES
;ALUMNOs: JESUS IVAN MARTINEZ REYES , JOSE ANGEL GRANDE ESPINOZA, ANGEL ERNESTO SANTOS PLAZOLA
;HORARIO: 8:00 - 9:00 AM
;DOCENTE: Dr: JOSE LUIS MEDINA JIMENEZ
;PRACTICA # : PROYECTO UNIDAD 4 - ESTACION DE MONITOREO (SIMULADO CON USB)
;DESCRIPCION: El programa espera una memoria USB, busca sensor.ini en su raiz,
;lee las temperaturas de lecturas.csv, las muestra en un renglon fijo de la
;consola y genera resultados.csv en la misma memoria.
;Programacion hibrida: los renglones de resultados.csv los arma una funcion
;escrita en C (modulo_csv.c) que se llama desde aqui con INVOKE (STDCALL).

INCLUDE Irvine32.inc

; funcion de Windows que regresa las unidades conectadas
GetLogicalDrives PROTO

; funcion escrita en C (modulo_csv.c), convencion STDCALL
; recibe 4 argumentos por la pila y regresa en EAX el largo del renglon
ArmarLineaCSV PROTO, pDestino:PTR BYTE, pSitio:PTR BYTE, numero:DWORD, pTemp:PTR BYTE

; colores: letra + (fondo * 16)
COLOR_ESPERA  = lightGray  + (black * 16)
COLOR_DETECTA = cyan       + (black * 16)
COLOR_LEYENDO = white      + (blue  * 16)
COLOR_LECTURA = lightGreen + (black * 16)
COLOR_ERROR   = lightRed   + (black * 16)

; renglones de la consola
FILA_ESTADO = 6
FILA_INFO   = 8
FILA_CURSOR = 12

.data
titulo1     BYTE "ESTACION DE MONITOREO - Proyecto Unidad 4",0
titulo2     BYTE "Lenguajes de Interfaz - Tec de Culiacan",0

msgEspera   BYTE "Esperando memoria USB...",0
msgDetecta  BYTE "USB detectada: ",0
msgLeyendo  BYTE "Leyendo archivo...",0
msgLectura  BYTE "Lectura ",0
msgDosPts   BYTE ": ",0
msgGrados   BYTE " C",0
msgFin      BYTE "Proceso terminado. Puede retirar la USB.",0
msgErrAbrir BYTE "Error al abrir lecturas.csv",0
msgErrEscr  BYTE "Error al escribir resultados.csv",0
msgUnidad   BYTE "Unidad: ",0
msgInterv   BYTE "   Intervalo (ms): ",0

; 60 espacios para limpiar un renglon completo
espacios    BYTE "                                                            ",0

; rutas, la X se cambia por la letra de la USB
rutaIni     BYTE "X:\sensor.ini",0
rutaCsv     BYTE "X:\lecturas.csv",0
rutaRes     BYTE "X:\resultados.csv",0
rutaUnidad  BYTE "X:\",0

claveSitio  BYTE "SITIO=",0
claveInterv BYTE "INTERVALO_MS=",0

; encabezado de resultados.csv: 26 caracteres + CR + LF = 28 bytes
encabezado  BYTE "sitio,numero,temperatura_c",0Dh,0Ah

; variables de la deteccion
mascaraAnterior DWORD 0      ; unidades de la consulta anterior
mascaraNueva    DWORD 0      ; unidades que acaban de aparecer
bitLetra        DWORD 0      ; bit de la letra que se revisa
bitActivo       DWORD 0      ; bit de la USB de la sesion
indiceLetra     DWORD 0      ; 0 = A, 1 = B, 2 = C ...
intentos        DWORD 0

; variables de la sesion
intervalo   DWORD 2000       ; ms entre lecturas
numLectura  DWORD 0
hArchivo    DWORD 0
bytesLeidos DWORD 0
largoLinea  DWORD 0

sitio    BYTE 33 DUP(0)      ; nombre del sitio
temp     BYTE 17 DUP(0)      ; temperatura como texto
bufNum   BYTE 11 DUP(0)      ; numero convertido a texto
bufIni   BYTE 513 DUP(0)     ; contenido de sensor.ini
bufCsv   BYTE 8193 DUP(0)    ; contenido de lecturas.csv
bufLinea BYTE 100 DUP(0)     ; renglon para resultados.csv

.code
main PROC
    call Clrscr
    call MostrarTitulo

    ; lo que ya esta conectado al iniciar no cuenta como nuevo
    INVOKE GetLogicalDrives
    mov mascaraAnterior, eax
    call MostrarEspera

; ---------- etapa 1: esperar una unidad nueva ----------
Esperar:
    mov eax, 500
    call Delay

    INVOKE GetLogicalDrives          ; bit 0 = A:, bit 1 = B:, bit 2 = C: ...
    mov ebx, mascaraAnterior
    mov mascaraAnterior, eax         ; se guarda para la siguiente vuelta
    not ebx
    and eax, ebx                     ; actual AND NOT anterior = unidades nuevas
    mov mascaraNueva, eax
    cmp eax, 0
    je Esperar                       ; no aparecio nada

    ; revisar las 26 letras posibles
    mov indiceLetra, 0
RevisarLetra:
    cmp indiceLetra, 26
    jae Esperar                      ; ninguna trae perfil, seguir esperando

    mov ecx, indiceLetra
    mov ebx, 1
    shl ebx, cl                      ; EBX = bit de esta letra
    mov bitLetra, ebx
    test mascaraNueva, ebx           ; esta letra es nueva?
    jz SiguienteLetra

    mov al, 'A'
    add al, cl                       ; AL = letra de la unidad
    call PrepararRutas

    ; ---------- etapa 2: buscar sensor.ini ----------
    ; se intenta 4 veces porque Windows tarda un poco en montar la USB
    mov intentos, 4
Intentar:
    mov eax, 600
    call Delay
    call CargarPerfil                ; EAX = 1 si encontro el perfil
    cmp eax, 1
    je HayPerfil
    dec intentos
    jnz Intentar

SiguienteLetra:
    inc indiceLetra
    jmp RevisarLetra

HayPerfil:
    mov eax, bitLetra
    mov bitActivo, eax
    call ProcesarSesion              ; etapas 2 a 5

; ---------- etapa 6: esperar a que retiren la USB ----------
EsperarRetiro:
    mov eax, 500
    call Delay
    INVOKE GetLogicalDrives
    mov mascaraAnterior, eax
    test eax, bitActivo              ; sigue el bit de la USB en 1?
    jnz EsperarRetiro

    mov dh, FILA_INFO                ; borrar el renglon de informacion
    call LimpiarRenglon
    call MostrarEspera
    jmp Esperar
main ENDP

; -------------------------------------------------------------
; PrepararRutas
; Recibe: AL = letra de la unidad
; Pone la letra al inicio de cada ruta
; -------------------------------------------------------------
PrepararRutas PROC
    mov rutaIni, al
    mov rutaCsv, al
    mov rutaRes, al
    mov rutaUnidad, al
    ret
PrepararRutas ENDP

; -------------------------------------------------------------
; CargarPerfil
; Abre X:\sensor.ini y lee SITIO e INTERVALO_MS
; Regresa: EAX = 1 si el perfil es valido, EAX = 0 si no
; -------------------------------------------------------------
CargarPerfil PROC
    mov edx, OFFSET rutaIni
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je SinPerfil
    mov hArchivo, eax

    mov edx, OFFSET bufIni
    mov ecx, 512
    call ReadFromFile
    jc ErrorIni                      ; CF = 1, fallo la lectura
    mov bytesLeidos, eax

    mov eax, hArchivo
    call CloseFile

    ; poner 00h despues del ultimo byte leido
    mov esi, bytesLeidos
    mov bufIni[esi], 0

    ; buscar SITIO=
    mov esi, OFFSET bufIni
    mov edi, OFFSET claveSitio
    call BuscarClave                 ; ESI = donde empieza el valor, o 0
    cmp esi, 0
    je SinPerfil
    mov edi, OFFSET sitio
    mov ecx, 32
    call CopiarValor
    cmp sitio, 0                     ; el sitio no puede venir vacio
    je SinPerfil

    ; buscar INTERVALO_MS=, si no viene se queda en 2000
    mov intervalo, 2000
    mov esi, OFFSET bufIni
    mov edi, OFFSET claveInterv
    call BuscarClave
    cmp esi, 0
    je PerfilOk
    call CadenaANumero               ; EAX = numero
    cmp eax, 0
    je PerfilOk
    mov intervalo, eax

PerfilOk:
    mov eax, 1
    ret

ErrorIni:
    mov eax, hArchivo
    call CloseFile
SinPerfil:
    mov eax, 0
    ret
CargarPerfil ENDP

; -------------------------------------------------------------
; ProcesarSesion
; Muestra la deteccion, lee lecturas.csv, muestra cada lectura
; con el intervalo y escribe resultados.csv
; -------------------------------------------------------------
ProcesarSesion PROC
    ; etapa 2: USB detectada (cian)
    mov eax, COLOR_DETECTA
    mov edx, OFFSET msgDetecta
    call MostrarEstado
    mov edx, OFFSET sitio
    call WriteString
    call MostrarInfo
    call CursorAbajo
    mov eax, 1500
    call Delay

    ; etapa 3: abrir y leer lecturas.csv (blanco sobre azul)
    mov eax, COLOR_LEYENDO
    mov edx, OFFSET msgLeyendo
    call MostrarEstado
    call CursorAbajo

    mov edx, OFFSET rutaCsv
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je ErrorAbrir
    mov hArchivo, eax

    mov edx, OFFSET bufCsv
    mov ecx, 8192
    call ReadFromFile
    jc ErrorLeer
    mov bytesLeidos, eax             ; solo se procesan estos bytes

    mov eax, hArchivo
    call CloseFile

    mov esi, bytesLeidos
    mov bufCsv[esi], 0               ; 00h despues del ultimo byte leido

    mov eax, 1500                    ; para que se vea el estado de lectura
    call Delay

    ; crear resultados.csv (reemplaza el de la sesion anterior)
    mov edx, OFFSET rutaRes
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je ErrorEscribir
    mov hArchivo, eax

    mov edx, OFFSET encabezado
    mov ecx, 28
    call EscribirLinea               ; EAX = 1 si se guardo completo
    cmp eax, 0
    je ErrorEscribirCerrar

    ; etapa 4: recorrer las filas del csv
    mov numLectura, 0
    mov esi, OFFSET bufCsv
    call SaltarLinea                 ; brincar el encabezado temperatura_c

SigLinea:
    mov al, [esi]
    cmp al, 0                        ; se acabo el archivo?
    je TerminoArchivo

    mov edi, OFFSET temp
    mov ecx, 16
    call CopiarValor                 ; temp = valor de esta fila
    call SaltarLinea                 ; ESI = inicio de la siguiente fila
    cmp temp, 0
    je SigLinea                      ; fila vacia, se ignora

    inc numLectura
    call MostrarLectura              ; Lectura N: valor C

    ; modulo en C: arma "sitio,numero,temp" en bufLinea
    ; los argumentos van por la pila y el largo regresa en EAX
    INVOKE ArmarLineaCSV, ADDR bufLinea, ADDR sitio, numLectura, ADDR temp
    mov ecx, eax                     ; ECX = largo del renglon
    mov edx, OFFSET bufLinea
    call EscribirLinea
    cmp eax, 0
    je ErrorEscribirCerrar

    mov eax, intervalo
    call Delay
    jmp SigLinea

; etapa 5: cerrar el archivo y terminar
TerminoArchivo:
    mov eax, hArchivo
    call CloseFile
    mov eax, COLOR_LECTURA
    mov edx, OFFSET msgFin
    call MostrarEstado
    call CursorAbajo
    ret

ErrorLeer:
    mov eax, hArchivo
    call CloseFile
ErrorAbrir:
    mov eax, COLOR_ERROR
    mov edx, OFFSET msgErrAbrir
    call MostrarEstado
    call CursorAbajo
    ret

ErrorEscribirCerrar:
    mov eax, hArchivo
    call CloseFile
ErrorEscribir:
    mov eax, COLOR_ERROR
    mov edx, OFFSET msgErrEscr
    call MostrarEstado
    call CursorAbajo
    ret
ProcesarSesion ENDP

; -------------------------------------------------------------
; EscribirLinea
; Recibe: EDX = buffer, ECX = bytes a escribir en hArchivo
; Regresa: EAX = 1 si se escribieron todos los bytes, 0 si no
; -------------------------------------------------------------
EscribirLinea PROC
    mov largoLinea, ecx              ; bytes que se esperan escribir
    mov eax, hArchivo
    call WriteToFile                 ; EAX = bytes escritos
    jc FalloEscritura
    cmp eax, largoLinea
    jne FalloEscritura
    mov eax, 1
    ret
FalloEscritura:
    mov eax, 0
    ret
EscribirLinea ENDP

; -------------------------------------------------------------
; BuscarClave
; Recibe: ESI = texto, EDI = clave a buscar (ej. "SITIO=")
; Regresa: ESI = posicion despues de la clave, o 0 si no esta
; -------------------------------------------------------------
BuscarClave PROC USES eax ebx edx
Externo:
    mov al, [esi]
    cmp al, 0
    je NoEsta
    mov ebx, esi                     ; EBX recorre el texto
    mov edx, edi                     ; EDX recorre la clave
Interno:
    mov al, [edx]
    cmp al, 0                        ; se acabo la clave, si coincidio
    je SiEsta
    cmp al, [ebx]
    jne Siguiente
    inc ebx
    inc edx
    jmp Interno
Siguiente:
    inc esi
    jmp Externo
SiEsta:
    mov esi, ebx
    ret
NoEsta:
    mov esi, 0
    ret
BuscarClave ENDP

; -------------------------------------------------------------
; CopiarValor
; Recibe: ESI = texto, EDI = destino, ECX = maximo de caracteres
; Copia hasta el fin de linea y agrega 00h
; ESI queda en el caracter donde se detuvo
; -------------------------------------------------------------
CopiarValor PROC USES eax ecx edi
Copiar:
    mov al, [esi]
    cmp al, 0
    je FinCopia
    cmp al, 0Dh                      ; CR
    je FinCopia
    cmp al, 0Ah                      ; LF
    je FinCopia
    cmp ecx, 0                       ; si ya se lleno, ya no copia
    je NoCabe
    mov [edi], al
    inc edi
    dec ecx
NoCabe:
    inc esi
    jmp Copiar
FinCopia:
    mov al, 0
    mov [edi], al
    ret
CopiarValor ENDP

; -------------------------------------------------------------
; SaltarLinea
; Mueve ESI al inicio de la siguiente linea (o al 00h final)
; -------------------------------------------------------------
SaltarLinea PROC USES eax
Ciclo:
    mov al, [esi]
    cmp al, 0
    je Fin
    inc esi
    cmp al, 0Ah                      ; despues del LF empieza otra linea
    jne Ciclo
Fin:
    ret
SaltarLinea ENDP

; -------------------------------------------------------------
; CadenaANumero
; Recibe: ESI = digitos en texto
; Regresa: EAX = numero (acumulado * 10 + digito)
; -------------------------------------------------------------
CadenaANumero PROC USES ebx ecx edx esi
    mov eax, 0
    mov ecx, 10
Digito:
    mov ebx, 0
    mov bl, [esi]
    cmp bl, '0'
    jb FinNum
    cmp bl, '9'
    ja FinNum
    sub bl, '0'                      ; caracter a valor
    mul ecx                          ; EAX = acumulado * 10
    add eax, ebx                     ; + digito
    inc esi
    jmp Digito
FinNum:
    ret
CadenaANumero ENDP

; -------------------------------------------------------------
; ConvertirDecimal
; Recibe: EAX = numero, ESI = buffer de 11 bytes
; Escribe el numero en texto y agrega 00h
; -------------------------------------------------------------
ConvertirDecimal PROC USES eax ebx ecx edx esi
    mov ebx, 10
    mov ecx, 0                       ; cuantos digitos salieron
Dividir:
    mov edx, 0
    div ebx                          ; EAX = cociente, EDX = residuo
    add dl, '0'                      ; residuo a ASCII
    push edx                         ; la pila invierte el orden
    inc ecx
    cmp eax, 0
    jne Dividir
Sacar:
    pop edx
    mov [esi], dl
    inc esi
    loop Sacar
    mov dl, 0                        ; terminador 00h
    mov [esi], dl
    ret
ConvertirDecimal ENDP

; -------------------------------------------------------------
; MostrarEstado
; Recibe: EAX = color, EDX = mensaje
; Limpia el renglon de estado y escribe el mensaje con su color
; -------------------------------------------------------------
MostrarEstado PROC
    push eax
    push edx
    mov dh, FILA_ESTADO
    call LimpiarRenglon              ; borrar el mensaje anterior

    mov dh, FILA_ESTADO
    mov dl, 2
    call Gotoxy
    pop edx
    pop eax
    call SetTextColor
    call WriteString
    ret
MostrarEstado ENDP

; -------------------------------------------------------------
; LimpiarRenglon
; Recibe: DH = renglon a limpiar
; Escribe espacios con fondo negro sobre todo el renglon
; -------------------------------------------------------------
LimpiarRenglon PROC USES eax edx
    mov eax, COLOR_ESPERA
    call SetTextColor
    mov dl, 2
    call Gotoxy
    mov edx, OFFSET espacios
    call WriteString
    ret
LimpiarRenglon ENDP

; -------------------------------------------------------------
; MostrarLectura
; Escribe "Lectura N: valor C" en el renglon de estado
; -------------------------------------------------------------
MostrarLectura PROC USES eax edx esi
    mov eax, COLOR_LECTURA
    mov edx, OFFSET msgLectura
    call MostrarEstado
    mov eax, numLectura              ; numero de lectura a texto
    mov esi, OFFSET bufNum
    call ConvertirDecimal
    mov edx, OFFSET bufNum
    call WriteString
    mov edx, OFFSET msgDosPts
    call WriteString
    mov edx, OFFSET temp
    call WriteString
    mov edx, OFFSET msgGrados
    call WriteString
    call CursorAbajo
    ret
MostrarLectura ENDP

; -------------------------------------------------------------
; MostrarEspera
; -------------------------------------------------------------
MostrarEspera PROC
    mov eax, COLOR_ESPERA
    mov edx, OFFSET msgEspera
    call MostrarEstado
    call CursorAbajo
    ret
MostrarEspera ENDP

; -------------------------------------------------------------
; MostrarInfo
; Muestra la letra de la unidad y el intervalo de sensor.ini
; -------------------------------------------------------------
MostrarInfo PROC
    mov dh, FILA_INFO
    call LimpiarRenglon
    mov dh, FILA_INFO
    mov dl, 2
    call Gotoxy
    mov edx, OFFSET msgUnidad
    call WriteString
    mov edx, OFFSET rutaUnidad
    call WriteString
    mov edx, OFFSET msgInterv
    call WriteString
    mov eax, intervalo               ; intervalo a texto
    mov esi, OFFSET bufNum
    call ConvertirDecimal
    mov edx, OFFSET bufNum
    call WriteString
    ret
MostrarInfo ENDP

; -------------------------------------------------------------
; MostrarTitulo
; -------------------------------------------------------------
MostrarTitulo PROC
    mov eax, white + (black * 16)
    call SetTextColor
    mov dh, 1
    mov dl, 2
    call Gotoxy
    mov edx, OFFSET titulo1
    call WriteString
    mov dh, 2
    mov dl, 2
    call Gotoxy
    mov edx, OFFSET titulo2
    call WriteString
    ret
MostrarTitulo ENDP

; -------------------------------------------------------------
; CursorAbajo
; Deja el cursor fuera del renglon de estado
; -------------------------------------------------------------
CursorAbajo PROC
    mov eax, COLOR_ESPERA
    call SetTextColor
    mov dh, FILA_CURSOR
    mov dl, 0
    call Gotoxy
    ret
CursorAbajo ENDP

END main
