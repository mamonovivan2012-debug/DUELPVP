extends Node2D

const ARENA: Texture2D = preload("res://assets/arena.png")
const CHAR_TEXTURES: Array[Texture2D] = [
    preload("res://assets/hero_red.png"),
    preload("res://assets/hero_blue.png"),
    preload("res://assets/hero_druid.png"),
    preload("res://assets/hero_guardian.png"),
    preload("res://assets/hero_dark_prince.png"),
    preload("res://assets/hero_red.png"),
    preload("res://assets/hero_blue.png")
]
const CHAR_NAMES: Array[String] = ["Рыцарь", "Разбойник", "Друид", "Страж", "Тёмный принц", "Солнечный паладин", "Кибер-ниндзя"]
const ABILITY_NAMES: Array[String] = ["Рывок возмездия", "Двойной выпад", "Корни древних", "Гнев земли", "Владения бездны", "Рывок света", "Импульсный выпад"]
const CHAR_COLORS: Array[Color] = [Color("#d65b43"), Color("#56b6a0"), Color("#8bbd62"), Color("#d5a64d"), Color("#9b72d6"), Color("#ffd36a"), Color("#59d8ff")]
const ARENA_NAMES: Array[String] = ["Крепость Эйрхольм", "Проклятый лес", "Разлом бездны"]

enum Mode { MENU, LOCAL, BOT, ONLINE, CAMPAIGN }
var mode: int = Mode.MENU
var p1: Vector2 = Vector2(500, 470)
var p2: Vector2 = Vector2(1100, 470)
var hp1: float = 100.0
var hp2: float = 100.0
var round_time: float = 90.0
var attack_cd: Array[float] = [0.0, 0.0]
var ability_cd: Array[float] = [0.0, 0.0]
var attack_flash: Array[float] = [0.0, 0.0]
var ability_flash: Array[float] = [0.0, 0.0]
var facing: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
var roots: Array[float] = [0.0, 0.0]
var dark_zones: Array[Dictionary] = [{}, {}]
var dark_zone_ticks: Array[float] = [0.0, 0.0]
var bot_level: int = 1
var char1: int = 0
var char2: int = 1
var arena_index: int = 0
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var view: Node3D
var training: int = -1
var train_value: float = 0.0
var hint_label: Label
var bot_think: float = 0.0
var bot_dir: Vector2 = Vector2.ZERO
var last_p1: Vector2 = Vector2.ZERO
var peer: ENetMultiplayerPeer
var net_send_timer: float = 0.0
var status_text: String = "Выбери режим"
var menu_layer: CanvasLayer
var game_layer: CanvasLayer
var hp1_bar: ProgressBar
var hp2_bar: ProgressBar
var hp1_name: Label
var hp2_name: Label
var hp1_portrait: TextureRect
var hp2_portrait: TextureRect
var ability1_label: Label
var ability2_label: Label
var timer_label: Label
var status_label: Label
var menu_panel: PanelContainer
var bot_option: OptionButton
var ip_input: LineEdit
var char1_option: OptionButton
var char2_option: OptionButton
var arena_option: OptionButton
var campaign_option: OptionButton
var chapter_panel: PanelContainer
var settings_panel: PanelContainer
var music_slider: HSlider
var sfx_slider: HSlider
var control_info_label: Label
var music_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer
var boot_error_label: Label
var combat_status_label: Label
var campaign_unlocked: int = 1
var campaign_chapter: int = 0
var campaign_finished: bool = false
var tutorial_completed: bool = false
var tutorial_page: int = 0
var tutorial_panel: PanelContainer
var tutorial_text: Label
var tutorial_step_label: Label
var codex_panel: PanelContainer
var codex_info: RichTextLabel
var codex_select: OptionButton
var pending_bot_start: bool = false
var pending_bot_mode: int = Mode.BOT
var pending_campaign_index: int = 0
var tutorial_next_button: Button
var result_handled: bool = false
var joy_previous: Dictionary = {}
var key_previous: Dictionary = {}
var music_volume: float = 0.55
var sfx_volume: float = 0.8
var shadow_trail_timer: Array[float] = [0.0, 0.0]
var fighter_motion: Array[float] = [0.0, 0.0]
var fighter_anim_time: Array[float] = [0.0, 0.0]
var fighter_sprites: Array[Sprite2D] = []
var fighter_materials: Array[ShaderMaterial] = []
const CHAPTER_NAMES: Array[String] = ["I · Падение крепости", "II · Кража печати", "III · Проклятый лес", "IV · Клятва Стража", "V · Сердце тьмы"]
const CHAPTER_HEROES: Array[int] = [0, 1, 2, 3, 4]
const CHAPTER_STORIES: Array[String] = [
    "Крепость Эйрхольм пала за одну ночь. Рыцарь возвращается к разрушенным воротам и находит следы тьмы, которой не было в старых хрониках. На дороге ему встречается Разбойник — и у каждого своя версия случившегося.",
    "Разбойник признаётся: он украл древнюю печать не ради золота. Кто-то обещал ему вернуть человека, которого он потерял. Но печать оказалась ключом к тому, что должно было оставаться запертым.",
    "В проклятом лесу Друид слышит голоса корней. Тьма не уничтожает жизнь — она заставляет её помнить чужую боль. Древний Страж леса не пропустит путников без испытания.",
    "Страж хранит клятву, данную при основании королевства. Он знает, что печать создавалась не для уничтожения тьмы, а для разделения двух сущностей. Теперь клятва требует от него невозможного.",
    "Тёмный принц открывает последнюю дверь. За чудовищной территорией скрывается не завоеватель, а тот, чью сущность раскололи ради спасения королевства. Финал решит, что останется от мира — и от него самого."
]
const CHAPTER_BOSSES: Array[String] = ["Пепельный капитан", "Хранитель печати", "Страж корней", "Первый рыцарь", "Отражение принца"]

func _ready() -> void:
    # Keep a visible fallback if a resource or UI setup fails instead of leaving
    # the user with an unexplained empty/grey window.
    get_viewport().set_clear_color(Color("#11131b"))
    _load_progress()
    _setup_audio()
    _setup_fighter_sprites()
    view = load("res://scripts/view3d.gd").new()
    add_child(view)
    _build_ui()
    set_process(true)
    set_process_input(true)
    queue_redraw()
    print("[Arena Duel] Boot completed. Main scene and UI are ready.")

func _setup_audio() -> void:
    music_player = AudioStreamPlayer.new()
    music_player.bus = "Master"
    add_child(music_player)
    sfx_player = AudioStreamPlayer.new()
    sfx_player.bus = "Master"
    add_child(sfx_player)
    _play_music("menu")

func _play_music(kind: String) -> void:
    var path: String = "res://assets/audio/menu_ambience.wav" if kind == "menu" else "res://assets/audio/battle_ambience.wav"
    if ResourceLoader.exists(path):
        var audio_stream: AudioStreamWAV = load(path) as AudioStreamWAV
        if audio_stream != null:
            audio_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
            music_player.stream = audio_stream
            music_player.volume_db = linear_to_db(max(0.001, music_volume))
            music_player.play()

func _play_sfx(kind: String) -> void:
    var files: Dictionary = {"sword":"sword.wav", "hit":"impact.wav", "ability":"shadow.wav", "ui":"ui.wav"}
    if not files.has(kind): return
    var path: String = "res://assets/audio/" + str(files[kind])
    if ResourceLoader.exists(path):
        sfx_player.stream = load(path)
        sfx_player.volume_db = linear_to_db(max(0.001, sfx_volume))
        sfx_player.play()

func _load_progress() -> void:
    var save: ConfigFile = ConfigFile.new()
    if save.load("user://arena_duel_progress.cfg") == OK:
        campaign_unlocked = clampi(int(save.get_value("campaign", "unlocked", 1)), 1, 5)
        campaign_finished = bool(save.get_value("campaign", "finished", false))
        tutorial_completed = bool(save.get_value("tutorial", "completed", false))
        music_volume = float(save.get_value("audio", "music", 0.55))
        sfx_volume = float(save.get_value("audio", "sfx", 0.8))

func _save_progress() -> void:
    var save: ConfigFile = ConfigFile.new()
    save.set_value("campaign", "unlocked", campaign_unlocked)
    save.set_value("campaign", "finished", campaign_finished)
    save.set_value("tutorial", "completed", tutorial_completed)
    save.set_value("audio", "music", music_volume)
    save.set_value("audio", "sfx", sfx_volume)
    save.save("user://arena_duel_progress.cfg")

func _style_panel(panel: PanelContainer, color: Color = Color("#171923")) -> void:
    var style = StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = Color("#9b7848")
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    style.content_margin_left = 24
    style.content_margin_right = 24
    style.content_margin_top = 18
    style.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel", style)

func _menu_label(parent: Control, caption: String, size: int, color: String) -> Label:
    var label := Label.new()
    label.text = caption
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", Color(color))
    parent.add_child(label)
    return label

func _hero_card(parent: Control, caption: String, selected: int, color: String) -> OptionButton:
    var card := VBoxContainer.new()
    card.custom_minimum_size = Vector2(390, 0)
    parent.add_child(card)
    var portrait := TextureRect.new()
    portrait.texture = CHAR_TEXTURES[selected]
    portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
    card.add_child(portrait)
    _menu_label(card, caption, 18, color)
    var picker := OptionButton.new()
    picker.alignment = HORIZONTAL_ALIGNMENT_CENTER
    picker.custom_minimum_size = Vector2(0, 52)
    picker.add_theme_font_size_override("font_size", 22)
    for i in range(CHAR_NAMES.size()): picker.add_item(CHAR_NAMES[i], i)
    picker.select(selected)
    picker.item_selected.connect(func(index: int) -> void: portrait.texture = CHAR_TEXTURES[index])
    _skin(picker)
    card.add_child(picker)
    return picker

func _build_ui() -> void:
    menu_layer = CanvasLayer.new()
    add_child(menu_layer)
    var root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_layer.add_child(root)

    menu_panel = PanelContainer.new()
    menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
    root.add_child(menu_panel)
    var serif := SystemFont.new()
    serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
    serif.font_weight = 700
    var theme_res := Theme.new()
    theme_res.default_font = serif
    root.theme = theme_res
    var shade_colors := Gradient.new()
    shade_colors.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 1.0])
    shade_colors.colors = PackedColorArray([Color(0.04, 0.02, 0.05, 0.96), Color(0.04, 0.02, 0.05, 0.55), Color(0.04, 0.02, 0.05, 0.25), Color(0.04, 0.02, 0.05, 0.55), Color(0.04, 0.02, 0.05, 0.96)])
    var shade_tex := GradientTexture2D.new()
    shade_tex.gradient = shade_colors
    var shade := TextureRect.new()
    shade.texture = shade_tex
    shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    menu_panel.add_child(shade)
    var embers := CPUParticles2D.new()
    embers.position = Vector2(800, 920)
    embers.amount = 90
    embers.lifetime = 7.0
    embers.preprocess = 7.0
    embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    embers.emission_rect_extents = Vector2(820, 10)
    embers.direction = Vector2(0, -1)
    embers.spread = 18.0
    embers.gravity = Vector2(0, -6)
    embers.initial_velocity_min = 50.0
    embers.initial_velocity_max = 130.0
    embers.scale_amount_min = 1.5
    embers.scale_amount_max = 4.0
    embers.color = Color(1.0, 0.55, 0.18, 0.7)
    shade.add_child(embers)
    var margin := MarginContainer.new()
    for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 50)
    for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 20)
    menu_panel.add_child(margin)
    var page := VBoxContainer.new()
    margin.add_child(page)
    var title := _menu_label(page, "ARENA DUEL", 86, "#ffd98a")
    title.add_theme_color_override("font_outline_color", Color("#3a160f"))
    title.add_theme_constant_override("outline_size", 14)
    title.add_theme_color_override("font_shadow_color", Color(1.0, 0.4, 0.1, 0.45))
    title.add_theme_constant_override("shadow_offset_y", 6)
    _menu_label(page, "Хроники затмения", 24, "#d9bfa0")
    var columns := HBoxContainer.new()
    columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
    columns.add_theme_constant_override("separation", 60)
    columns.alignment = BoxContainer.ALIGNMENT_CENTER
    page.add_child(columns)
    char1_option = _hero_card(columns, "Первый игрок", 0, "#6fc3ff")
    var vb := VBoxContainer.new()
    vb.custom_minimum_size = Vector2(500, 0)
    vb.alignment = BoxContainer.ALIGNMENT_CENTER
    vb.add_theme_constant_override("separation", 12)
    columns.add_child(vb)
    char2_option = _hero_card(columns, "Второй игрок / бот", 1, "#ff7a66")
    var campaign := _add_button(vb, "СЮЖЕТНАЯ КАМПАНИЯ  %d/5" % campaign_unlocked, _open_chapters)
    campaign.custom_minimum_size.y = 76
    campaign.add_theme_font_size_override("font_size", 25)
    for entry in [["Бой против бота", _start_bot], ["Дуэль на двоих", _start_local], ["Обучение", _start_training], ["Создать сетевую комнату", _host_online]]:
        _add_button(vb, entry[0], entry[1]).add_theme_font_size_override("font_size", 21)
    var net := HBoxContainer.new()
    vb.add_child(net)
    ip_input = LineEdit.new()
    ip_input.placeholder_text = "IP компьютера-хоста"
    ip_input.text = "127.0.0.1"
    ip_input.custom_minimum_size = Vector2(210, 42)
    net.add_child(ip_input)
    _add_button(net, "Подключиться", _join_online).size_flags_horizontal = Control.SIZE_EXPAND_FILL
    var bottom := HBoxContainer.new()
    bottom.alignment = BoxContainer.ALIGNMENT_CENTER
    bottom.add_theme_constant_override("separation", 14)
    page.add_child(bottom)
    arena_option = OptionButton.new()
    for i in range(ARENA_NAMES.size()): arena_option.add_item(ARENA_NAMES[i], i)
    arena_option.select(arena_index)
    arena_option.item_selected.connect(func(index: int) -> void: arena_index = index)
    bottom.add_child(arena_option)
    bot_option = OptionButton.new()
    for level in ["Бот: лёгкий", "Бот: средний", "Бот: сложный"]: bot_option.add_item(level)
    bot_option.select(1)
    bottom.add_child(bot_option)
    for c in [arena_option, bot_option, ip_input]: _skin(c)
    _add_button(bottom, "Книга персонажей", _open_codex)
    _add_button(bottom, "Звук", _open_settings)
    _add_button(bottom, "Выход", func(): get_tree().quit())
    status_label = _menu_label(page, "WASD / стрелки  ·  Xbox A — атака  ·  X — способность", 14, "#bda88a")
    campaign.grab_focus.call_deferred()

    chapter_panel = PanelContainer.new()
    chapter_panel.set_anchors_preset(Control.PRESET_CENTER)
    chapter_panel.offset_left = -310
    chapter_panel.offset_top = -250
    chapter_panel.offset_right = 310
    chapter_panel.offset_bottom = 250
    _style_panel(chapter_panel)
    chapter_panel.visible = false
    root.add_child(chapter_panel)
    var cv = VBoxContainer.new()
    cv.add_theme_constant_override("separation", 12)
    chapter_panel.add_child(cv)
    var ch_title = Label.new()
    ch_title.text = "ХРОНИКИ ЗАТМЕНИЯ"
    ch_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    ch_title.add_theme_font_size_override("font_size", 28)
    ch_title.add_theme_color_override("font_color", Color("#f2d49b"))
    cv.add_child(ch_title)
    campaign_option = OptionButton.new()
    for i in range(CHAPTER_NAMES.size()): campaign_option.add_item(CHAPTER_NAMES[i] + ("  ·  ЗАКРЫТО" if i >= campaign_unlocked else ""), i)
    campaign_option.select(min(campaign_unlocked - 1, 4))
    campaign_option.item_selected.connect(_show_chapter_info)
    cv.add_child(campaign_option)
    var info = Label.new()
    info.name = "ChapterInfo"
    info.text = CHAPTER_STORIES[min(campaign_unlocked - 1, 4)]
    info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info.custom_minimum_size = Vector2(550, 130)
    cv.add_child(info)
    _add_button(cv, "НАЧАТЬ ГЛАВУ", _start_selected_chapter)
    _add_button(cv, "НАЗАД", _close_chapters)

    codex_panel = PanelContainer.new()
    codex_panel.set_anchors_preset(Control.PRESET_CENTER)
    codex_panel.offset_left = -360
    codex_panel.offset_top = -285
    codex_panel.offset_right = 360
    codex_panel.offset_bottom = 285
    _style_panel(codex_panel)
    codex_panel.visible = false
    root.add_child(codex_panel)
    var codex_box := VBoxContainer.new()
    codex_box.add_theme_constant_override("separation", 10)
    codex_panel.add_child(codex_box)
    var codex_title := Label.new()
    codex_title.text = "КНИГА ГЕРОЕВ"
    codex_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    codex_title.add_theme_font_size_override("font_size", 27)
    codex_title.add_theme_color_override("font_color", Color("#f2d49b"))
    codex_box.add_child(codex_title)
    codex_select = OptionButton.new()
    for i in range(CHAR_NAMES.size()):
        codex_select.add_item(CHAR_NAMES[i], i)
    codex_select.item_selected.connect(_show_codex_entry)
    codex_box.add_child(codex_select)
    codex_info = RichTextLabel.new()
    codex_info.bbcode_enabled = true
    codex_info.fit_content = true
    codex_info.custom_minimum_size = Vector2(650, 330)
    codex_info.scroll_active = true
    codex_box.add_child(codex_info)
    _add_button(codex_box, "НАЗАД", _close_codex)

    settings_panel = PanelContainer.new()
    settings_panel.set_anchors_preset(Control.PRESET_CENTER)
    settings_panel.offset_left = -280
    settings_panel.offset_top = -280
    settings_panel.offset_right = 280
    settings_panel.offset_bottom = 280
    _style_panel(settings_panel)
    settings_panel.visible = false
    root.add_child(settings_panel)
    var sv = VBoxContainer.new()
    sv.add_theme_constant_override("separation", 14)
    settings_panel.add_child(sv)
    var st = Label.new()
    st.text = "НАСТРОЙКИ ЗВУКА"
    st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    st.add_theme_font_size_override("font_size", 27)
    sv.add_child(st)
    var ml = Label.new()
    ml.text = "Музыка"
    sv.add_child(ml)
    music_slider = HSlider.new()
    music_slider.min_value = 0
    music_slider.max_value = 1
    music_slider.step = 0.01
    music_slider.value = music_volume
    music_slider.value_changed.connect(_on_music_volume)
    sv.add_child(music_slider)
    var sl = Label.new()
    sl.text = "Звуковые эффекты"
    sv.add_child(sl)
    sfx_slider = HSlider.new()
    sfx_slider.min_value = 0
    sfx_slider.max_value = 1
    sfx_slider.step = 0.01
    sfx_slider.value = sfx_volume
    sfx_slider.value_changed.connect(_on_sfx_volume)
    sv.add_child(sfx_slider)
    _add_button(sv, "ПРОВЕРИТЬ ЗВУК", func(): _play_sfx("ui"))
    control_info_label = Label.new()
    control_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    control_info_label.add_theme_font_size_override("font_size", 13)
    control_info_label.text = "P1: WASD · SPACE · Q\nP2: стрелки · ENTER · SHIFT\nГеймпад: левый стик · A · X"
    sv.add_child(control_info_label)
    _add_button(sv, "НАЗАД", _close_settings)

    # First-run tutorial overlay. These controls are referenced by the tutorial flow.
    tutorial_panel = PanelContainer.new()
    tutorial_panel.set_anchors_preset(Control.PRESET_CENTER)
    tutorial_panel.offset_left = -360
    tutorial_panel.offset_top = -250
    tutorial_panel.offset_right = 360
    tutorial_panel.offset_bottom = 250
    tutorial_panel.custom_minimum_size = Vector2(720, 500)
    _style_panel(tutorial_panel, Color("#171923"))
    tutorial_panel.visible = false
    root.add_child(tutorial_panel)
    var tutorial_box: VBoxContainer = VBoxContainer.new()
    tutorial_box.add_theme_constant_override("separation", 14)
    tutorial_panel.add_child(tutorial_box)
    tutorial_step_label = Label.new()
    tutorial_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tutorial_step_label.add_theme_font_size_override("font_size", 26)
    tutorial_step_label.add_theme_color_override("font_color", Color("#f2d49b"))
    tutorial_box.add_child(tutorial_step_label)
    tutorial_text = Label.new()
    tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tutorial_text.custom_minimum_size = Vector2(650, 270)
    tutorial_text.add_theme_font_size_override("font_size", 17)
    tutorial_box.add_child(tutorial_text)
    tutorial_next_button = _add_button(tutorial_box, "ДАЛЕЕ", _next_tutorial_page)
    _add_button(tutorial_box, "ОТМЕНА", _cancel_tutorial)

    game_layer = CanvasLayer.new()
    add_child(game_layer)
    game_layer.visible = false
    var hud = Control.new()
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    game_layer.add_child(hud)
    var top = HBoxContainer.new()
    top.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 30
    top.offset_top = 18
    top.offset_right = -30
    top.offset_bottom = 72
    hud.add_child(top)
    hp1_portrait = TextureRect.new()
    hp1_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hp1_portrait.custom_minimum_size = Vector2(58, 58)
    hp1_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    top.add_child(hp1_portrait)
    var p1_hud = VBoxContainer.new()
    p1_hud.add_theme_constant_override("separation", 2)
    top.add_child(p1_hud)
    hp1_name = Label.new()
    hp1_name.add_theme_color_override("font_color", Color("#f1d5a5"))
    p1_hud.add_child(hp1_name)
    hp1_bar = ProgressBar.new()
    hp1_bar.custom_minimum_size = Vector2(360, 25)
    hp1_bar.max_value = 100
    hp1_bar.show_percentage = false
    p1_hud.add_child(hp1_bar)
    ability1_label = Label.new()
    ability1_label.add_theme_font_size_override("font_size", 12)
    ability1_label.add_theme_color_override("font_color", Color("#d5c6aa"))
    p1_hud.add_child(ability1_label)
    var spacer = Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(spacer)
    timer_label = Label.new()
    timer_label.add_theme_font_size_override("font_size", 30)
    timer_label.add_theme_color_override("font_color", Color("#f6e2bb"))
    top.add_child(timer_label)
    var spacer2 = Control.new()
    spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(spacer2)
    var p2_hud = VBoxContainer.new()
    p2_hud.add_theme_constant_override("separation", 2)
    p2_hud.alignment = BoxContainer.ALIGNMENT_END
    top.add_child(p2_hud)
    hp2_name = Label.new()
    hp2_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    hp2_name.add_theme_color_override("font_color", Color("#f1d5a5"))
    p2_hud.add_child(hp2_name)
    hp2_bar = ProgressBar.new()
    hp2_bar.custom_minimum_size = Vector2(360, 25)
    hp2_bar.max_value = 100
    hp2_bar.show_percentage = false
    p2_hud.add_child(hp2_bar)
    ability2_label = Label.new()
    ability2_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    ability2_label.add_theme_font_size_override("font_size", 12)
    ability2_label.add_theme_color_override("font_color", Color("#d5c6aa"))
    p2_hud.add_child(ability2_label)
    hp2_portrait = TextureRect.new()
    hp2_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    hp2_portrait.custom_minimum_size = Vector2(58, 58)
    hp2_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    top.add_child(hp2_portrait)
    var help = Label.new()
    help.text = "P1: WASD / геймпад  ·  SPACE / A — меч  ·  Q / X — способность     P2: стрелки / второй геймпад  ·  ENTER — меч  ·  SHIFT — способность"
    help.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    help.offset_left = 170
    help.offset_top = -46
    help.offset_right = -170
    help.offset_bottom = -12
    help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    help.add_theme_font_size_override("font_size", 13)
    help.add_theme_color_override("font_color", Color("#f0dfc1"))
    hud.add_child(help)
    combat_status_label = Label.new()
    combat_status_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    combat_status_label.offset_left = -360
    combat_status_label.offset_top = 88
    combat_status_label.offset_right = 360
    combat_status_label.offset_bottom = 124
    combat_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    combat_status_label.add_theme_font_size_override("font_size", 18)
    combat_status_label.add_theme_color_override("font_color", Color("#f4d7a2"))
    combat_status_label.text = ""
    hud.add_child(combat_status_label)
    hint_label = Label.new()
    hint_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    hint_label.offset_top = -120
    hint_label.offset_bottom = -60
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.add_theme_font_size_override("font_size", 26)
    hint_label.add_theme_color_override("font_outline_color", Color.BLACK)
    hint_label.add_theme_constant_override("outline_size", 8)
    hud.add_child(hint_label)
    var back = Button.new()
    _skin(back)
    back.text = "В МЕНЮ"
    back.position = Vector2(18, 18)
    back.pressed.connect(_back_menu)
    hud.add_child(back)

func _show_chapter_info(index: int) -> void:
    var info: Label = chapter_panel.find_child("ChapterInfo", true, false) as Label
    if info != null:
        info.text = CHAPTER_STORIES[index] if index < campaign_unlocked else "Эта глава пока закрыта. Пройди предыдущую главу, чтобы открыть её."

func _open_chapters() -> void:
    menu_panel.visible = false
    chapter_panel.visible = true
    settings_panel.visible = false
    _play_sfx("ui")

func _close_chapters() -> void:
    chapter_panel.visible = false
    menu_panel.visible = true

func _start_selected_chapter() -> void:
    var index: int = campaign_option.get_selected_id()
    if index >= campaign_unlocked:
        _show_chapter_info(index)
        return
    if index < 0 or index >= CHAPTER_NAMES.size():
        return
    campaign_chapter = index
    char1 = CHAPTER_HEROES[index]
    char2 = 4 if index < 4 else 3
    char1_option.select(char1)
    char2_option.select(char2)
    if not tutorial_completed:
        pending_bot_start = true
        pending_bot_mode = Mode.CAMPAIGN
        pending_campaign_index = index
        chapter_panel.visible = false
        menu_panel.visible = false
        tutorial_page = 0
        tutorial_panel.visible = true
        _show_tutorial_page()
        return
    _launch_campaign_chapter(index)

func _launch_campaign_chapter(index: int) -> void:
    campaign_chapter = index
    char1 = CHAPTER_HEROES[index]
    char2 = 4 if index < 4 else 3
    _start_game(Mode.CAMPAIGN)
    hp2 = 100.0 + float(index) * 12.0
    hp2_bar.max_value = hp2
    bot_level = mini(2, int(index / 2))
    _update_hud()
    status_text = CHAPTER_STORIES[index]

func _open_settings() -> void:
    menu_panel.visible = false
    settings_panel.visible = true
    var pads: Array[int] = Input.get_connected_joypads()
    control_info_label.text = "КЛАВИАТУРА\nP1: WASD · SPACE — атака · Q — способность\nP2: стрелки · ENTER — атака · SHIFT — способность\n\nГЕЙМПАДЫ\nЛевый стик — движение · A — атака · X — способность\nПодключено контроллеров: %d\nПервый контроллер — P1; второй — P2. Один контроллер в PvB управляет P1." % pads.size()

func _close_settings() -> void:
    settings_panel.visible = false
    menu_panel.visible = true
    _save_progress()

func _on_music_volume(value: float) -> void:
    music_volume = value
    if music_player: music_player.volume_db = linear_to_db(max(0.001, value))
    _save_progress()

func _on_sfx_volume(value: float) -> void:
    sfx_volume = value
    _save_progress()

func _box(bg: String, border: String) -> StyleBoxFlat:
    var x := StyleBoxFlat.new()
    x.bg_color = Color(bg)
    x.border_color = Color(border)
    x.set_border_width_all(2)
    x.border_width_left = 8
    x.set_corner_radius_all(14)
    x.set_content_margin_all(8)
    x.shadow_color = Color(0, 0, 0, 0.45)
    x.shadow_size = 5
    x.shadow_offset = Vector2(0, 3)
    return x

func _skin(b: Control) -> void:
    b.add_theme_stylebox_override("normal", _box("#3a1f27", "#b8873f"))
    b.add_theme_stylebox_override("hover", _box("#7a2e2b", "#ffd98a"))
    b.add_theme_stylebox_override("pressed", _box("#1d1218", "#ffd98a"))
    b.add_theme_stylebox_override("focus", _box("#00000000", "#fff0c0"))
    b.add_theme_color_override("font_color", Color("#f6e3bd"))

func _add_button(parent: BoxContainer, caption: String, action: Callable) -> Button:
    var b = Button.new()
    b.text = caption
    b.custom_minimum_size = Vector2(0, 42)
    b.add_theme_font_size_override("font_size", 16)
    _skin(b)
    b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
    b.mouse_entered.connect(func() -> void:
        var hover_tween: Tween = create_tween()
        hover_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        hover_tween.tween_property(b, "scale", Vector2(1.025, 1.06), 0.12)
        _play_sfx("ui")
    )
    b.mouse_exited.connect(func() -> void:
        var exit_tween: Tween = create_tween()
        exit_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        exit_tween.tween_property(b, "scale", Vector2.ONE, 0.12)
    )
    b.focus_entered.connect(func() -> void:
        var focus_tween: Tween = create_tween()
        focus_tween.tween_property(b, "scale", Vector2(1.02, 1.04), 0.10)
    )
    b.focus_exited.connect(func() -> void:
        var blur_tween: Tween = create_tween()
        blur_tween.tween_property(b, "scale", Vector2.ONE, 0.10)
    )
    b.pressed.connect(action)
    parent.add_child(b)
    return b

func _read_character_picks() -> void:
    char1 = clampi(char1_option.get_selected_id(), 0, CHAR_NAMES.size() - 1)
    char2 = clampi(char2_option.get_selected_id(), 0, CHAR_NAMES.size() - 1)
    arena_index = clampi(arena_option.get_selected_id(), 0, ARENA_NAMES.size() - 1)

func _fighter_type(character: int) -> int:
    # New fighters are cosmetic variants of established balanced archetypes.
    if character == 5: return 0
    if character == 6: return 1
    return clampi(character, 0, 4)

func _start_local() -> void:
    _read_character_picks()
    _start_game(Mode.LOCAL)

func _start_bot() -> void:
    _read_character_picks()
    bot_level = bot_option.selected
    if not tutorial_completed:
        pending_bot_start = true
        pending_bot_mode = Mode.BOT
        tutorial_page = 0
        menu_panel.visible = false
        chapter_panel.visible = false
        settings_panel.visible = false
        codex_panel.visible = false
        tutorial_panel.visible = true
        _show_tutorial_page()
        _play_sfx("ui")
        return
    _start_game(Mode.BOT)

func _show_tutorial_page() -> void:
    if training < 0:
        _start_training()
        return
    var steps: Array[String] = [
        "ШАГ 1/4 · Побегай: WASD или левый стик  (%d%%)" % int(train_value / 6.0),
        "ШАГ 2/4 · Подойди к боту и ударь: SPACE / A  (%d/3)" % int(train_value),
        "ШАГ 3/4 · Примени способность: Q / X",
        "ШАГ 4/4 · Теперь бот дерётся. Победи его!"
    ]
    hint_label.text = steps[clampi(training, 0, 3)]

func _start_training() -> void:
    _read_character_picks()
    _start_game(Mode.BOT)
    training = 0
    bot_level = 0
    _show_tutorial_page()

func _next_tutorial_page() -> void:
    training += 1
    train_value = 0.0
    ability_cd[0] = 0.0
    _play_sfx("ability")
    if training < 4:
        _show_tutorial_page()
        return
    training = -1
    tutorial_completed = true
    _save_progress()
    hint_label.text = "Обучение пройдено! Открыта Книга персонажей."

func _cancel_tutorial() -> void:
    tutorial_panel.visible = false
    menu_panel.visible = true
    pending_bot_start = false

func _open_codex() -> void:
    if not tutorial_completed:
        status_label.text = "Книга откроется после первого обучения перед боем с ботом."
        _play_sfx("ui")
        return
    menu_panel.visible = false
    chapter_panel.visible = false
    settings_panel.visible = false
    codex_panel.visible = true
    codex_select.select(0)
    _show_codex_entry(0)
    _play_sfx("ui")

func _close_codex() -> void:
    codex_panel.visible = false
    if pending_bot_start and tutorial_completed:
        # Keep the first PvB launch explicit: the player can read the awarded book,
        # then choose the dedicated start button.
        menu_panel.visible = true
    else:
        menu_panel.visible = true

func _start_bot_from_codex() -> void:
    if not tutorial_completed:
        return
    var launch_mode: int = pending_bot_mode
    var launch_chapter: int = pending_campaign_index
    pending_bot_start = false
    codex_panel.visible = false
    if launch_mode == Mode.CAMPAIGN:
        _launch_campaign_chapter(launch_chapter)
    else:
        _read_character_picks()
        bot_level = bot_option.selected
        _start_game(Mode.BOT)

func _show_codex_entry(index: int) -> void:
    if codex_info == null:
        return
    var entries: Array[String] = [
        "[b]РЫЦАРЬ[/b]  ·  Сложность: ★★☆☆☆  ·  Роль: универсальный боец\n\n[b]Стиль:[/b] надёжный ближний бой, понятен новичкам.\n[b]Атака:[/b] прямой удар мечом.\n[b]Особая способность — Рывок возмездия:[/b] стремительно сокращает дистанцию и наносит тяжёлый урон рядом с целью.\n[b]Совет:[/b] начинай бой с контроля дистанции, а способность оставляй для сближения.",
        "[b]РАЗБОЙНИК[/b]  ·  Сложность: ★★★☆☆  ·  Роль: скорость и серия ударов\n\n[b]Стиль:[/b] быстрый, но менее терпим к ошибкам.\n[b]Атака:[/b] короткий быстрый удар.\n[b]Особая способность — Двойной выпад:[/b] два стремительных клинка поражают цель перед героем.\n[b]Совет:[/b] атакуй с близкой дистанции и не задерживайся под ответным ударом.",
        "[b]ДРУИД[/b]  ·  Сложность: ★★★★☆  ·  Роль: контроль пространства\n\n[b]Стиль:[/b] выигрывает за счёт ограничения перемещения врага.\n[b]Атака:[/b] базовый удар.\n[b]Особая способность — Корни древних:[/b] оплетает противника корнями, ненадолго обездвиживая его и нанося урон.\n[b]Совет:[/b] используй корни, чтобы остановить преследование или подготовить серию атак.",
        "[b]СТРАЖ[/b]  ·  Сложность: ★★☆☆☆  ·  Роль: тяжёлый боец\n\n[b]Стиль:[/b] медленнее, зато опасен на ближней дистанции.\n[b]Атака:[/b] тяжёлый удар.\n[b]Особая способность — Гнев земли:[/b] ударяет по арене и создаёт круговую ударную волну вокруг себя.\n[b]Совет:[/b] подпускай противника ближе, затем наказывай за сближение.",
        "[b]ТЁМНЫЙ ПРИНЦ[/b]  ·  Сложность: ★★★★★  ·  Роль: контроль зоны и усиление\n\n[b]Стиль:[/b] требует планирования и правильного выбора момента.\n[b]Атака:[/b] базовая атака с тёмным следом.\n[b]Особая способность — Владения бездны:[/b] создаёт область на 10 секунд. Восемь теневых щупалец атакуют врага внутри, а сам Принц получает +30% к скорости в пределах своей зоны. Перезарядка — 30 секунд.\n[b]Совет:[/b] размещай область так, чтобы противнику пришлось пересечь её, а сам оставайся внутри."
    ]
    codex_info.text = entries[clampi(index, 0, entries.size() - 1)]

func _start_game(new_mode: int) -> void:
    training = -1
    if hint_label: hint_label.text = ""
    last_p1 = Vector2.ZERO
    _disconnect_network()
    mode = new_mode
    p1 = Vector2(500, 470)
    p2 = Vector2(1100, 470)
    hp1 = 100
    hp2 = 100
    hp1_bar.max_value = 100.0
    hp2_bar.max_value = 100.0
    round_time = 90
    attack_cd = [0.0, 0.0]
    ability_cd = [0.0, 0.0]
    attack_flash = [0.0, 0.0]
    ability_flash = [0.0, 0.0]
    fighter_motion = [0.0, 0.0]
    fighter_anim_time = [0.0, 0.0]
    shadow_trail_timer = [0.0, 0.0]
    facing = [Vector2.RIGHT, Vector2.LEFT]
    roots = [0.0, 0.0]
    dark_zones = [{}, {}]
    dark_zone_ticks = [0.0, 0.0]
    projectiles.clear()
    effects.clear()
    status_text = "Меч: SPACE / ENTER     Способность: Q / SHIFT"
    result_handled = false
    menu_panel.visible = false
    chapter_panel.visible = false
    settings_panel.visible = false
    tutorial_panel.visible = false
    codex_panel.visible = false
    game_layer.visible = true
    _sync_fighter_sprites(Time.get_ticks_msec() * 0.001)
    _play_music("battle")
    _play_sfx("ui")
    queue_redraw()

func _host_online() -> void:
    _read_character_picks()
    _start_game(Mode.ONLINE)
    peer = ENetMultiplayerPeer.new()
    var err: Error = peer.create_server(2456, 1)
    if err != OK:
        status_label.text = "Не удалось открыть порт 2456: " + str(err)
        _back_menu()
        return
    multiplayer.multiplayer_peer = peer
    status_text = "Комната создана. Сообщи другу IP; UDP-порт 2456."
    status_label.text = status_text

func _join_online() -> void:
    _read_character_picks()
    var address: String = ip_input.text.strip_edges()
    if address.is_empty(): address = "127.0.0.1"
    _start_game(Mode.ONLINE)
    peer = ENetMultiplayerPeer.new()
    var err: Error = peer.create_client(address, 2456)
    if err != OK:
        status_label.text = "Не удалось подключиться: " + str(err)
        _back_menu()
        return
    multiplayer.multiplayer_peer = peer
    status_text = "Подключение к " + address

func _disconnect_network() -> void:
    if multiplayer.multiplayer_peer != null:
        multiplayer.multiplayer_peer.close()
        multiplayer.multiplayer_peer = null

func _back_menu() -> void:
    _disconnect_network()
    mode = Mode.MENU
    game_layer.visible = false
    menu_panel.visible = true
    status_label.text = "Выбери режим"
    chapter_panel.visible = false
    settings_panel.visible = false
    tutorial_panel.visible = false
    codex_panel.visible = false
    _play_music("menu")
    _sync_fighter_sprites(Time.get_ticks_msec() * 0.001)
    queue_redraw()

func _process(delta: float) -> void:
    view.sync(self)
    if mode == Mode.MENU:
        _capture_joy_state()
        queue_redraw()
        return
    if hp1 <= 0 or hp2 <= 0 or round_time <= 0:
        if mode == Mode.CAMPAIGN:
            if not result_handled:
                result_handled = true
                if hp2 <= 0:
                    campaign_unlocked = min(5, max(campaign_unlocked, campaign_chapter + 2))
                    if campaign_chapter == 4:
                        campaign_finished = true
                    _save_progress()
                    status_text = "ГЛАВА ПРОЙДЕНА!  " + CHAPTER_NAMES[campaign_chapter] + "  ·  Нажми В МЕНЮ для продолжения"
                else:
                    status_text = "ПОРАЖЕНИЕ. Попробуй ещё раз — глава останется открытой."
        else:
            if hp1 <= 0:
                status_text = "Победил " + CHAR_NAMES[char2] + "!"
            elif hp2 <= 0:
                status_text = "Победил " + CHAR_NAMES[char1] + "!"
            else:
                status_text = "Время вышло!"
        _capture_joy_state()
        queue_redraw()
        return

    if training >= 0:
        var before: float = train_value
        if training == 0: train_value += p1.distance_to(last_p1) if last_p1 != Vector2.ZERO else 0.0
        if training == 0: last_p1 = p1
        if training == 1 and hp2 < 100.0: train_value += 1.0
        if training == 3 and hp2 <= 0.0:
            _next_tutorial_page()
        else:
            if training < 3 or hp2 <= 0.0: hp2 = 100.0
            hp1 = 100.0 if training < 3 or hp1 <= 0.0 else hp1
            if train_value != before: _show_tutorial_page()
            if (training == 0 and train_value >= 600.0) or (training == 1 and train_value >= 3.0) or (training == 2 and ability_flash[0] > 0.0): _next_tutorial_page()
    else:
        round_time = max(0.0, round_time - delta)
    for i in range(2):
        attack_cd[i] = max(0.0, attack_cd[i] - delta)
        ability_cd[i] = max(0.0, ability_cd[i] - delta)
        attack_flash[i] = max(0.0, attack_flash[i] - delta)
        ability_flash[i] = max(0.0, ability_flash[i] - delta)
        roots[i] = max(0.0, roots[i] - delta)
    _update_dark_zones(delta)

    var pads: Array[int] = Input.get_connected_joypads()
    var p1_device: int = pads[0] if pads.size() > 0 else -1
    var m1: Vector2 = _keyboard_move_1()
    if p1_device >= 0:
        var joy0: Vector2 = _joy_move(p1_device)
        if joy0.length() > 0.2: m1 = joy0
    fighter_motion[0] = 1.0 if m1.length() > 0.1 and roots[0] <= 0.0 else 0.0
    fighter_anim_time[0] += delta * (1.0 if fighter_motion[0] > 0.0 else 0.55)
    if roots[0] <= 0.0 and m1.length() > 0.1:
        p1 += m1.normalized() * _speed(char1) * (1.3 if _is_dark_prince_empowered(0) else 1.0) * delta
        facing[0] = m1.normalized()
        if char1 == 4:
            shadow_trail_timer[0] -= delta
            if shadow_trail_timer[0] <= 0.0:
                shadow_trail_timer[0] = 0.075
                effects.append({"kind":"shadow_trail", "pos":p1 + Vector2(0, 25), "life":0.42, "max":0.42, "color":Color("#7650a8")})
    p1 = _clamp_player(p1)

    if mode == Mode.LOCAL:
        var m2: Vector2 = _keyboard_move_2()
        if pads.size() > 1:
            var jm: Vector2 = _joy_move(pads[1])
            if jm.length() > 0.2: m2 = jm
        fighter_motion[1] = 1.0 if m2.length() > 0.1 and roots[1] <= 0.0 else 0.0
        fighter_anim_time[1] += delta * (1.0 if fighter_motion[1] > 0.0 else 0.55)
        if roots[1] <= 0 and m2.length() > 0.1:
            p2 += m2.normalized() * _speed(char2) * (1.3 if _is_dark_prince_empowered(1) else 1.0) * delta
            facing[1] = m2.normalized()
            if char2 == 4:
                shadow_trail_timer[1] -= delta
                if shadow_trail_timer[1] <= 0.0:
                    shadow_trail_timer[1] = 0.075
                    effects.append({"kind":"shadow_trail", "pos":p2 + Vector2(0, 25), "life":0.42, "max":0.42, "color":Color("#7650a8")})
        if _p2_attack_pressed(): _melee(1)
        if _p2_ability_pressed(): _ability(1)
    elif mode == Mode.BOT or mode == Mode.CAMPAIGN:
        _bot_update(delta)
    elif mode == Mode.ONLINE:
        if not multiplayer.is_server(): _send_remote_state()

    if roots[0] <= 0 and _p1_attack_pressed(): _melee(0)
    if _p1_ability_pressed(): _ability(0)
    _update_effects(delta)
    _update_hud()
    _sync_fighter_sprites(Time.get_ticks_msec() * 0.001)
    _capture_joy_state()
    queue_redraw()

func _capture_joy_state() -> void:
    for keycode in [KEY_SPACE, KEY_Q, KEY_ENTER, KEY_SHIFT]:
        key_previous[str(keycode)] = Input.is_key_pressed(keycode)
    for device in Input.get_connected_joypads():
        for button in [JOY_BUTTON_A, JOY_BUTTON_X]:
            joy_previous[str(device) + ":" + str(button)] = Input.is_joy_button_pressed(device, button)

func _key_just_pressed(keycode: int) -> bool:
    var key: String = str(keycode)
    var down: bool = Input.is_key_pressed(keycode)
    return down and not bool(key_previous.get(key, false))

func _joy_just_pressed(device: int, button: int) -> bool:
    if device < 0 or not Input.get_connected_joypads().has(device): return false
    var key: String = str(device) + ":" + str(button)
    var down: bool = Input.is_joy_button_pressed(device, button)
    return down and not bool(joy_previous.get(key, false))

func _keyboard_move_1() -> Vector2:
    return Vector2(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))

func _keyboard_move_2() -> Vector2:
    return Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))

func _joy_move(index: int) -> Vector2:
    if not Input.get_connected_joypads().has(index): return Vector2.ZERO
    var v: Vector2 = Vector2(Input.get_joy_axis(index, JOY_AXIS_LEFT_X), Input.get_joy_axis(index, JOY_AXIS_LEFT_Y))
    if v.length() < 0.22: return Vector2.ZERO
    return v.limit_length(1.0)

func _p1_attack_pressed() -> bool:
    var pads: Array[int] = Input.get_connected_joypads()
    return _key_just_pressed(KEY_SPACE) or (pads.size() > 0 and _joy_just_pressed(pads[0], JOY_BUTTON_A))

func _p1_ability_pressed() -> bool:
    var pads: Array[int] = Input.get_connected_joypads()
    return _key_just_pressed(KEY_Q) or (pads.size() > 0 and _joy_just_pressed(pads[0], JOY_BUTTON_X))

func _p2_attack_pressed() -> bool:
    var pads: Array[int] = Input.get_connected_joypads()
    return _key_just_pressed(KEY_ENTER) or (pads.size() > 1 and _joy_just_pressed(pads[1], JOY_BUTTON_A))

func _p2_ability_pressed() -> bool:
    var pads: Array[int] = Input.get_connected_joypads()
    return _key_just_pressed(KEY_SHIFT) or (pads.size() > 1 and _joy_just_pressed(pads[1], JOY_BUTTON_X))

func _clamp_player(p: Vector2) -> Vector2:
    var c := Vector2(800, 450)
    var q: Vector2 = (p - c) / Vector2(370, 285)
    return c + q.limit_length(1.0) * Vector2(370, 285)

func _speed(character: int) -> float:
    return [260.0, 330.0, 270.0, 215.0, 250.0][_fighter_type(character)]

func _bot_update(delta: float) -> void:
    fighter_motion[1] = 0.0
    if training >= 0 and training < 3: return
    var to: Vector2 = p1 - p2
    var dist: float = to.length()
    var velocity: Vector2 = (p1 - last_p1) / maxf(delta, 0.001)
    last_p1 = p1
    var reach: float = [112.0, 88.0, 105.0, 125.0, 118.0][_fighter_type(char2)]
    var skill_range: float = [240.0, 170.0, 255.0, 200.0, 300.0][_fighter_type(char2)]
    bot_think -= delta
    if bot_think <= 0.0:
        bot_think = [0.4, 0.22, 0.1][bot_level]
        var aim: Vector2 = (p1 + velocity.limit_length(400.0) * 0.12 * bot_level - p2).normalized()
        var side: Vector2 = aim.orthogonal() * (1.0 if sin(round_time * 1.7) > 0.0 else -1.0)
        bot_dir = aim
        if attack_cd[1] > 0.15 and bot_level > 0:
            bot_dir = (side - aim * (0.8 if dist < 150.0 else -0.3)).normalized()
        if hp2 < 30.0 and hp1 > hp2 and ability_cd[1] > 1.0 and bot_level > 0:
            bot_dir = (side - aim).normalized()
        if not dark_zones[0].is_empty() and p2.distance_to(dark_zones[0].center) < 290.0 and bot_level > 0:
            bot_dir = (p2 - dark_zones[0].center).normalized()
        if ((p2 - Vector2(800, 450)) / Vector2(370, 285)).length() > 0.9:
            bot_dir = (bot_dir + (Vector2(800, 450) - p2).normalized()).normalized()
    if roots[1] <= 0.0 and (dist > reach * 0.7 or attack_cd[1] > 0.15):
        p2 = _clamp_player(p2 + bot_dir * _speed(char2) * [0.6, 0.82, 1.0][bot_level] * delta)
        facing[1] = bot_dir
        fighter_motion[1] = 1.0
    if attack_cd[1] <= 0.0 and dist < reach: _melee(1)
    if ability_cd[1] <= 0.0 and dist < skill_range and randf() < delta * [0.5, 1.5, 4.0][bot_level]: _ability(1)

func _melee(player: int) -> void:
    if attack_cd[player] > 0: return
    attack_cd[player] = [0.48, 0.32, 0.55, 0.72, 0.52][_fighter_type(char1 if player == 0 else char2)]
    attack_flash[player] = 0.22
    _play_sfx("sword")
    var attacker: Vector2 = p1 if player == 0 else p2
    var target: Vector2 = p2 if player == 0 else p1
    var delta_pos: Vector2 = target - attacker
    var dir: Vector2 = delta_pos.normalized() if delta_pos.length_squared() > 0.0001 else facing[player]
    facing[player] = dir
    var reach: float = [112.0, 88.0, 105.0, 125.0, 118.0][_fighter_type(char1 if player == 0 else char2)]
    var damage: float = [16.0, 12.0, 11.0, 23.0, 17.0][_fighter_type(char1 if player == 0 else char2)]
    if _is_dark_prince_empowered(player): damage *= 1.3
    if delta_pos.length() <= reach and facing[player].dot(delta_pos.normalized()) > 0.35:
        _damage(1-player, damage)
        effects.append({"kind":"hit","pos":target,"life":0.25,"max":0.25,"color":Color("#ffe2a0")})
    effects.append({"kind":"slash","pos":attacker+dir*50,"dir":dir,"life":0.22,"max":0.22,"color":CHAR_COLORS[char1 if player == 0 else char2]})

func _ability(player: int) -> void:
    if ability_cd[player] > 0: return
    var character: int = _fighter_type(char1 if player == 0 else char2)
    var attacker: Vector2 = p1 if player == 0 else p2
    var target: Vector2 = p2 if player == 0 else p1
    var aim_delta: Vector2 = target - attacker
    var dir: Vector2 = aim_delta.normalized() if aim_delta.length_squared() > 0.0001 else facing[player]
    facing[player] = dir
    ability_cd[player] = [5.0, 4.0, 6.0, 7.0, 30.0][character]
    ability_flash[player] = 0.45
    _play_sfx("ability")
    match character:
        0: # Knight: shielded charge and heavy cleave
            if player == 0: p1 = _clamp_player(p1 + dir*135)
            else: p2 = _clamp_player(p2 + dir*135)
            if (target-attacker).length() < 245: _damage(1-player, 29)
            effects.append({"kind":"slash","pos":attacker+dir*105,"dir":dir,"life":0.45,"max":0.45,"color":Color("#f5c36d")})
        1: # Rogue: quick twin dagger strike
            if (target-attacker).length() < 175: _damage(1-player, 24)
            effects.append({"kind":"slash","pos":attacker+dir*70,"dir":dir.rotated(0.25),"life":0.35,"max":0.35,"color":Color("#80e6cb")})
            effects.append({"kind":"slash","pos":attacker+dir*70,"dir":dir.rotated(-0.25),"life":0.35,"max":0.35,"color":Color("#80e6cb")})
        2: # Druid: root zone
            if (target-attacker).length() < 260:
                roots[1-player] = 1.45
                _damage(1-player, 17)
            effects.append({"kind":"roots","pos":target,"life":0.7,"max":0.7,"color":Color("#a8d96c")})
        3: # Guardian: ground slam
            if (target-attacker).length() < 205: _damage(1-player, 34)
            effects.append({"kind":"slam","pos":attacker,"life":0.55,"max":0.55,"color":Color("#f1bd65")})
        4: # Dark Prince: ten-second shadow dominion (30s cooldown)
            var zone_center: Vector2 = attacker.lerp(target, 0.42)
            dark_zones[player] = {"center": zone_center, "radius": 285.0, "life": 10.0}
            dark_zone_ticks[player] = 0.25
            effects.append({"kind":"shadow_burst","pos":zone_center,"life":0.9,"max":0.9,"color":Color("#9b72d6")})

func _is_dark_prince_empowered(player: int) -> bool:
    var character: int = char1 if player == 0 else char2
    if character != 4 or dark_zones[player].is_empty(): return false
    if float(dark_zones[player].get("life", 0.0)) <= 0.0: return false
    var pos: Vector2 = p1 if player == 0 else p2
    return pos.distance_to(dark_zones[player].center) <= float(dark_zones[player].radius)

func _update_dark_zones(delta: float) -> void:
    for owner in range(2):
        if dark_zones[owner].is_empty(): continue
        dark_zones[owner].life = max(0.0, float(dark_zones[owner].life) - delta)
        dark_zone_ticks[owner] -= delta
        if dark_zones[owner].life <= 0.0:
            dark_zones[owner] = {}
            continue
        if dark_zone_ticks[owner] <= 0.0:
            dark_zone_ticks[owner] = 0.7
            var center: Vector2 = dark_zones[owner].center
            var radius: float = dark_zones[owner].radius
            var enemy: Vector2 = p2 if owner == 0 else p1
            for n in range(8):
                var angle: float = TAU * float(n) / 8.0
                var tentacle_pos: Vector2 = center + Vector2(cos(angle), sin(angle)) * radius * 0.68
                if enemy.distance_to(tentacle_pos) < 43.0:
                    _damage(1-owner, 5.0)
                    effects.append({"kind":"hit","pos":enemy,"life":0.2,"max":0.2,"color":Color("#a77be8")})
                    break

func _damage(player: int, amount: float) -> void:
    _play_sfx("hit")
    if player == 0:
        if mode == Mode.CAMPAIGN: amount *= 1.0 + float(campaign_chapter) * 0.08
        hp1 = max(0.0, hp1-amount)
    else:
        hp2 = max(0.0, hp2-amount)

func _update_effects(delta: float) -> void:
    for i in range(effects.size()-1,-1,-1):
        effects[i].life -= delta
        if effects[i].life <= 0: effects.remove_at(i)

func _update_hud() -> void:
    hp1_bar.value = hp1
    hp2_bar.value = hp2
    hp1_name.text = CHAR_NAMES[char1]
    hp2_name.text = CHAR_NAMES[char2]
    hp1_portrait.texture = CHAR_TEXTURES[char1]
    hp2_portrait.texture = CHAR_TEXTURES[char2]
    hp1_portrait.modulate = Color.WHITE if char1 < 5 else (Color("#fff0b8") if char1 == 5 else Color("#b5f5ff"))
    hp2_portrait.modulate = Color.WHITE if char2 < 5 else (Color("#fff0b8") if char2 == 5 else Color("#b5f5ff"))
    ability1_label.text = ABILITY_NAMES[char1] + ("  ·  ГОТОВА" if ability_cd[0] <= 0.0 else "  ·  %.1f с" % ability_cd[0])
    ability2_label.text = ABILITY_NAMES[char2] + ("  ·  ГОТОВА" if ability_cd[1] <= 0.0 else "  ·  %.1f с" % ability_cd[1])
    timer_label.text = "%02d:%02d" % [int(round_time/60), int(round_time)%60]
    if combat_status_label != null:
        combat_status_label.text = status_text if (hp1 <= 0.0 or hp2 <= 0.0 or round_time <= 0.0) else ""

func _send_remote_state() -> void:
    net_send_timer += get_process_delta_time()
    if net_send_timer > 0.05:
        net_send_timer = 0
        rpc_id(1, "_receive_remote_position", p1)

@rpc("any_peer","call_remote","unreliable")
func _receive_remote_position(pos: Vector2) -> void:
    if multiplayer.is_server(): p2 = _clamp_player(pos)

func _setup_fighter_sprites() -> void:
    var normal_shader: Shader = load("res://shaders/fighter_surface.gdshader") as Shader
    var prince_shader: Shader = load("res://shaders/void_prince.gdshader") as Shader
    if normal_shader == null or prince_shader == null:
        push_error("Arena Duel: fighter shader resource failed to load; using unshaded sprites.")
    for player_index: int in range(2):
        var fighter: Sprite2D = Sprite2D.new()
        fighter.texture = CHAR_TEXTURES[0]
        fighter.centered = true
        fighter.z_index = 2
        fighter.visible = false
        var shader_material: ShaderMaterial = ShaderMaterial.new()
        shader_material.shader = normal_shader
        fighter.material = shader_material if normal_shader != null else null
        var holder := Node2D.new()
        holder.visible = false
        add_child(holder)
        holder.add_child(fighter)
        fighter_sprites.append(fighter)
        fighter_materials.append(shader_material)
    # Cache both shader resources so changing fighters never requires disk access.
    set_meta("normal_fighter_shader", normal_shader)
    set_meta("prince_fighter_shader", prince_shader)

func _sync_fighter_sprites(tick: float) -> void:
    if fighter_sprites.size() != 2:
        return
    var positions: Array[Vector2] = [p1, p2]
    var characters: Array[int] = [char1, char2]
    for player_index: int in range(2):
        var fighter: Sprite2D = fighter_sprites[player_index]
        var character_index: int = clampi(characters[player_index], 0, CHAR_TEXTURES.size() - 1)
        var archetype: int = _fighter_type(character_index)
        var moving: bool = fighter_motion[player_index] > 0.0
        var phase: float = fighter_anim_time[player_index] * (10.0 if moving else 2.2)
        var bob: float = sin(phase) * (9.0 if moving else 3.2)
        var sway: float = sin(phase * 0.5) * (6.0 if moving else 2.0)
        if archetype == 4:
            bob += sin(tick * 2.8 + float(player_index)) * 7.0
        elif archetype == 3:
            bob *= 0.62
        var pulse: float = 1.0 + sin(tick * 2.0 + float(player_index)) * 0.018
        var width: float = (176.0 if character_index == 4 else 184.0) * pulse
        var height: float = (230.0 if character_index == 4 else 236.0) * pulse
        var attack_ratio: float = clampf(attack_flash[player_index] / 0.22, 0.0, 1.0)
        var ability_ratio: float = clampf(ability_flash[player_index] / 0.45, 0.0, 1.0)
        var lunge: Vector2 = facing[player_index] * attack_ratio * 25.0
        var recoil: float = sin(attack_ratio * PI) * 0.075
        var stride: float = sin(phase) * (0.065 if moving else 0.018)
        var tilt: float = clampf(facing[player_index].x * 0.075, -0.075, 0.075)
        if archetype == 1:
            tilt += sin(phase) * 0.035
        elif archetype == 4:
            tilt += sin(tick * 1.9 + float(player_index)) * 0.025
        var texture_size: Vector2 = CHAR_TEXTURES[character_index].get_size()
        fighter.texture = CHAR_TEXTURES[character_index]
        fighter.modulate = Color.WHITE if character_index < 5 else (Color("#fff0b8") if character_index == 5 else Color("#b5f5ff"))
        fighter.position = Vector2(positions[player_index].x + sway + lunge.x, positions[player_index].y - bob + lunge.y - height * 0.03)
        var squash: float = 1.0 - absf(stride) * 0.35 + recoil
        fighter.scale = Vector2(width / texture_size.x * (1.0 + stride), height / texture_size.y * squash)
        fighter.rotation = tilt + sin(phase * 0.5) * 0.018 - ability_ratio * 0.025
        fighter.visible = mode != Mode.MENU
        var shader_material: ShaderMaterial = fighter_materials[player_index]
        var desired_shader: Shader = (get_meta("prince_fighter_shader") as Shader) if archetype == 4 else (get_meta("normal_fighter_shader") as Shader)
        if desired_shader != null:
            if shader_material.shader != desired_shader:
                shader_material.shader = desired_shader
            shader_material.set_shader_parameter("time", tick)
            shader_material.set_shader_parameter("accent_color", CHAR_COLORS[character_index])
            shader_material.set_shader_parameter("intensity", 1.0 if archetype == 4 else (0.72 if character_index >= 5 else 0.38))

func _draw_fighter_sprite(player: int, world_pos: Vector2, character: int, tick: float) -> void:
    # Painterly 512x640 transparent character art, animated with a subtle idle/breath cycle.
    var foot_y := world_pos.y + 46.0
    var shadow_color := Color(0.10, 0.045, 0.16, 0.32) if character == 4 else Color(0.015, 0.02, 0.03, 0.38)
    draw_set_transform(Vector2(world_pos.x, foot_y), 0.0, Vector2(1.0, 0.38))
    draw_circle(Vector2.ZERO, 48.0 if character == 3 else 42.0, shadow_color)
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if character == 4:
        for aura_index in range(3):
            var aura_phase := tick * 1.25 + float(aura_index) * TAU / 3.0
            var aura_pos := world_pos + Vector2(cos(aura_phase) * (58.0 + 5.0 * sin(tick * 2.0)), -34.0 + sin(aura_phase) * 35.0)
            draw_circle(aura_pos, 13.0 + 3.0 * sin(tick * 3.0 + aura_index), Color(0.38, 0.16, 0.62, 0.16))
    else:
        draw_circle(world_pos + Vector2(0, 12), 55.0, Color(CHAR_COLORS[character].r, CHAR_COLORS[character].g, CHAR_COLORS[character].b, 0.055))
    # Character textures are rendered by dedicated Sprite2D children, synchronized in _process.
    if attack_flash[player] > 0.0:
        var flash_alpha: float = clampf(attack_flash[player] / 0.22, 0.0, 1.0) * 0.22
        draw_circle(world_pos + facing[player] * 38.0, 62.0, Color(1.0, 0.78, 0.42, flash_alpha))

func _draw_prince_tendrils(center: Vector2, tick: float) -> void:
    for n in range(8):
        var angle: float = TAU * float(n) / 8.0 + sin(tick * 2.1 + float(n)) * 0.13
        var reach: float = 72.0 + sin(tick * 3.0 + float(n) * 1.7) * 17.0
        var direction: Vector2 = Vector2(cos(angle), sin(angle))
        var base: Vector2 = center + direction * 43.0
        var bend: Vector2 = center + direction.rotated(sin(tick * 2.7 + float(n)) * 0.24) * reach * 0.72 + Vector2(0, sin(tick * 4.0 + float(n)) * 9.0)
        var tip: Vector2 = center + direction * reach + Vector2(0, sin(tick * 3.5 + float(n) * 0.8) * 15.0)
        draw_line(base, bend, Color(0.10, 0.035, 0.17, 0.9), 8.0)
        draw_line(bend, tip, Color(0.20, 0.08, 0.31, 0.92), 5.0)
        draw_circle(tip, 4.0, Color(0.52, 0.30, 0.77, 0.8))

func _draw() -> void:
    pass # 3D scene is in view3d.gd (replaces 2D arena, Soul wisps and effects)
