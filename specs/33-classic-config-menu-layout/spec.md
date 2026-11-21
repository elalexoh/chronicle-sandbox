# Especificación 33: Maquetación Clásica del Menú de Configuración (Classic Config Menu Layout)

## 1. Visión General
Rediseñar la interfaz del menú de pausa / START del juego, sustituyendo el sistema multipestaña confuso y provisional por una maqueta limpia basada en la clásica pantalla de opciones/configuración de JRPGs legendarios (Final Fantasy VII / Tactics).
El diseño se enfoca en una estructura reticular (table / grid layout) de dos columnas con divisores visuales limpios, control tipo carrusel alineado horizontalmente (`◀  Valor  ▶`) y resaltado de fila activa sin puntero de mano invasivo. Las secciones no terminadas (Inventario/Bolsa, Estado/Héroe, Equipo) quedan temporalmente ocultas para brindar una experiencia de usuario clara, pulida y directa.

---

## 2. Requerimientos Funcionales y Reglas de Negocio

### 2.1 Enfoque Exclusivo en Configuración (Ocultamiento de Secciones Pendientes)
- Al pausar el juego mediante `[ESC]` / `[Start]`, se desplegará directamente la ventana modal **CONFIG**.
- Las pestañas provisionales (`⚔ Equipo`, `🎒 Bolsa`, `🛡 Héroe`) quedan completamente ocultas del flujo visual principal hasta que sus respectivos sistemas de juego sean implementados a fondo.

### 2.2 Wireframe y Jerarquía Visual (Fiel a la Referencia)
- **Marco Exterior**: Ventana modal centrada con bordes redondeados y fondo oscuro de alto contraste y legibilidad.
- **Cabecera Inset**:
  - Título horizontal izquierdo estilizado: `— CONFIG ——————————————————————————————————————————`.
  - Distintivo / Badge superior derecho con marco redondeado: `[ Config ]`.
- **Estructura Reticular en Tabla (2 Columnas)**:
  - **Columna 1 (Izquierda)**: Nombre del parámetro/ajuste alineado a la izquierda con ancho fijo proporcional.
  - **Divisor Vertical**: Línea vertical divisoria clara que separa los nombres de los controles interactivos.
  - **Columna 2 (Derecha)**: Control de carrusel alineado con flechas `◀  Valor Actual  ▶`.
  - **Divisores Horizontales**: Líneas divisorias sutiles entre cada fila para una separación nítida e inequívoca de opciones.

### 2.3 Estilo de Selección y Cursor (Sin Cursor de Mano)
- Selección basada en resaltado de fila completa:
  - La fila activa muestra un fondo traslúcido resaltado (acento azul/dorado suave) y texto de alto brillo/contraste.
  - Queda explícitamente omitido el sprite o cursor visual de "mano señalando" (`no sin cursor visual`), manteniendo una interfaz limpia y minimalista.

### 2.4 Control Tipo Carrusel Alineado (Opción B)
- Los valores de las opciones configurables se muestran en una sola columna perfectamente alineada.
- Formato: `◀   Valor Seleccionado   ▶`.
- Para acciones de ejecución directa (ej. "Regresar al Selector de Escenas"), se muestra `[ Regresar a Pantalla de Título ]`.

### 2.5 Catálogo Canónico de Opciones del Menú
La tabla presenta de forma ordenada y concisa los siguientes 10 parámetros funcionales del juego:
1. `Visibilidad del Glifo`: `◀ Rayos X (Encima) ▶` / `◀ Disco Levitante ▶` / `◀ Haz de Luz FFCC ▶` / `◀ Hierba Aplastada ▶` / `◀ Completo (Todos) ▶`
2. `Escala de Pixelado`: `◀ 1x ▶` / `◀ 2x ▶` / `◀ 3x ▶` / `◀ 4x ▶` / `◀ 6x ▶` / `◀ 8x ▶`
3. `Colorimetría (Hora del Sol)`: `◀ Noon ▶` / `◀ Afternoon ▶` / `◀ Golden Hour ▶` / `◀ Sunset ▶`
4. `Intensidad del Viento`: `◀ Calma ▶` / `◀ Brisa ▶` / `◀ Normal ▶` / `◀ Fuerte ▶` / `◀ Vendaval ▶`
5. `Movimiento del Stick`: `◀ Libre 360° ▶` / `◀ 8 Direcciones ▶`
6. `Giro del Personaje`: `◀ Suave ▶` / `◀ Instantáneo ▶`
7. `Animación Clásica DS`: `◀ 15 FPS ▶` / `◀ 60 FPS ▶`
8. `Área de Espada (Hitbox)`: `◀ Sí ▶` / `◀ No ▶`
9. `Datos Técnicos (FPS/RAM)`: `◀ Visibles ▶` / `◀ Ocultos ▶`
10. `Salir al Selector`: `[ Regresar a Pantalla de Título ]`

### 2.6 Navegación y Paridad de Dispositivos (Gamepad + Teclado + Ratón)
- **Navegación Vertical**: `Arriba` / `Abajo` (Flechas o D-Pad / Stick Izquierdo) ciclan secuencialmente la fila seleccionada.
- **Ajuste Horizontal**: `Izquierda` / `Derecha` (Flechas o D-Pad) decrementan o incrementan el valor del carrusel en la fila activa.
- **Confirmación**: `Enter` / `J` / Botón `(A)` ciclan hacia adelante la opción activa o ejecutan la acción.
- **Cancelación / Cierre**: `ESC` / Tecla `B` / Botón `(B)` cierran el menú y devuelven el juego al gameplay con física reactivada.
- **Interacción por Ratón**: Clic en la fila o en las flechas laterales `◀` / `▶` interactúa reactivamente con el elemento.

### 2.7 Pie de Página (Footer) Contextual
- Muestra el mensaje de retroalimentación de la última acción realizada.
- Muestra la leyenda de atajos adaptada al dispositivo activo (Gamepad vs Teclado/Ratón).

---

## 3. Criterios de Aceptación
1. El menú de pausa abre directamente la ventana **CONFIG** sin pestañas de equipo, bolsa o héroe.
2. La ventana cuenta con el wireframe fiel a la referencia: cabecera con línea divisoria e inset `— CONFIG —`, badge `[ Config ]`, tabla de 2 columnas con separador vertical y divisores horizontales por fila.
3. El cursor activo resalta la fila sin dibujar ningún puntero o mano visual.
4. Las opciones se presentan como carrusel alineado horizontalmente con flechas `◀  Valor  ▶`.
5. Se mantiene 100% de paridad y respuesta de cambio para todas las configuraciones existentes (glifo, pixelado, colorimetría, viento, movimiento, animación, hitbox, métricas y retorno al selector).
6. Todas las pruebas automatizadas del proyecto pasan en verde (100% exitosas) mediante `.\test.cmd`.
