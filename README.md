# Persona Shell — Alpha 0.0.2 (application prototype)

Base Qt 6/QML a pantalla completa para probar la experiencia Persona 3 Reload. No modifica Niri ni su configuración.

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
- Flecha arriba / abajo: navegar por el menú o la lista.
- Escribir: filtrar aplicaciones en tiempo real.
- Enter: abrir una sección o ejecutar la aplicación seleccionada.
- Escape: volver al menú; desde el menú cierra la shell.

## Estado de esta entrega
- Pantalla principal Persona 3 Reload con cinco secciones y navegación por teclado.
- Aplicación: lectura de entradas `.desktop` desde ubicaciones de usuario y del sistema, categorías automáticas, búsqueda insensible a mayúsculas y diacríticos, vista previa con icono y lanzamiento mediante Enter.
- Sistema, Archivos, Config y Sesión siguen siendo marcadores visuales.
- La integración completa con Niri, favoritos y organización manual siguen pendientes.
- El código no escribe ni modifica `~/.config/niri`.

La implementación todavía necesita compilación y prueba en el equipo real antes de considerarse validada.
