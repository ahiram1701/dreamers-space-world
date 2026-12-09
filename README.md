<div align="center">

# 🌌 Dreamer's Space World

**Todos empiezan igual. Nadie termina en el mismo universo.**

Juego 3D de mundo abierto sobre multiversos y viajes en el tiempo, donde una IA genera,<br>
a partir de tus decisiones, un mundo **único y persistente** para cada jugador.

[![CI](https://github.com/ahiram1701/dreamers-space-world/actions/workflows/ci.yml/badge.svg)](https://github.com/ahiram1701/dreamers-space-world/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/ahiram1701/dreamers-space-world?include_prereleases&label=release)](https://github.com/ahiram1701/dreamers-space-world/releases)
[![Godot](https://img.shields.io/badge/Godot-4.7-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![IA](https://img.shields.io/badge/IA-Ollama%20Cloud-black)](https://ollama.com)
[![Licencia](https://img.shields.io/badge/licencia-todos%20los%20derechos%20reservados-lightgrey)](LICENSE)

</div>

---

## ✨ La idea

Todos los jugadores descargan el mismo juego y empiezan con la misma vida: una **persona común** en un pueblo costero del presente. Pero cada conversación, cada decisión y cada palabra que escribes queda registrada. A partir de ahí, la IA **crea contenido nuevo y permanente**: personas, lugares, objetos y, más adelante, épocas y universos enteros.

Tras unas horas de juego, tu copia del juego ya no se parece a la de nadie más.

## 🧠 Principio de diseño: *la IA diseña, el motor construye*

Un modelo de lenguaje no puede generar en tiempo real modelos 3D ni código fiable, pero sí puede **diseñar contenido como datos**:

1. El juego trae una **biblioteca de piezas** ([`data/archetypes.json`](data/archetypes.json)): biomas, tipos de cuerpo, emociones, efectos de objetos…
2. La IA devuelve **definiciones JSON** que combinan esas piezas, limitadas por un *JSON schema*.
3. Un **validador** comprueba cada definición y, si algo falla, se lo devuelve a la IA para que se corrija sola.
4. El motor la construye y la guarda en el **mundo persistente del jugador**.

```mermaid
flowchart LR
    J([Jugador]) -->|elige o escribe| SD[StoryDirector]
    SD -->|prompt + memoria + perfil| AI[AIClient<br/>Ollama Cloud]
    AI -->|JSON| V{ContentValidator}
    V -->|errores| AI
    V -->|válido| DB[(WorldDB<br/>mundo del jugador)]
    V -.->|2 fallos| FB[Contenido de respaldo]
    DB --> M[NPCMemory · PlayerProfile]
    M --> SD
```

Si la IA no está disponible, el juego usa contenido de respaldo y **nunca se queda bloqueado**.

## 🎮 Estado actual

| | Funcionalidad |
|---|---|
| ✅ | Cliente de Ollama Cloud con salida estructurada, reintentos y modo *mock* sin red |
| ✅ | Validación de entidades (PNJs, lugares, objetos, turnos de diálogo) con autocorrección |
| ✅ | Mundo persistente por jugador, con el origen de cada entidad registrado |
| ✅ | **Acto 0 — Bahía de las Horas**: pueblo 3D, jugador en tercera persona, 3 vecinos |
| ✅ | Conversaciones generadas por IA con opciones **o texto libre** |
| ✅ | Memoria de PNJs (hechos, relación) y perfil del jugador inferido de sus decisiones |
| ✅ | **El Despertar** (ciencia ficción): la IA elige el origen científico de tu Ancla según cómo jugaste, con canon permanente y una decisión que ramifica la historia |
| ✅ | Árbol de líneas temporales, energía, inestabilidad y saltos con el Ancla (<kbd>T</kbd>) |
| ✅ | **El campo** alrededor del pueblo: caminos, praderas con flores, la granja con animales, el lago (se pesca), el campamento, las ruinas, el mirador y la cabaña del pescador |
| ✅ | **Música de verdad** (CC0) que cambia según dónde estés: pueblo de día y de noche, campo, cafetería, planetas, espacio y peligro |
| ✅ | **Naves por dentro**: vas en la cabina (vista de cabina con <kbd>V</kbd>), con pasajeros que viajan contigo a otros planetas; piloto automático y crucero que frena |
| ✅ | **Mundos generados**: cada salto a lo desconocido crea un lugar 3D nuevo (terreno, cielo, gravedad, balizas) con sus habitantes |
| ✅ | **Mundos variados**: ciudades y pueblos con el estilo de su época, estaciones espaciales entre estrellas, ruinas, vegetación, cristales, lava, océanos y zonas de anomalía |
| ✅ | **Misiones generadas** en cada mundo, ancladas a lugares, personas y objetos reales |
| ✅ | **Hilo principal**: reúne 5 fragmentos de coordenadas y sigue la transmisión hasta su origen |
| ✅ | **Final** escrito para tu partida, con 3 desenlaces, epílogo y créditos con el resumen de tu multiverso |
| ✅ | Inventario y objetos usables, inestabilidad con fallos visuales, desanclaje y recuperación |
| ✅ | Siguiente destino pregenerado en segundo plano, túnel de salto y sonido ambiental procedural |
| ✅ | **Lo que se dice, pasa**: los PNJs dan, prestan, reciben, acompañan, curan, encargan favores y revelan lugares de verdad |
| ✅ | **Hacer algo** (<kbd>F</kbd>): describe cualquier acción y la ves pasar paso a paso (caminar, gestos, usar cosas) mientras la gente reacciona |
| ✅ | Ciclo de día y noche, rutinas de los vecinos, diario y encargos |
| ✅ | **Tu personaje hace lo que escribes**: talar, construir, reparar, cavar, sentarse, dormir… y el mundo cambia (árboles talados, balsas, hogueras) |
| ✅ | Edificios con interior, barcas que se manejan, nadar, dormir hasta la mañana; todo es sólido |
| ✅ | PNJs coherentes: si dicen que se van o se encierran, lo hacen, y solo recuerdan lo que pasó de verdad |
| ✅ | Cámara con zoom y primera persona, mando, pasos y sonidos del mundo |
| ✅ | **Crea tu personaje** (nombre, sexo, piel, peinado, pelo, altura, complexión, ropa); los ajustes se aplican al momento |
| ✅ | **Familias en sus casas** que duermen, cocinan y comen según la hora; quien ves entrar, está dentro |
| ✅ | **Ropa, tienda y peluquería**: tu ropa es tuya, te mojas con la lluvia, te ensucias trabajando y te duchas |
| ✅ | **Abarrotes, fonda, farmacia y ferretería** con horario y precios; en la fonda te sirven en la mesa |
| ✅ | **Casas por cuartos y de dos plantas**, fachadas con detalle y ventanas que se encienden si hay alguien despierto |
| ✅ | **Vida real**: hambre, sed, descanso e higiene, dinero (dólares), tiempo atmosférico y días de la semana |
| ✅ | **Celular**: mensajes y llamadas con la gente (la IA contesta), banco y mapa con destino |
| ✅ | **Trabajo** con horario y sueldo, retrasos, faltas y despido |
| ✅ | **Crear e inventar**: objetos con uso real y construcciones con forma y función (luz, baúl, radio…) |
| ✅ | Transeúntes, vecinos que vuelven a casa de noche, sonido ambiente y música |
| ✅ | **La IA crea gente y sitios** que se quedan en tu mundo cuando lo que haces lo pide |
| ✅ | **El pueblo vive**: actividades, testigos, rumores y charlas entre vecinos |
| ✅ | Interfaz nueva: HUD mínimo, consejos de primera vez, Cuaderno, conversaciones de cine |
| ✅ | Animación procedural natural (locomoción, 20+ gestos, emociones, herramientas en la mano) |
| ✅ | Modelos 3D CC0 animados, mar con olas, hierba con viento e iluminación con SSAO, glow y niebla |
| ✅ | Menú de pausa, ajustes (IA, ratón, volumen, calidad gráfica, personaje) y gestión de partidas |
| ✅ | **Agente creador**: con <kbd>F</kbd> («construyo un carrito», «pongo un farol que se encienda si llueve») la IA trabaja con herramientas —mira, busca entre 299 modelos, crea piezas, les da comportamientos y reglas, revisa y corrige— y lo creado se queda en tu mundo |
| ✅ | **Vehículos**: coches de verdad (Car Kit de Kenney), moto, bici y lancha con física real, marchas, gasolina, dueño, motor que suena, choques que abollan y atropellos con consecuencias; pasajeros; tráfico por la calle; y lo que inventa la IA con ruedas y motor también se conduce |
| ✅ | **Mundo sin borde**: el terreno sigue por trozos a tu alrededor (colinas, montañas, mar con islas), en el pueblo y en los planetas |
| ✅ | **Naves y espacio**: despega desde la plataforma, vuela por tu sistema solar (planetas, estación y asteroides sólidos) y aterriza en otros planetas, junto a tu nave |
| ✅ | **Coherencia**: nombres y oficios que casan, el pueblo se conoce, ropa por prendas que cambia con el clima y que la IA conoce, y lo que un PNJ narra que hace, lo hace |
| ✅ | **Las manos**: coge, lleva, lanza y empuja lo que está suelto (sillas, cajas, el sofá), y se queda donde lo dejas; la nevera, el horno, los grifos, las cortinas, la chimenea y la luz se usan; nada invisible te frena |
| ✅ | **Interfaz clara**: letra fácil de leer (Atkinson Hyperlegible), pantalla de carga con barra, avisos con la tecla o el botón del mando de verdad, mando y Esc en todos los menús, pausa que lo para todo, ajustes con vista previa y errores de la IA en palabras de jugador |

## 🚀 Jugar

### Descargar
En **Windows**, descarga `DreamersSpaceWorld-Setup-vX.Y.Z.exe` desde [Releases](https://github.com/ahiram1701/dreamers-space-world/releases) y ábrelo.
- Se instala sin pedir permisos de administrador y deja accesos en el menú Inicio y, si quieres, en el escritorio.
- Se desinstala desde *Aplicaciones instaladas*.

También hay un zip portable para Windows y otro para **Linux**: descomprímelo y ejecuta `DreamersSpaceWorld`.

### Actualizaciones automáticas
Desde la **v0.2.0**, el juego comprueba al arrancar si hay una versión estable nueva en GitHub Releases. Si la hay, el menú muestra **Actualizar**: el juego descarga la versión nueva, verifica su SHA-256, se reemplaza y se reinicia. **Tus mundos y ajustes se conservan**, porque viven en la carpeta de usuario y no junto al ejecutable. Puedes desactivarlo en *Ajustes → Buscar actualizaciones*.

> Si instalas el juego en una carpeta protegida (p. ej. `Program Files`), *Actualizar* abre la página de descarga. Las versiones `-alpha`/`-beta` nunca se ofrecen como actualización.

### Desde el código
1. Instala [Godot 4.7.2](https://godotengine.org/download) (versión estándar), por ejemplo con `winget install --id GodotEngine.GodotEngine --version 4.7.2 -e`.
2. Clona el repositorio y abre `project.godot`.
3. Pulsa <kbd>F5</kbd>.

### Configurar la IA
1. Crea una API key en [ollama.com](https://ollama.com) (Ollama Cloud).
2. En el menú, abre **Ajustes de IA**, pega la key y pulsa *Guardar ajustes*.
3. Si no tienes key, marca **Modo mock** para jugar con respuestas predefinidas.

> 🔒 La key se guarda **cifrada y ligada a tu equipo** en la carpeta de usuario de Godot (`user://`). Nunca entra en el repositorio.

### Controles
| Acción | Tecla |
|---|---|
| Moverse / correr / pasear | <kbd>W</kbd><kbd>A</kbd><kbd>S</kbd><kbd>D</kbd> (paso vivo) / <kbd>Shift</kbd> correr (gasta el aliento; sin aliento, se anda) / <kbd>Alt</kbd> pasear despacio (en el mando, el stick a medias) |
| Saltar | <kbd>Espacio</kbd> (~1 m; suéltala antes para un salto corto) |
| Cámara / acercar y alejar | Ratón / rueda (al mínimo, primera persona) |
| Hablar / recoger / entrar / sentarse / subir a una barca, un coche o una nave | <kbd>E</kbd> (lo que tienes delante, indicado abajo en pantalla) |
| Conducir | <kbd>W</kbd><kbd>S</kbd> acelerar y frenar (o los gatillos del mando), <kbd>A</kbd><kbd>D</kbd> volante, <kbd>Espacio</kbd> freno de mano, <kbd>H</kbd> claxon, <kbd>Shift</kbd> turbo (solo deportivos, carreras y patrullas); un coche volcado se endereza con <kbd>E</kbd> |
| Pilotar una nave | Apuntas con el ratón; <kbd>W</kbd><kbd>S</kbd> empujar, <kbd>A</kbd><kbd>D</kbd> de lado (en el espacio, alabear), <kbd>Espacio</kbd> sube y <kbd>Ctrl</kbd>/<kbd>Q</kbd> baja, <kbd>Shift</kbd> potencia o crucero, <kbd>V</kbd> vista de cabina; en el espacio <kbd>X</kbd> frena en seco, <kbd>M</kbd> mapa del sistema, <kbd>Tab</kbd> elige destino, <kbd>G</kbd> piloto automático y <kbd>Z</kbd> la asistencia de vuelo |
| Pescar | <kbd>E</kbd> en el muelle o el lago con una caña, y otra vez <kbd>E</kbd> cuando pica |
| Leer un letrero, examinar algo, tomar una cosa pequeña | <kbd>E</kbd> delante («Leer», «Examinar», «Tomar») |
| En una mesa de la cafetería | <kbd>E</kbd> «Llamar a la mesera» para pedir; en la carta se piden varias cosas y «Listo» |
| Elegir respuesta en un diálogo | <kbd>1</kbd>–<kbd>4</kbd> |
| Hacer algo (acción libre), también dentro de la nave y en el espacio | <kbd>F</kbd> |
| Ancla (saltar) | <kbd>T</kbd> |
| Cuaderno: objetos, encargos, diario y personas | <kbd>I</kbd> |
| Celular | <kbd>C</kbd> |
| Pantalla completa | <kbd>F11</kbd> |
| Pausa | <kbd>Esc</kbd> |

Con mando: stick izquierdo para moverse, derecho para la cámara, <kbd>A</kbd> saltar, <kbd>X</kbd> interactuar, <kbd>Y</kbd> hacer algo, <kbd>LB</kbd> Ancla, <kbd>Back</kbd> inventario, <kbd>RB</kbd> celular y <kbd>Start</kbd> pausa.

## 🏗️ Arquitectura

| Autoload | Responsabilidad |
|---|---|
| [`Settings`](autoload/Settings.gd) | API key cifrada, modelo, idioma y modo mock |
| [`AIClient`](autoload/AIClient.gd) | `POST /api/chat` a Ollama Cloud con *JSON schema* y reintentos |
| [`ContentValidator`](autoload/ContentValidator.gd) | Única fuente de verdad del formato de cada entidad: valida y genera el schema |
| [`WorldDB`](autoload/WorldDB.gd) | El mundo único de cada jugador (`user://worlds/<id>/`) |
| [`ContentGenerator`](autoload/ContentGenerator.gd) | IA → validar → autocorregir → respaldo → guardar |
| [`StoryDirector`](autoload/StoryDirector.gd) | Conversaciones turno a turno con los PNJs |
| [`NPCMemory`](autoload/NPCMemory.gd) | Lo que cada PNJ recuerda del jugador |
| [`PlayerProfile`](autoload/PlayerProfile.gd) | Carácter del jugador inferido de cómo juega |
| [`Updater`](autoload/Updater.gd) | Busca versiones estables en GitHub Releases y se actualiza con un clic |
| [`GameState`](autoload/GameState.gd) | Salud, energía, inestabilidad, fragmentos, compañero y final |
| [`TimelineManager`](autoload/TimelineManager.gd) | Árbol de líneas temporales (muchos mundos: nada se reescribe) |
| [`Travel`](autoload/Travel.gd) | Saltos, generación de mundos y pregeneración en segundo plano |
| [`Inventory`](autoload/Inventory.gd) / [`Quests`](autoload/Quests.gd) | Objetos usables, préstamos y misiones generadas |
| [`Actions`](autoload/Actions.gd) / [`Journal`](autoload/Journal.gd) | Hace real lo que la IA decide (dar, acompañar, curar…) y el diario |
| [`WorldClock`](autoload/WorldClock.gd) | Hora del mundo, día y noche |
| [`Controls`](autoload/Controls.gd) | Acciones de control (teclado, ratón y mando) |
| [`UITheme`](autoload/UITheme.gd) | Aspecto de toda la interfaz (fuente, colores, botones, paneles) |
| [`Body`](autoload/Body.gd) / [`Wallet`](autoload/Wallet.gd) | Necesidades del cuerpo y dinero |
| [`Phone`](autoload/Phone.gd) / [`Jobs`](autoload/Jobs.gd) | Celular (contactos, mensajes, llamadas) y trabajo |

Escenas y mundo: [`LocationScene`](scenes/common/LocationScene.gd) (lo común al pueblo y a los mundos generados: interactuar, conversar, lo que hacen los PNJs), [`ActionPerformer`](scripts/world/ActionPerformer.gd) (representa paso a paso lo que escribes con F), [`InteractionSystem`](scripts/world/InteractionSystem.gd) (con qué interactúa E), [`TownLife`](scripts/world/TownLife.gd) (actividades, testigos, rumores y charlas), [`Weather`](scripts/world/Weather.gd) (el tiempo), [`HumanoidRig`](scripts/npc/HumanoidRig.gd) (animación por código), [`InteriorManager`](scripts/world/InteriorManager.gd) e [`InteriorBuilder`](procgen/InteriorBuilder.gd) (edificios por dentro), [`Boat`](scripts/world/Boat.gd), [`Interactable`](scripts/world/Interactable.gd) y [`Decor`](scripts/world/Decor.gd) (agua, hierba, farolas y lo que construye el jugador).

```
assets/        Modelos 3D CC0 (ver assets/CREDITS.md)
autoload/      Sistemas globales (IA, mundo, memoria, narrativa)
data/          Reglas del multiverso, piezas, PNJs base y contenido de respaldo
scenes/        Menú principal, Acto 0, UI y herramientas de desarrollo
procgen/       Terreno, decoración y elección de modelos por arquetipo
scripts/       Jugador, PNJs (animación por código), entorno y día/noche
shaders/       Agua, suelo y hierba
tests/         Pruebas unitarias y smoke test
.github/       CI y publicación automática
```

## 🧪 Pruebas

```bash
godot --headless --import --path .
godot --headless --path . -s tests/test_validator.gd   # pruebas del validador
godot --headless --path . -s tests/test_semver.gd      # pruebas de versiones (actualizador)
godot --headless --path . -s tests/test_awakening_flow.gd  # El Despertar y los saltos
godot --headless --path . -s tests/test_full_game.gd   # partida completa: misiones, fragmentos y final
godot --headless --path . -s tests/test_actions.gd     # lo que los PNJs aceptan hacer pasa de verdad
godot --headless --path . -s tests/test_interaction.gd # E elige lo que tienes delante y a la vista
godot --headless --path . -s tests/test_collision.gd   # nada sólido se atraviesa
godot --headless --path . -s tests/test_life.gd        # cuerpo, dinero y lo que crea la IA
godot --headless --path . -s tests/test_town_life.gd   # testigos y rumores
godot --headless --path . -s tests/test_routine.gd     # celular, trabajo y construir
godot --headless --path . -s tests/test_layout.gd      # todo cabe en pantallas de 1024×576 a 1920×1080
godot --headless --path . -s tests/test_save.gd        # guardado agrupado, atómico y con copia
godot --headless --path . -s tests/test_people.gd      # guiarte a un sitio, cruzar puertas, celular coherente
godot --headless --path . -s tests/test_settings_live.gd  # ajustes y aspecto aplicados en plena partida
godot --headless --path . -s tests/test_unstuck.gd     # nunca atrapado al salir de un edificio
godot --headless --path . -s tests/test_homes.gd       # familias en sus casas, visitas y vecinos que duermen en casa
godot --headless --path . -s tests/test_wardrobe.gd    # ropa, tienda, peluquería, lluvia, suciedad y cuerpo
godot --headless --path . -s tests/test_fixes065.gd    # faro, rumores, dormir con F, linterna, vías, objetivo
godot --headless --path . -s tests/test_shops.gd       # abarrotes, fonda, farmacia y ferretería
godot --headless --path . -s tests/test_buildings.gd   # cuartos, escalera, segundo piso y ventanas
godot --headless --path . -s tests/test_doors.gd       # tocar, invitar a pasar, negocios cerrados, forzar
godot --headless --path . -s tests/test_fixes066.gd    # compras completas, acotaciones, techo, malla de navegación
godot --headless --path . -s tests/test_coherence.gd   # nombres y oficios, el pueblo se conoce, ropa real, entorno, acciones que se hacen
godot --headless --path . -s tests/test_agent.gd       # el agente creador: herramientas, errores que corrige, guardado
godot --headless --path . -s tests/test_vehicles.gd    # coches, bici, tráfico, robo, nave, espacio y reglas
godot --headless --path . -s tests/test_world_edges.gd # el mundo sin borde: terreno por trozos y mar sin fin
godot --headless --path . -s tests/test_realism.gd     # atropellos, choques, pasajeros, mesero, cama ajena, faro, IA sin inventos
godot --headless --path . -s tests/test_space_flight.gd # la nave por dentro, pasajeros, crucero que frena, choques, piloto automático
godot --headless --path . -s tests/test_stairs.gd       # la escalera del faro sin techo encima y escaleras a la planta de arriba
godot --headless --path . -s tests/test_no_glare.gd     # sin destellos, estrellas en el cielo, música y el campo con sus sitios
godot --headless --path . -s tests/test_f_travel.gd     # F: dormir en tu cama, «súbete al auto», volver al pueblo en tu nave
godot --headless --path . -s tests/test_physics_body.gd # escalones sin saltar, daño por caída, bici y moto, restos de choque
godot --headless --path . -s tests/test_service.gd      # la cafetería: varios pedidos, vaso o plato, mesera sin atorarse, llamarla
godot --headless --path . -s tests/test_interact.gd     # leer, examinar, tomar, la nevera, 3 plantas y balcón, cúpulas, guiar
godot --headless --path . -s tests/test_fixes010.gd     # 3:33 en el faro, dormir bien, escalera de caracol, balcón, rocas sólidas, mapa y cabina
godot --headless --path . -s tests/test_f_more.gd       # F: encender la tele, ir en coche, comprar, llamar, aprender
godot --headless --path . -s tests/test_fixes011.gd     # textos sin cortar, hora de 12 h, encargos con hora, desconocidos, el mundo manda, choza y barcas, necesidades
godot --headless --path . -s tests/test_fixes012.gd     # escenas fieles, sin bloqueos, PNJ sin empalmarse, edificios, animales, ciudad, economía y sociedad
godot --headless --path . -s tests/test_cruise012.gd     # el crucero espacial frena ante planetas y lunas
bash tests/smoke.sh                                    # arranca las escenas y busca errores de script
```

La [CI](.github/workflows/ci.yml) ejecuta todo esto en cada push y en cada pull request.

## 📦 Publicar una versión

```bash
git tag v0.2.0
git push origin v0.2.0
```

El workflow de [release](.github/workflows/release.yml) pasa las pruebas, exporta las builds de Windows y Linux con Godot y publica una Release en GitHub. Los tags con sufijo (`-alpha`, `-beta`, `-rc`) se publican como *pre-release*.

## 📄 Licencia

© 2026 ahiram1701. **Todos los derechos reservados.** El código se publica solo para consulta; consulta [LICENSE](LICENSE).

Los modelos 3D de `assets/models/` son de [Quaternius](https://quaternius.com) con licencia CC0 (dominio público); ver [assets/CREDITS.md](assets/CREDITS.md).
