extends RefCounted
const KEYS=["Сечение","Таран","Защита","Перевязка","Выстрел","Веер","Капкан","Следопыт","Огнешар","Лёд","Лечение","Барьер","Кинжал","Рывок","Яд","Приказы"]
static func make():
 var sheet=Image.new()
 var data=Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://belt.txt"))
 var icons={}
 if sheet.load_webp_from_buffer(data)!=OK:return icons
 for i in KEYS.size():
  var tile=sheet.get_region(Rect2i((i%4)*48,i/4*48,48,48))
  icons[KEYS[i]]=ImageTexture.create_from_image(tile)
 var camp=["Топор","Брёвна","Провизия","Рюкзак","Костёр","Палатка","Изба","Сундук","Мужчина","Женщина","Дерево","Стройка","Стойкость","Сила","Ловкость","Разум"]
 data=Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://camp_art.txt"))
 if sheet.load_webp_from_buffer(data)==OK:
  for i in camp.size():icons[camp[i]]=ImageTexture.create_from_image(sheet.get_region(Rect2i((i%4)*48,i/4*48,48,48)))
 return icons
