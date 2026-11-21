# Especificación: Impact Frame de Anime, Onda de Choque en Pasto y Pulido de Explosión

## 1. Contexto y Problema
En la versión anterior de la detonación mágica:
1. El pilar/halo de luz cilíndrico artificial no encaja estéticamente y debe ser retirado.
2. La explosión base en Stack 1x era excesivamente grande e invasiva; debe ser contenida (~$1.0\text{m}$) y crecer de forma escalonada con los stacks ($1.0\text{m} \rightarrow 1.6\text{m} \rightarrow 2.4\text{m}$).
3. En Stack máximo (3x o más), se requiere un fotograma de impacto estilizado (*Impact Frame*) estilo anime (fondo negro de alto contraste con ráfaga blanca central), acompañado de micro-congelación (*hitstop* de ~$0.05\text{s}$), micro-vibración sutil de cámara (*screen shake* casi imperceptible) y una onda de impulso de viento radial que sacuda la hierba.

## 2. Requerimientos Funcionales
- **RF-01: Retiro del Pilar Cilíndrico de Luz**:
  - Eliminar la malla cilíndrica translúcida de luz vertical (`SpellBurstPillar`).
- **RF-02: Escala Contenida Progresiva por Stacks**:
  - **Stack 1x**: Explosión contenida y nítida (~$1.0\text{m} - 1.1\text{m}$ de altura, `pixel_size = 0.009`, `position.y = 0.55\text{m}`).
  - **Stack 2x**: Mediana (~$1.6\text{m}$ de altura, `pixel_size = 0.013`, `position.y = 0.80\text{m}`).
  - **Stack 3x (Máximo)**: Imponente (~$2.4\text{m}$ de altura, `pixel_size = 0.018`, `position.y = 1.20\text{m}`).
  - Chispas radiales 3D proporcionales al nivel de stack (12 en 1x, 24 en 2x, 48 en 3x).
- **RF-03: Impact Frame de Anime en Stack Máximo**:
  - Al detonar con 3 o más hechizos combinados (`stacked_count >= 3`), se activa un fotograma de impacto sobre un `CanvasLayer` (Layer 100).
  - Fondo negro profundo con destello/ráfaga radial blanca cegadora en el centro de la pantalla/impacto durante 2 frames (~$0.04\text{s}$).
  - Micro-congelación (*Hitstop*) de ~$0.05\text{s}$ (3-4 frames de congelamiento a 60 Hz) que detiene brevemente el mundo antes del despliegue del estallido.
- **RF-04: Micro-Vibración de Cámara (Screen Shake Sutil)**:
  - En Stack máximo, la cámara recibe un temblor casi imperceptible (amplitud máxima de $0.08\text{m} - 0.10\text{m}$, decay rápido en $0.15\text{s}$).
- **RF-05: Onda de Impulso de Viento en el Pasto (Grass Shockwave)**:
  - Al detonar cualquier hechizo (con mayor fuerza en stack máximo), se emite un pulso radial expansivo hacia el shader de la hierba (`u_shockwave_pos`, `u_shockwave_radius`, `u_shockwave_strength`) que dobla y abre violentamente las briznas hacia afuera durante $0.35\text{s}$ antes de retornar a su vaivén normal.

## 3. Criterios de Aceptación
1. No existe ningún cilindro de luz artificial en la explosión.
2. En hechizo simple (Stack 1x), la explosión es compacta (~1.0m) y no satura el escenario.
3. En hechizo máximo (Stack 3x), ocurre el Impact Frame: fondo negro con destello blanco de alto contraste por ~0.04s con micro-hitstop.
4. La cámara vibra sutilmente sin desorientar al jugador.
5. El pasto reacciona con una onda de choque expansiva que se disipa suavemente.
6. La suite completa de pruebas unitarias pasa al 100% con `.\test.cmd`.
