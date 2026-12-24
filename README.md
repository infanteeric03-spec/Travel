# Travel

Mapa animado de viajes: convierte las fotos de un viaje en una ruta animada sobre el mapamundi y en un video.

## Qué hace

- Lee la fecha y la ubicación de fotos sueltas, de un `.zip` o de una exportación de Google Takeout.
- Agrupa las fotos en paradas, pone nombre a cada ciudad y dibuja el recorrido.
- Permite corregir fechas, lugares y transporte, unir paradas y mover, añadir o eliminar fotos.
- Admite fotos hechas durante un trayecto y lugares sin fotos.
- Muestra opcionalmente un mapa de calles al acercarse a las paradas.
- Graba el resultado en video horizontal o vertical.

**Privacidad:** las fotos, fechas y ubicaciones se procesan y se guardan solo en el navegador de cada persona. No se envían a ningún servidor. La página no carga nada de otros sitios, salvo que se active el mapa de calles: entonces OpenStreetMap recibe qué zonas se muestran, pero nunca las fotos.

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
| `ciudades.csv` | Nombres y coordenadas de ciudades |
| `librerias/` | zip.js, exifr y la tipografía Overpass, con sus licencias |

## Copias de viajes

**Guardar viaje** descarga `mi-viaje.json`, que contiene fotos en pequeño y ubicaciones. No lo subas a este repositorio; está excluido en `.gitignore`.

## Créditos

Mapa de calles: © colaboradores de [OpenStreetMap](https://www.openstreetmap.org/copyright), según su [política de uso de teselas](https://operations.osmfoundation.org/policies/tiles/). La dirección del servicio está en la constante `TILES` de `index.html`.

Mapas de [Natural Earth](https://www.naturalearthdata.com). Ciudades de [GeoNames](https://www.geonames.org), con licencia [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
