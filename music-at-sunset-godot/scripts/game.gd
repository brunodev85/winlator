extends Node2D

const ROOM_NAMES := {
    "bedroom": "КОМНАТА САШИ",
    "hall": "ЗАЛ",
    "kitchen": "КУХНЯ",
    "outside": "ВОКЗАЛ",
    "train": "ЭЛЕКТРИЧКА",
    "uni": "УНИВЕРСИТЕТ",
    "cafe": "У МЫШКИ"
}
const ROOM_OBJECTS := {
    "bedroom": ["Гитара", "Плакаты", "Стол", "Компьютер", "Кровать", "Фигурки"],
    "hall": ["Книги", "Телевизор", "Диван"],
    "kitchen": ["Холодильник", "Стол", "Мама"]
}
const LINES := {
    "intro": ["за что, черт возьми?", "Я понимала, что это конец.", "Но именно тогда...", "Я услышала её...", "дура...", "Прошло 3 дня."],
    "bedroom": ["хмм..."],
    "hall": ["Когда мы всё посмотрели, можно идти на кухню через зал."],
    "kitchen": ["На кухне стоит мама и занимается своим делом."],
    "outside": ["После того, как мы выйдем, нас выкинет на территорию вокзала."],
    "train": ["Я...", "Не помню, что было со мной, когда я была маленькой...", "Всё очень смутно. Как будто в тумане..", "Я боялась неизвестности. И сейчас боюсь.", "Андрей...", "Где же он сейчас, черт возьми?", "Так узнай.", "Предлагаю расследование.", "Можно в его университет заглянуть. Там будет больше теорий."],
    "uni": ["Саша стоит возле уника, где учится знакомая Андрея. Около него надо найти Эни."]
}
const OBJECT_LINES := {
    "Гитара": ["хмм...", "сыграешь?", "насколько я помню, меня мама звала..."],
    "Плакаты": ["зачем они тебе?", "Ну... Наверное, чтобы не забыть что слушаю и смотрела.", "Ты же аниме смотришь и вокалоидов слушаешь. Зачем тебе плакаты с метал группой и хоррор фильмами?", "Ну… после Андрея осталось"],
    "Стол": ["на нем бы убраться..."],
    "Компьютер": ["нет смысла его включать, я скоро в университет пойду"],
    "Кровать": ["надо бы её застелить... Хотя, я потом опять её собью. Нет смысла."],
    "Фигурки": ["фигурочность!!! (Фигурность)", "имба аниме, кстати.", "помнишь?", "что именно?", "это было не только твоё любимое аниме...", "да, помню...", "его же любил Андрей.", "да. И?", "не хочешь выкинуть её?", "все у тебя нормально?!", "задай этот вопрос себе.", "....", "Что с тобой говорить!"],
    "Книги": ["Видимо, я в отца пошла. Он не любит электронный формат.", "Я тоже не особо по такому формату. Предпочитаю запах книг. Да и они лучше воспринимаются"],
    "Телевизор": ["каждый день включён. Единственный перерыв который он получает, пока папа спит или уходит на работу."],
    "Диван": ["тоже не заправлена...", "а что это под диваном?", "о, сотка. Моё."],
    "Холодильник": ["если так задуматься, он всегда забит едой.", "только я её, чаще всего, не ем."],
    "Стол кухни": ["на нем лежат бутерброды. По-моему, они мои. Надо спросить у мамы."]
}

var room := "bedroom"
var line_list: Array[String] = []
var line_index := 0
var inventory: Array[String] = []
var inspected := {}
var food_choice := ""
var player_x := 500.0
var moving := 0.0
var title_screen := true
var dialogue_open := true
var speaker := "САША"
var current_text := ""
var object_buttons: Array[Button] = []
var dialogue_label: Label
var speaker_label: Label
var room_label: Label
var inventory_label: Label
var next_button: Button
var interact_layer: Control

func _ready() -> void:
    get_viewport().size_changed.connect(_layout)
    _build_ui()
    _set_lines(LINES["intro"])
    queue_redraw()

func _build_ui() -> void:
    var ui := CanvasLayer.new()
    add_child(ui)
    var top := ColorRect.new()
    top.color = Color("#11131d")
    top.position = Vector2(0, 0)
    top.size = Vector2(1280, 48)
    ui.add_child(top)
    room_label = Label.new()
    room_label.position = Vector2(24, 13)
    room_label.add_theme_color_override("font_color", Color("#d5b77c"))
    room_label.add_theme_font_size_override("font_size", 16)
    ui.add_child(room_label)
    inventory_label = Label.new()
    inventory_label.position = Vector2(980, 13)
    inventory_label.size = Vector2(280, 28)
    inventory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    inventory_label.add_theme_color_override("font_color", Color("#c7b9a2"))
    ui.add_child(inventory_label)
    interact_layer = Control.new()
    interact_layer.position = Vector2(0, 48)
    interact_layer.size = Vector2(1280, 510)
    interact_layer.mouse_filter = Control.MOUSE_FILTER_PASS
    ui.add_child(interact_layer)
    var panel := ColorRect.new()
    panel.position = Vector2(0, 558)
    panel.size = Vector2(1280, 162)
    panel.color = Color("#151925")
    ui.add_child(panel)
    speaker_label = Label.new()
    speaker_label.position = Vector2(28, 574)
    speaker_label.add_theme_color_override("font_color", Color("#d5b77c"))
    speaker_label.add_theme_font_size_override("font_size", 14)
    ui.add_child(speaker_label)
    dialogue_label = Label.new()
    dialogue_label.position = Vector2(28, 604)
    dialogue_label.size = Vector2(970, 76)
    dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialogue_label.add_theme_color_override("font_color", Color("#eee3d2"))
    dialogue_label.add_theme_font_size_override("font_size", 22)
    ui.add_child(dialogue_label)
    next_button = Button.new()
    next_button.text = "ДАЛЕЕ  ›"
    next_button.position = Vector2(1060, 615)
    next_button.size = Vector2(180, 56)
    next_button.pressed.connect(_advance)
    ui.add_child(next_button)
    var left := Button.new()
    left.text = "◀"
    left.position = Vector2(22, 474)
    left.size = Vector2(76, 62)
    left.button_down.connect(func(): moving = -1.0)
    left.button_up.connect(func(): moving = 0.0)
    ui.add_child(left)
    var right := Button.new()
    right.text = "▶"
    right.position = Vector2(108, 474)
    right.size = Vector2(76, 62)
    right.button_down.connect(func(): moving = 1.0)
    right.button_up.connect(func(): moving = 0.0)
    ui.add_child(right)
    _refresh_ui()

func _layout() -> void:
    queue_redraw()

func _process(delta: float) -> void:
    if not title_screen and moving != 0.0:
        player_x = clampf(player_x + moving * 250.0 * delta, 90.0, 1190.0)
        queue_redraw()

func _draw() -> void:
    var w := 1280.0
    draw_rect(Rect2(0, 48, w, 360), Color("#48414d"))
    draw_rect(Rect2(0, 48, w, 360), Color(0.12, 0.10, 0.16, 0.20))
    draw_rect(Rect2(0, 408, w, 150), Color("#44353e"))
    for x in range(0, 1280, 100):
        draw_line(Vector2(x, 408), Vector2(x - 90, 558), Color("#302a35"), 3)
    if room in ["bedroom", "outside", "train"]:
        draw_rect(Rect2(850, 90, 280, 250), Color("#342d3a"),  false, 14)
        draw_rect(Rect2(865, 105, 250, 220), Color("#bd7c79"))
        draw_rect(Rect2(985, 105, 6, 220), Color("#3c3040"))
        draw_rect(Rect2(865, 212, 250, 6), Color("#3c3040"))
    if room == "bedroom":
        draw_rect(Rect2(90, 310, 460, 110), Color("#51404c"))
        draw_rect(Rect2(70, 292, 500, 35), Color("#8c7480"))
        draw_rect(Rect2(170, 135, 170, 190), Color("#292633"))
        draw_rect(Rect2(190, 155, 130, 150), Color("#795765"))
        draw_rect(Rect2(790, 360, 300, 30), Color("#705448"))
    elif room == "hall":
        draw_rect(Rect2(250, 320, 600, 110), Color("#65534d"))
        draw_rect(Rect2(870, 180, 220, 230), Color("#29252e"))
    elif room == "kitchen":
        draw_rect(Rect2(120, 330, 1000, 80), Color("#705747"))
        draw_rect(Rect2(160, 260, 140, 160), Color("#b5a18e"))
        draw_rect(Rect2(880, 230, 100, 180), Color("#312e36"))
    elif room == "uni":
        draw_rect(Rect2(100, 250, 1080, 170), Color("#747982"))
        for x in range(150, 1150, 180):
            draw_rect(Rect2(x, 180, 110, 180), Color("#3b4655"))
    elif room == "cafe":
        draw_rect(Rect2(130, 340, 1020, 70), Color("#755747"))
        draw_circle(Vector2(640, 275), 95, Color("#292633"))
    _draw_sasha(Vector2(player_x, 405))
    if title_screen:
        draw_rect(Rect2(0, 48, 1280, 510), Color(0.04, 0.04, 0.08, 0.72))
        draw_string(ThemeDB.fallback_font, Vector2(330, 250), "MUSIC AT SUNSET", HORIZONTAL_ALIGNMENT_LEFT, -1, 68, Color("#ead8ba"))
        draw_string(ThemeDB.fallback_font, Vector2(430, 305), "ПСИХОЛОГИЧЕСКАЯ ИСТОРИЯ", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#d5a77c"))

func _draw_sasha(p: Vector2) -> void:
    draw_ellipse(p + Vector2(0, 8), Vector2(25, 7), Color(0.04, 0.04, 0.07, 0.5))
    draw_rect(Rect2(p + Vector2(-17, -83), Vector2(34, 55)), Color("#211f2b"))
    draw_circle(p + Vector2(0, -96), 17, Color("#d2b4a7"))
    draw_arc(p + Vector2(0, -99), 19, PI, TAU, 24, Color("#17151e"), 9)
    draw_line(p + Vector2(-13, -40), p + Vector2(-18, 0), Color("#171722"), 11)
    draw_line(p + Vector2(13, -40), p + Vector2(18, 0), Color("#171722"), 11)
    draw_line(p + Vector2(-15, -73), p + Vector2(-25, -30), Color("#d2b4a7"), 6)
    draw_line(p + Vector2(15, -73), p + Vector2(25, -30), Color("#d2b4a7"), 6)

func _set_lines(lines: Array) -> void:
    line_list.clear()
    for item in lines:
        line_list.append(str(item))
    line_index = 0
    _refresh_ui()

func _refresh_ui() -> void:
    if not is_instance_valid(dialogue_label):
        return
    room_label.text = "MUSIC AT SUNSET     /     " + str(ROOM_NAMES.get(room, "ПРОЛОГ"))
    speaker_label.text = speaker
    dialogue_label.text = current_text if current_text != "" else (line_list[line_index] if line_list.size() > 0 else "")
    inventory_label.text = "СУМКА: " + (", ".join(inventory) if inventory.size() else "пусто")

func _advance() -> void:
    if title_screen:
        title_screen = false
        room = "bedroom"
        _set_lines(LINES["bedroom"])
        _make_hotspots()
        queue_redraw()
        return
    if line_index < line_list.size() - 1:
        line_index += 1
        _refresh_ui()
        return
    if room == "bedroom":
        room = "hall"
    elif room == "hall":
        room = "kitchen"
    elif room == "kitchen":
        if food_choice == "":
            speaker = "МАМА"
            _set_lines(["Доча, ты чего?", "Ты звала.", "Да, точно. Тебе в университет скоро, еда на столе, можешь взять бутерброды с собой."])
            food_choice = "asked"
            _make_hotspots()
            return
        room = "outside"
    elif room == "outside":
        room = "train"
    elif room == "train":
        room = "uni"
    elif room == "uni":
        room = "cafe"
    _set_lines(LINES.get(room, ["..."]))
    speaker = "САША"
    _make_hotspots()
    queue_redraw()

func _make_hotspots() -> void:
    for child in interact_layer.get_children():
        child.queue_free()
    var objects: Array = ROOM_OBJECTS.get(room, [])
    var positions := [Vector2(130, 180), Vector2(300, 90), Vector2(520, 200), Vector2(760, 150), Vector2(900, 240), Vector2(1080, 120)]
    for i in range(objects.size()):
        var b := Button.new()
        b.text = str(objects[i])
        b.position = positions[i]
        b.size = Vector2(145, 42)
        b.add_theme_color_override("font_color", Color("#f0e5d5"))
        b.add_theme_color_override("font_hover_color", Color("#171824"))
        b.add_theme_color_override("font_pressed_color", Color("#171824"))
        b.add_theme_stylebox_override("normal", _button_style(Color("#1b1b28cc")))
        b.add_theme_stylebox_override("hover", _button_style(Color("#d5b77c")))
        b.pressed.connect(_inspect.bind(str(objects[i])))
        interact_layer.add_child(b)
    if room == "kitchen" and food_choice == "asked":
        var take := Button.new()
        take.text = "Взять бутерброды"
        take.position = Vector2(430, 390)
        take.pressed.connect(_choose_food.bind("take"))
        interact_layer.add_child(take)
        var eat := Button.new()
        eat.text = "Съесть сейчас"
        eat.position = Vector2(590, 390)
        eat.pressed.connect(_choose_food.bind("eat"))
        interact_layer.add_child(eat)

func _button_style(color: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = color
    s.border_color = Color("#a68d68")
    s.set_border_width_all(1)
    s.set_corner_radius_all(5)
    return s

func _inspect(object_name: String) -> void:
    if object_name == "Мама":
        speaker = "МАМА"
        _set_lines(["Доча, ты чего?", "Ты звала.", "Да, точно. Тебе в университет скоро, еда на столе, можешь взять бутерброды с собой."])
        food_choice = "asked"
        _make_hotspots()
    elif object_name == "Стол" and room == "kitchen":
        _set_lines(OBJECT_LINES["Стол кухни"])
    else:
        _set_lines(OBJECT_LINES.get(object_name, ["..."]))
    speaker = "САША" if object_name != "Мама" else "МАМА"

func _choose_food(choice: String) -> void:
    food_choice = choice
    if choice == "take":
        inventory.append("Бутерброды")
        _set_lines(["Времени сейчас нет, поэтому, я их возьму.", "Да, конечно, возьми."])
    else:
        _set_lines(["Я сейчас съем.", "Да, приятного аппетита.", "Спасибо, мам."])
    _make_hotspots()
