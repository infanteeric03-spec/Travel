# Travel

Mapa animado de viajes: convierte las fotos de un viaje en una ruta animada sobre el mapamundi y en un video.

## Qué hace

- Lee la fecha y la ubicación de fotos sueltas, de un `.zip` o de una exportación de Google Takeout.
- Agrupa las fotos en paradas, pone nombre a cada ciudad y dibuja el recorrido.
- Permite corregir fechas, lugares y transporte, unir paradas y mover, añadir o eliminar fotos.
- Crea paradas sobre la marcha con la ubicación actual del teléfono.
- Admite fotos hechas durante un trayecto y lugares sin fotos.
- Muestra todas las fotos de cada parada, a pantalla completa, con zoom y pase de diapositivas.
- Opcionalmente, el vehículo sigue la carretera real entre paradas, con o sin calles de fondo.
- Graba el resultado en video horizontal o vertical.

**Privacidad:** las fotos, fechas y ubicaciones se procesan y se guardan solo en el navegador de cada persona. No se envían a ningún servidor. La página no carga nada de otros sitios, salvo que se elija ver los trayectos por carretera: entonces se envían las coordenadas aproximadas de las paradas al servicio de rutas de FOSSGIS, que las guarda en su registro, y, con las calles de fondo, OpenStreetMap recibe qué zonas se muestran. Las fotos nunca se envían, salvo las que quien administra la web decida compartir con PIN, que se suben cifradas.

## Usarla

Es una web estática, sin instalación ni compilación. Sirve la carpeta con cualquier servidor web, por ejemplo:

```
python3 -m http.server 8000
```

y abre `http://localhost:8000`. No funciona abriendo `index.html` con doble clic, porque el navegador bloquea la lectura de los mapas.

Para ponerla en línea con GitHub Pages: **Settings → Pages → Deploy from a branch → main → / (root)**.

## Archivos

| Archivo | Contenido |
|---|---|
| `index.html` | Toda la aplicación |
| `mundo.json` | Contornos de los países |
| `detalle.csv` | Costas detalladas, para el zoom |
| `sw.js` | Permite abrir la app sin conexión |
| `ciudades.csv` | Nombres y coordenadas de ciudades |
| `librerias/` | zip.js, exifr y las tipografías Overpass, Instrument Sans y Bricolage Grotesque, con sus licencias |

## Copias de viajes

**Guardar** descarga `mi-viaje.json`, que contiene fotos en pequeño y ubicaciones. No lo subas a este repositorio; está excluido en `.gitignore`.

## Compartir con enlace y PIN

Quien administra la web puede compartir un viaje en modo solo lectura. Las fotos se cifran en el navegador (AES-GCM) con una clave que sale del enlace y del PIN; el servidor solo guarda datos que no puede leer. Hay límite de intentos y caducidad.

El servicio está en `servicio/`: una función y tablas de Supabase. Solo pueden compartir los dispositivos activados con un código de un solo uso. Para desactivarlo, deja vacía la constante `SHARE` de `index.html`.

## Créditos

Mapa de calles: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright), según su [política de uso de teselas](https://operations.osmfoundation.org/policies/tiles/). La dirección del servicio está en la constante `TILES` de `index.html`.

Rutas por carretera: [OSRM](https://project-osrm.org) en el servidor de [FOSSGIS](https://routing.openstreetmap.de/about.html), con datos ODbL. Admite como máximo una petición por segundo y no permite un uso intensivo; la app respeta ese ritmo y guarda cada ruta. La dirección está en la constante `ROUTER`.

Mapas de [Natural Earth](https://www.naturalearthdata.com). Ciudades de [GeoNames](https://www.geonames.org), con licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
