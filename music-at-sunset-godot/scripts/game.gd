extends Node2D

# Chapter 1 visual foundation. Character art is kept as independent SVG frames.
const ART := "res://art/"
const WALK_SPEED := 230.0
const ROOM_NAMES := {"bedroom":"КОМНАТА САШИ","hall":"ЗАЛ","kitchen":"КУХНЯ","outside":"ВОКЗАЛ","train":"ЭЛЕКТРИЧКА","uni":"УНИВЕРСИТЕТ","cafe":"У МЫШКИ"}
const LINES := {
 "intro":["за что, черт возьми?","Я понимала, что это конец.","Но именно тогда...","Я услышала её...","дура...","Прошло 3 дня."],
 "bedroom":["хмм..."],
 "hall":["Когда мы всё посмотрели, можно идти на кухню через зал."],
 "kitchen":["На кухне стоит мама и занимается своим делом."],
 "outside":["После того, как мы выйдем, нас выкинет на территорию вокзала."],
 "train":["Я...","Не помню, что было со мной, когда я была маленькой...","Всё очень смутно. Как будто в тумане..","Я боялась неизвестности. И сейчас боюсь.","Андрей...","Где же он сейчас, черт возьми?","Так узнай.","Предлагаю расследование.","Можно в его университет заглянуть. Там будет больше теорий."],
 "uni":["Саша стоит возле уника, где учится знакомая Андрея. Около него надо найти Эни."],
 "cafe":["У Мышки."]
}
const OBJECT_LINES := {
 "Гитара":["хмм...","сыграешь?","насколько я помню, меня мама звала..."],
 "Плакаты":["зачем они тебе?","Ну... Наверное, чтобы не забыть что слушаю и смотрела.","Ты же аниме смотришь и вокалоидов слушаешь. Зачем тебе плакаты с метал группой и хоррор фильмами?","Ну… после Андрея осталось"],
 "Стол":["на нем бы убраться..."],
 "Компьютер":["нет смысла его включать, я скоро в университет пойду"],
 "Кровать":["надо бы её застелить... Хотя, я потом опять её сбью. Нет смысла."],
 "Фигурки":["фигурочность!!! (Фигурность)","имба аниме, кстати.","помнишь?","что именно?","это было не только твоё любимое аниме...","да, помню...","его же любил Андрей.","да. И?","не хочешь выкинуть её?","все у тебя нормально?!","задай этот вопрос себе.","....","Что с тобой говорить!"]
}
var room := "bedroom"
var line_list: Array[String] = []
var line_index := 0
var player_x := 500.0
var move_axis := 0.0
var moving := false
var walk_clock := 0.0
var title_screen := true
var food_state := ""
var inventory: Array[String] = []
var background: Sprite2D
var player: Sprite2D
var ui: CanvasLayer
var room_label: Label
var speaker_label: Label
var dialogue_label: Label
var inventory_label: Label
var next_button: Button
var hotspot_layer: Control

func _ready() -> void:
 _make_world()
 _make_ui()
 _set_room_background()
 _set_lines(LINES["intro"])
 _refresh()

func _make_world() -> void:
 background = Sprite2D.new()
 background.texture = load(ART + "bedroom.svg")
 background.position = Vector2(640, 360)
 add_child(background)
 var frames := [load(ART+"sasha_idle.svg"),load(ART+"sasha_step_a.svg"),load(ART+"sasha_step_b.svg")]
 player = Sprite2D.new()
 player.texture = frames[0]
 player.position = Vector2(player_x, 455)
 player.scale = Vector2(0.58,0.58)
 player.z_index = 5
 add_child(player)
 player.set_meta("frames",frames)

func _set_room_background() -> void:
 var backgrounds := {
  "bedroom":"bedroom.svg",
  "hall":"hall.svg",
  "kitchen":"kitchen.svg",
  "outside":"outside.svg",
  "train":"train.svg",
  "uni":"uni.svg",
  "cafe":"cafe.svg"
 }
 var file_name:String = backgrounds.get(room,"bedroom.svg")
 background.texture = load(ART + file_name)

func _make_ui() -> void:
 ui = CanvasLayer.new()
 add_child(ui)
 var top := ColorRect.new()
 top.position=Vector2.ZERO
 top.size=Vector2(1280,52)
 top.color=Color("#11111bee")
 ui.add_child(top)
 room_label=_label(Vector2(24,14),Vector2(650,28),16,Color("#d5b77c"))
 inventory_label=_label(Vector2(700,14),Vector2(550,28),14,Color("#d6cbb9"))
 inventory_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
 var panel:=ColorRect.new()
 panel.position=Vector2(0,558)
 panel.size=Vector2(1280,162)
 panel.color=Color("#11131dee")
 ui.add_child(panel)
 speaker_label=_label(Vector2(28,575),Vector2(900,22),15,Color("#d5b77c"))
 dialogue_label=_label(Vector2(28,608),Vector2(970,82),22,Color("#eee5d8"))
 dialogue_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 next_button=Button.new()
 next_button.text="ДАЛЕЕ  ›"
 next_button.position=Vector2(1060,620)
 next_button.size=Vector2(180,54)
 next_button.pressed.connect(_advance)
 ui.add_child(next_button)
 hotspot_layer=Control.new()
 hotspot_layer.position=Vector2(0,52)
 hotspot_layer.size=Vector2(1280,500)
 hotspot_layer.mouse_filter=Control.MOUSE_FILTER_PASS
 ui.add_child(hotspot_layer)
 _add_move_button("◀",Vector2(24,472),-1)
 _add_move_button("▶",Vector2(112,472),1)

func _label(pos:Vector2, size:Vector2, font_size:int, color:Color)->Label:
 var l:=Label.new()
 l.position=pos
 l.size=size
 l.add_theme_font_size_override("font_size",font_size)
 l.add_theme_color_override("font_color",color)
 ui.add_child(l)
 return l

func _add_move_button(caption:String,pos:Vector2,axis:float)->void:
 var b:=Button.new()
 b.text=caption
 b.position=pos
 b.size=Vector2(76,62)
 b.button_down.connect(func(): move_axis=axis)
 b.button_up.connect(func(): move_axis=0.0)
 ui.add_child(b)

func _process(delta:float)->void:
 if title_screen: return
 var axis:=move_axis
 if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): axis-=1.0
 if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): axis+=1.0
 axis=clampf(axis,-1.0,1.0)
 if axis!=0.0:
  player_x=clampf(player_x+axis*WALK_SPEED*delta,90.0,1190.0)
  walk_clock+=delta
  var frames:Array=player.get_meta("frames")
  var frame_index:=1+int(floor(walk_clock/0.16))%2
  player.texture=frames[frame_index]
  player.flip_h=axis<0.0
 else:
  walk_clock=0.0
  player.texture=player.get_meta("frames")[0]
 player.position.x=player_x

func _set_lines(lines:Array)->void:
 line_list.clear()
 for entry in lines: line_list.append(str(entry))
 line_index=0
 _refresh()

func _refresh()->void:
 room_label.text="MUSIC AT SUNSET   /   "+str(ROOM_NAMES.get(room,"ПРОЛОГ"))
 speaker_label.text="САША"
 dialogue_label.text=line_list[line_index] if line_list.size()>0 else ""
 inventory_label.text="СУМКА: "+(", ".join(inventory) if inventory.size()>0 else "пусто")

func _advance()->void:
 if title_screen:
  if line_index<line_list.size()-1:
   line_index+=1
   _refresh()
   return
  title_screen=false
  room="bedroom"
  _set_lines(LINES["bedroom"])
  _make_hotspots()
  next_button.text="ДАЛЕЕ  ›"
  return
 if line_index<line_list.size()-1:
  line_index+=1
  _refresh()
  return
 match room:
  "bedroom":
   room="hall"
  "hall":
   room="kitchen"
  "kitchen":
   if food_state=="":
    food_state="asked"
    _set_lines(["Доча, ты чего?","Ты звала.","Да, точно. Тебе в университет скоро, еда на столе, можешь взять бутерброды с собой."])
    speaker_label.text="МАМА"
    _make_hotspots()
    return
   room="outside"
  "outside": room="train"
  "train": room="uni"
  "uni": room="cafe"
  "cafe":
   _set_lines(["Конец доступного сейчас фрагмента прототипа. Сюжет главы будет подключён по полному тексту сценария."])
   return
 _set_room_background()
 _set_lines(LINES.get(room,["..."]))
 _make_hotspots()
 _refresh()

func _make_hotspots()->void:
 for child in hotspot_layer.get_children(): child.queue_free()
 if room!="bedroom": return
 var names=["Гитара","Плакаты","Стол","Компьютер","Кровать","Фигурки"]
 var positions=[Vector2(645,300),Vector2(95,120),Vector2(650,365),Vector2(690,225),Vector2(260,300),Vector2(780,330)]
 for i in range(names.size()):
  var b:=Button.new()
  b.text=names[i]
  b.position=positions[i]
  b.size=Vector2(132,38)
  b.modulate=Color(1,1,1,0.92)
  b.pressed.connect(_inspect.bind(names[i]))
  hotspot_layer.add_child(b)

func _inspect(name:String)->void:
 _set_lines(OBJECT_LINES.get(name,["..."]))
 speaker_label.text="САША"
