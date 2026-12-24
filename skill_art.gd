extends RefCounted
# Compact 64-unit silhouettes. Rasterize once at startup, then reuse on the belt.
const ART={
 "Сечение":["b44d23","M7 56 Q46 27 50 6 Q54 37 7 56 M12 11 L43 42 L36 48 L9 17 Z M30 51 L48 33 L51 36 L33 54 Z M44 46 L55 53 L52 57 L42 49Z"],
 "Таран":["ae672c","M6 17 L25 31 L6 46 L13 31 Z M21 13 L45 31 L21 50 L31 31 Z M45 6 L57 13 L57 50 L45 57 L50 31Z"],
 "Защита":["446985","M32 5 L55 14 L52 38 Q48 50 32 59 Q16 50 12 38 L9 14 Z M32 12 L16 18 L19 37 L32 51Z"],
 "Перевязка":["a6844f","M6 43 L43 6 Q51 6 58 20 L20 58 Q9 57 6 43 Z M20 32 L32 44 L44 32 L32 20 Z M25 32 L32 25 L39 32 L32 39Z"],
 "Выстрел":["39765d","M7 12 Q43 19 52 57 L12 52 Z M12 20 L17 47 L45 52 Z M6 56 L9 45 L14 45 L42 17 L37 14 L58 6 L50 27 L46 21 L18 49 L18 54 Z"],
 "Веер":["468173","M30 54 L30 19 L24 21 L32 4 L40 21 L34 19 L34 54Z M27 55 L11 29 L6 34 L5 16 L22 24 L15 26 Z M37 55 L49 26 L42 24 L59 16 L58 34 L53 29Z"],
 "Капкан":["9b5938","M5 19 L17 26 L17 17 L27 30 L16 33 L26 43 L38 43 L48 33 L37 30 L47 17 L47 26 L59 19 Q60 47 36 50 L36 56 L28 56 L28 50 Q4 47 5 19Z"],
 "Огнешар":["ce4320","M42 5 Q40 17 38 21 L56 9 Q54 21 45 29 L59 22 Q52 50 32 56 C11 63 0 42 13 27 Q20 19 42 5Z M31 26 C10 35 13 52 28 50 Q42 47 42 33 L30 40 Z"],
 "Лёд":["308ab1","M32 3 L45 29 L32 57 L19 29Z M32 14 L32 46 L40 29Z M6 18 L16 30 L23 52 L10 40Z M58 18 L54 40 L41 52 L48 30Z"],
 "Лечение":["22855a","M25 10 H39 V25 H54 V39 H39 V54 H25 V39 H10 V25 H25 Z M9 5 L12 10 L17 12 L12 14 L9 20 L7 14 L2 12 L7 10Z M52 42 L55 48 L61 51 L55 53 L52 60 L49 53 L43 51 L49 48Z"],
 "Барьер":["7656b0","M32 4 A28 28 0 1 1 31.9 4 M32 10 A22 22 0 1 0 32.1 10 M32 13 L36 28 L50 32 L36 36 L32 51 L28 36 L14 32 L28 28Z"],
 "Кинжал":["77669b","M58 6 Q53 25 29 42 L22 35 Q38 12 58 6 Z M12 30 L33 51 L30 54 L21 47 L12 57 L6 51 L16 41 L9 33Z"],
 "Рывок":["576596","M4 20 L30 16 L23 24Z M4 34 L24 30 L17 38Z M39 6 L56 6 L36 28 L51 28 L14 59 L27 36 L21 36Z"],
 "Яд":["658634","M21 7 H43 V13 H39 V23 C65 35 51 58 32 58 C13 58 0 35 25 23 V13 H21Z M29 14 V26 L19 35 H45 L35 26 V14Z M23 40 L29 42 L28 46 L23 45Z M41 40 L35 42 L36 46 L41 45Z"]
}
static func make():
 var icons={}
 for k in ART:
  var img=Image.new()
  var svg='<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64"><defs><linearGradient id="a" x2="0.35" y2="1"><stop stop-color="#%s"/><stop offset="1" stop-color="#100f1a"/></linearGradient></defs><rect width="64" height="64" rx="6" fill="url(#a)"/><path fill-rule="evenodd" fill="#fff0bd" d="%s"/></svg>'%ART[k]
  if img.load_svg_from_string(svg,2.)==OK:icons[k]=ImageTexture.create_from_image(img)
 return icons
