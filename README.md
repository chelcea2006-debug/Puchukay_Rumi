# Puchukai Rumi · La Última Piedra

RPG de acción y terror basado en la **leyenda de Cantuña** (Quito, 1574). PyWeekend 19 · ESPOL.
Motor: **Godot 4.7** (GDScript, renderer Compatibility para web). Duración: unos 10–12 minutos.

**Jugar en el navegador:** https://chelcea2006-debug.github.io/Puchukay_rumi/

**Repositorio:** https://github.com/chelcea2006-debug/Puchukay_rumi · **Release:** [`v1.0-pyweekend`](https://github.com/chelcea2006-debug/Puchukay_rumi/releases/tag/v1.0-pyweekend)

## La leyenda

Cantuña debe terminar el atrio de San Francisco antes del amanecer. Desesperado, firma un pacto con
el diablo: sus demonios construirán la obra a cambio de su alma… si **toda piedra** está en su lugar.
Cantuña roba una piedra, la esconde y sobrevive hasta el primer rayo del sol.

## Controles

| Tecla | Acción |
|---|---|
| Flechas / WASD | Moverse |
| Shift | Caminar en sigilo (te ven menos) |
| E / Enter / Z | Hablar, revisar, cortar cuerdas, avanzar diálogos |
| **J** | **Orar**: una oración susurrada que lanza un círculo de luz alrededor de Cantuña (golpea en todas direcciones; la 3.ª seguida pega doble) |
| **K** | **Farol**: destello que aturde (gasta aceite) |
| **L** | **Agua bendita**: frasco que explota |
| **Espacio** | **Rodar**: invulnerable mientras ruedas. Rueda justo antes del golpe = esquiva perfecta |
| ESC / P | Pausa y lista de controles |
| F11 | Pantalla completa |
| Perilla de la TV | Volumen y ajustes del efecto CRT |
| ↑ ↑ ↓ ↓ ← → ← → C H | Menú de desarrollo (debug): estadísticas, editar valores, saltar a cualquier nivel o final |

## Cómo se juega

- **Combate en tiempo real con aviso:** antes de cada ataque el suelo se marca en rojo. Sal de la marca o rueda.
- **Vida, Alma y Sospecha:** si la Vida llega a 0, el diablo te revive… cobrándote Alma. Aceptar su ayuda
  cuesta Alma y sube la Sospecha. Si el Alma llega a 0 o la Sospecha a 100, el pacto se cumple.
- **Nivel 1 · El taller:** Cantuña despierta, el fraile trae la carta, el puzzle de los planos y el pacto. Luego las velas se apagan y hay que encontrar a tientas el farol, el rosario y el agua bendita mientras algo golpea la puerta.
- **Nivel 2 · La cantera:** demonios cargadores (pelea o sigilo) y el jefe **El Capataz**: es de piedra,
  hay que atraerlo bajo las piedras colgantes, aturdirlo y cortar la cuerda.
- **Nivel 3 · Las criptas:** laberinto de sigilo. Las almas en pena no se matan: se calman con luz.
- **Nivel 4 · El atrio:** escapar de la mirada del diablo y el jefe final **El Diablo**: sobrevivir 8 campanadas
  entre fuego, zarpazos, susurros y su mirada, usando los muretes y las páginas del contrato.
- **El engaño:** al esconder la piedra eliges cómo protegerla: bendecir el escondite (el diablo no la encuentra la primera vez que sospecha todo) o dejar un rastro falso (el diablo busca en otro lado y vigila peor el atrio).
- **El diablo te recuerda:** comenta tus muertes, las ofertas que aceptaste o rechazaste, lo que hiciste con el obrero y cómo escondiste la piedra.
- **4 finales:** Salvación, dos Condenaciones y La verdad oculta.

## Estructura del proyecto

```
escenas/testmenu.tscn        La TV: el juego corre dentro de un SubViewport
escenas/niveles/             Los 4 niveles
scripts/datos.gd             Balance del combate (daños, avisos, velocidades) → ajustar aquí
scripts/estado.gd            Vida, Alma, Sospecha, herramientas y decisiones
scripts/combate/             Combate en tiempo real:
  habilidades.gd               Orar, farol y agua bendita de Cantuña
  telegrafo.gd                 La marca roja que avisa cada ataque
  enemigo_base.gd              Base de los enemigos (vida, aturdirse, morir)
  cargador.gd / capataz.gd     Demonio cargador y jefe Capataz
  alma_hostil.gd               Almas en pena que se calman con luz
  lucifer.gd                   Jefe final (8 campanadas)
scripts/ui/hud_combate.gd    Habilidades, barra del jefe y avisos
```

## Integrantes

<table>
<tr>
<td align="center" width="50%"><img src="media/equipo/Wesly.png" width="180" height="180" alt="Wesly Paul Pinela Piza" style="image-rendering:pixelated"><br><b>Wesly Paul Pinela Piza</b><br>Programación</td>
<td align="center" width="50%"><img src="media/equipo/Chel.png" width="180" height="180" alt="Chelcea Lilibeth Jimenez Zambrano" style="image-rendering:pixelated"><br><b>Chelcea Lilibeth Jimenez Zambrano</b><br>Arte</td>
</tr>
<tr>
<td align="center" width="50%"><img src="media/equipo/Sbaijder.png" width="180" height="180" alt="Luis Fabiano Mucarsel Farías" style="image-rendering:pixelated"><br><b>Luis Fabiano Mucarsel Farías</b><br>Mecánicas</td>
<td align="center" width="50%"><img src="media/equipo/Joshua.png" width="180" height="180" alt="Joshua Francisco Vizuete Malavé" style="image-rendering:pixelated"><br><b>Joshua Francisco Vizuete Malavé</b><br>Historia y audio</td>
</tr>
</table>

## Créditos y licencias

- Arte pixel, personajes y TV: hechos por el equipo (Aseprite).
- Música y efectos: La música fue sintetizada con scripts de python (revisar \herramientas)
- Fuente: "Minecraft" de Idrees Hassan (https://github.com/IdreesInc/Minecraft-Font), licencia SIL Open Font License 1.1. Fan-made: no es un archivo del juego Minecraft.
- Código: licencia del repositorio (ver `LICENSE`).

## Tráiler

El tráiler no es un video editado: es el propio juego jugándose solo según un guion
(`scripts/trailer.gd`), al estilo de los tráileres de Undertale.

- **Verlo en el navegador:** `docs/trailer/index.html` (clic para empezar; dura ~1:28).
- **Verlo desde Godot:** `godot --path . -- --trailer`
- **Renderizarlo a video** (cuadro por cuadro, con audio): `bash herramientas/renderizar_trailer.sh`
  → `trailer_render/trailer_16x9.mp4` (1920×1080) y `trailer_render/trailer_9x16.mp4` (1080×1920, Instagram).
