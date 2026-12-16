# Pintar y Crear Niveles

Juego de plataformas para Android (Flutter) donde **dibujas los niveles con crayones** y los juegas al instante con Coco, la mapache.

| Crayón | Qué es al jugar |
|---|---|
| Negro | Suelo |
| Rojo | Peligro (toca y pierdes) |
| Verde | Trampolín |
| Azul | Objeto con física (cae, rueda, se empuja) |
| Amarillo | Monedas |
| Naranja | Meta |

- **Aventura**: 10 niveles que se abren en orden (se pueden copiar a "Mis niveles" para editarlos).
- **Mis niveles**: crear, editar, probar, duplicar, compartir código.
- **Buscar por número**: cada nivel publicado recibe un número (#1, #2…) y cualquiera lo juega escribiendo ese número. Usa Supabase: ejecutar `supabase/esquema.sql` y poner URL y clave publicable en `lib/config.dart`.

Física con [forge2d](https://pub.dev/packages/forge2d) 0.14 (Box2D en Dart puro).

El APK lo compila GitHub Actions (`.github/workflows/apk.yml`) y queda en Releases.
