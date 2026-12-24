[English](README.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [हिन्दी](README.hi.md) · [Español](README.es.md) · [العربية](README.ar.md) · [Français](README.fr.md)

# Spacer — Mantenga el Mac despierto mientras trabaja · Disco, CPU y memoria

**[Descargar DMG listo para usar](https://github.com/cnc-club/MacOS-Spacer/releases/download/v0.4.0/Spacer-0.4.0-macOS-arm64.dmg)** · Apple Silicon · macOS 14+

**Función principal: el Mac permanece despierto mientras las sesiones locales de Codex están trabajando. Al terminar la última tarea, se libera la prevención del reposo.** No cuentan las tareas programadas, los chats inactivos ni el trabajo terminado o interrumpido. Gratis y de código abierto, sin anuncios, suscripción ni cuenta.

Spacer reúne el analizador de disco MacOS-Spacer, el monitor de procesos Pulse y el motor de reposo de RedEyes en una aplicación nativa SwiftUI. Interfaz en inglés, ruso, chino simplificado, hindi, español, árabe y francés; el árabe usa disposición de derecha a izquierda.

## Mantener despierto durante sesiones activas

Abra **Mantener despierto** y active la opción para sesiones activas. Funciona desde cualquier pestaña y está desactivada inicialmente. El inicio de sesión automático es opcional.

Para cerrar la tapa del MacBook, copie la app a Aplicaciones, configure el servicio opcional y apruebe la solicitud de administrador de macOS. Espere a **Listo — puede cerrar la tapa**. Sin el servicio solo se evita el reposo por inactividad. Desactivar la función, cerrar la última ventana o salir de Spacer libera sus solicitudes; otras apps aún pueden impedir el reposo.

Mantenga el Mac ventilado y fuera de bolsas mientras trabaja. Con temperatura crítica o batería al 10% o menos sin enchufar, se permite el reposo. El servicio restaura su cambio al desconectarse el cliente o caducar su permiso temporal. Elimine el servicio desde la app antes de desinstalarla. Las actualizaciones pueden requerir repetir la configuración.

![Mantener despierto, con datos de ejemplo](docs/screenshots/stay-awake-es.png)

## Disco y procesos

- Espacio libre y tamaños de carpetas en ubicaciones accesibles, también fuera de la carpeta personal.
- Árbol desde la raíz, rutas pulsables y gráfico circular de dos niveles.
- Búsqueda por nombre o ruta, orden por tamaño y sugerencias de limpieza explicadas. La Papelera requiere confirmación.
- Aplicaciones agrupadas o procesos individuales, ordenados por CPU o memoria RSS; búsqueda por nombre, PID o ruta.
- Descripción de servicios conocidos y consejos de salida. Solo se solicita una salida normal tras confirmar; no hay cierre forzado ni automático de servicios del sistema.

CPU procede del muestreo o promedio de macOS `ps`; 100% equivale a un núcleo lógico. RSS no es la huella ni la presión de memoria de Monitor de Actividad. La memoria compartida puede contarse varias veces y pueden faltar auxiliares externos al paquete de la app. Los tamaños de disco son lógicos: APFS, compresión y archivos en la nube afectan al espacio recuperado. Las sugerencias se basan en ubicación y antigüedad, sin probar que un archivo sea innecesario. No busca duplicados ni garantiza acelerar el Mac. Solo mueve a la Papelera archivos permitidos dentro de la carpeta personal y nunca la vacía.

## Descargar y ejecutar

Abra **Spacer-0.4.0-macOS-arm64.dmg** y ejecute Spacer.app directamente, o cópiela a Aplicaciones. No necesita Swift, Xcode ni Terminal. [Versiones de GitHub](https://github.com/cnc-club/MacOS-Spacer/releases). Requiere **Apple Silicon (M1 o posterior) y macOS 14+**. Está firmada localmente, sin notarización de Apple; macOS puede pedir permiso para abrirla.

Las carpetas protegidas pueden necesitar Acceso total al disco en Ajustes del Sistema → Privacidad y seguridad. El monitor de procesos no necesita administrador; la instalación opcional del servicio de tapa sí.

## Privacidad y límites

Lee solo metadatos de estado y bloqueos de trabajo de las bases locales de Codex, sin títulos ni mensajes, y no los sube. El formato interno puede cambiar: si falta el estado, se informa y se libera el reposo tras seis segundos de gracia. No detecta comandos arbitrarios de Terminal, tareas remotas ni otras apps de IA.

[Compilar y probar](README.md#build-from-source) · [Guía de traducción](docs/LOCALIZATION.md). Proyecto principal bajo [MIT](LICENSE); componentes de RedEyes bajo [0BSD](Sources/Spacer/Resources/Notices/RedEyes-0BSD.txt). Copyright © 2026 Nick. Sin afiliación con Apple.
