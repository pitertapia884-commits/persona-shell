# Persona Shell — Alpha 0.0.2 (application prototype)

Este paquete reemplaza el prototipo visual anterior. Es una base de interfaz Qt 6/QML,
de pantalla completa y navegable con teclado. No modifica Niri ni su configuración.

## Dependencias
- Qt 6 Base
- Qt 6 Declarative / Qt Quick
- qmake6
- make

## Compilar en Arch Linux (fish)
```fish
cd ~/persona-shell-alpha-002
qmake6 PersonaShell.pro
make -j2
./persona-shell
```

## Controles
- Flecha arriba / abajo: cambiar selección.
- Enter: abrir sección.
- Escape: volver al menú; desde el menú cierra la shell.
- También puedes seleccionar una sección con el ratón.

## Estado real de esta entrega
- Rehecha la composición visual: planos diagonales, paleta azul/cian, acento rosa,
  tipografía inclinada y grande, formas abstractas superpuestas y trazos ambientales.
- Navegación funcional entre las cinco secciones.
- Las secciones internas son marcadores visuales por ahora; no se presentan como
  funciones de sistema ya implementadas.
- La detección y lanzamiento de aplicaciones, integración con Niri y servicios
  de sistema no están incluidos en esta revisión visual.
- El código no escribe ni modifica `~/.config/niri`.
