local broker_class_name = string.gsub(Localize("loc_class_broker_name"), "%%", "%%%%")

local localizations = {
	mod_name = {
		en = "Stimm Countdown",
		ru = "Счётчик стима",
	},
	mod_description = {
		en = "Shows stimm duration and cooldown timer for the " .. broker_class_name .. " class and duration timers of regular stimms for all classes.",
		ru = "Показывает таймер действия и перезарядки стима для класса «" .. broker_class_name .. "» и таймеры действия обычных стимов для всех классов.",
	},

	display_group = {
		en = "DISPLAY",
		ru = "ОТОБРАЖЕНИЕ",
	},
	pickup_stimms_group = {
		en = "REGULAR STIMMS",
		ru = "ОБЫЧНЫЕ СТИМЫ",
	},
	colors_group = {
		en = "COLORS",
		ru = "ЦВЕТА",
	},
	ready_timer_color_group = {
		en = "Ready State Color",
		ru = "Цвет состояния готовности",
	},
	active_timer_color_group = {
		en = "Active State Color",
		ru = "Цвет состояния действия",
	},
	cooldown_timer_color_group = {
		en = "Cooldown State Color",
		ru = "Цвет состояния перезарядки",
	},
	slot_color_group = {
		en = "Stimm Slot",
		ru = "Слот стима",
	},
	notification_group = {
		en = "NOTIFICATION",
		ru = "УВЕДОМЛЕНИЕ",
	},
	fonts_group = {
		en = "FONTS",
		ru = "ШРИФТЫ",
	},
	position_group = {
		en = "POSITION",
		ru = "ПОЗИЦИЯ",
	},
	sounds_group = {
		en = "SOUNDS",
		ru = "ЗВУКИ",
	},
	system_settings_group = {
		en = "SYSTEM SETTINGS",
		ru = "СИСТЕМНЫЕ НАСТРОЙКИ",
	},

	show_active = {
		en = "Show active timer",
		ru = "Показывать таймер действия",
	},
	show_active_tooltip = {
		en = "Show remaining stimm effect duration when active.",
		ru = "Показывать оставшееся время действия стима, когда он активен.",
	},
	show_cooldown = {
		en = "Show cooldown timer",
		ru = "Показывать таймер перезарядки",
	},
	show_cooldown_tooltip = {
		en = "Show stimm ability cooldown when recharging.",
		ru = "Показывать время перезарядки способности стима.",
	},
	show_decimals = {
		en = "Show tenths of a second",
		ru = "Показывать десятые доли секунды",
	},
	show_decimals_tooltip = {
		en = "Show time with tenths of a second (e.g. 12.5 instead of 13).",
		ru = "Показывать время с десятыми долями секунды (например, 12.5 вместо 13).",
	},
	show_charges = {
		en = "Show charges",
		ru = "Показывать заряды",
	},
	show_charges_tooltip = {
		en = "Show the number of stimm charges when the stimm can hold more than one charge.",
		ru = "Показывать число зарядов стима, когда стим может хранить больше одного заряда.",
	},
	show_next_charge_timer = {
		en = "Show next charge timer",
		ru = "Показывать таймер следующего заряда",
	},
	show_next_charge_timer_tooltip = {
		en = "Show time until the next charge when some charges are available. Requires the cooldown timer.",
		ru = "Показывать время до следующего заряда, когда часть зарядов уже есть. Работает при включённом таймере перезарядки.",
	},

	show_pickup_stimms = {
		en = "Show regular stimm timers",
		ru = "Показывать таймеры обычных стимов",
	},
	show_pickup_stimms_tooltip = {
		en = "Show remaining duration of regular stimms above the weapon slots for any class.",
		ru = "Показывать оставшееся время действия обычных стимов над слотами оружия для любого класса.",
	},
	show_heal_stimm = {
		en = "Show healing stimm timer",
		ru = "Показывать таймер лечебного стима",
	},
	show_heal_stimm_tooltip = {
		en = "Show a timer for the healing stimm. Its healing is applied instantly. Also applies to other mods that display this timer.",
		ru = "Показывать таймер лечебного стима. Лечение от него срабатывает сразу. Действует и в других модах, которые показывают этот таймер.",
	},
	pickup_stimm_color_by_type = {
		en = "Color by stimm type",
		ru = "Цвет по типу стима",
	},
	pickup_stimm_color_by_type_tooltip = {
		en = "Color each timer by stimm type. When off, the active timer color is used.",
		ru = "Окрашивать каждый таймер в цвет типа стима. Если выключено, используется цвет таймера действия.",
	},
	pickup_stimm_offset_x = {
		en = "Horizontal offset",
		ru = "Смещение по горизонтали",
	},
	pickup_stimm_offset_y = {
		en = "Vertical offset",
		ru = "Смещение по вертикали",
	},

	enable_ready_color_override = {
		en = "Custom ready color",
		ru = "Свой цвет готовности",
	},
	enable_ready_color_override_tooltip = {
		en = "Use a custom color for the icon when the stimm is ready.",
		ru = "Использовать свой цвет иконки, когда стим готов.",
	},
	ready_icon_color = {
		en = "Ready icon color",
		ru = "Цвет иконки (готов)",
	},
	enable_active_color_override = {
		en = "Custom active colors",
		ru = "Свои цвета действия",
	},
	enable_active_color_override_tooltip = {
		en = "Use custom colors for the timer and icon while the stimm is active. The icon color applies even when the timer is hidden.",
		ru = "Использовать свои цвета таймера и иконки, пока стим действует. Цвет иконки применяется, даже если таймер скрыт.",
	},
	active_countdown_color = {
		en = "Active timer color",
		ru = "Цвет таймера (активен)",
	},
	active_icon_color = {
		en = "Active icon color",
		ru = "Цвет иконки (активен)",
	},
	enable_cooldown_color_override = {
		en = "Custom cooldown colors",
		ru = "Свои цвета перезарядки",
	},
	enable_cooldown_color_override_tooltip = {
		en = "Use custom colors for the timer and icon while the stimm is recharging. The icon color applies even when the timer is hidden.",
		ru = "Использовать свои цвета таймера и иконки, пока стим перезаряжается. Цвет иконки применяется, даже если таймер скрыт.",
	},
	cooldown_countdown_color = {
		en = "Cooldown timer color",
		ru = "Цвет таймера (перезарядка)",
	},
	cooldown_icon_color = {
		en = "Cooldown icon color",
		ru = "Цвет иконки (перезарядка)",
	},
	slot_background_mode = {
		en = "Slot background color",
		ru = "Цвет фона слота",
	},
	slot_background_mode_tooltip = {
		en = "How to color the slot background when a custom icon color is applied.",
		ru = "Как окрашивать фон слота, когда применяется свой цвет иконки.",
	},
	slot_background_mode_default = {
		en = "Game default",
		ru = "Как в игре",
	},
	slot_background_mode_dimmed = {
		en = "Dimmed icon color",
		ru = "Затемнённый цвет иконки",
	},
	slot_background_mode_full = {
		en = "Same as icon",
		ru = "Цвет иконки",
	},
	color_compat_mode = {
		en = "Other recoloring mods",
		ru = "Другие моды перекраски",
	},
	color_compat_mode_tooltip = {
		en = "Choose which colors take priority when StimmsPickupIcon or markers_aio also recolors the stimm icon.",
		ru = "Выбрать, чьи цвета важнее, когда StimmsPickupIcon или markers_aio тоже перекрашивает иконку стима.",
	},
	color_compat_mode_override = {
		en = "Use this mod's colors",
		ru = "Цвета этого мода",
	},
	color_compat_mode_yield = {
		en = "Use other mod's colors",
		ru = "Цвета другого мода",
	},

	show_ready_notification = {
		en = "Notify when stimm is ready",
		ru = "Уведомлять, когда стим готов",
	},
	show_ready_notification_tooltip = {
		en = "Show a notification when the stimm is ready to use.",
		ru = "Показывать уведомление, когда стим готов к использованию.",
	},
	stimm_ready_notification = {
		en = "Stimm ready",
		ru = "Стим готов",
	},
	enable_notification_color_override = {
		en = "Custom notification colors",
		ru = "Свои цвета уведомления",
	},
	enable_notification_color_override_tooltip = {
		en = "Use custom colors for the ready notification.",
		ru = "Использовать свои цвета для уведомления о готовности.",
	},
	notification_line_color = {
		en = "Notification border color",
		ru = "Цвет рамки уведомления",
	},
	notification_icon_color = {
		en = "Notification icon color",
		ru = "Цвет иконки уведомления",
	},
	notification_background_color = {
		en = "Notification background color",
		ru = "Цвет фона уведомления",
	},
	notification_text_color = {
		en = "Notification text color",
		ru = "Цвет текста уведомления",
	},

	font_type = {
		en = "Font type",
		ru = "Тип шрифта",
	},
	font_size = {
		en = "Font size",
		ru = "Размер шрифта",
	},
	font_option_machine_medium = {
		en = "Machine Medium",
		ru = "Machine Medium",
	},
	font_option_proxima_nova_bold = {
		en = "Proxima Nova Bold",
		ru = "Proxima Nova Bold",
	},
	font_option_proxima_nova_medium = {
		en = "Proxima Nova Medium",
		ru = "Proxima Nova Medium",
	},
	font_option_itc_novarese_medium = {
		en = "ITC Novarese Medium",
		ru = "ITC Novarese Medium",
	},
	font_option_itc_novarese_bold = {
		en = "ITC Novarese Bold",
		ru = "ITC Novarese Bold",
	},

	timer_offset_x = {
		en = "Horizontal offset",
		ru = "Смещение по горизонтали",
	},
	timer_offset_y = {
		en = "Vertical offset",
		ru = "Смещение по вертикали",
	},

	enable_ready_sound = {
		en = "Enable ready sound",
		ru = "Включить звук готовности",
	},
	enable_ready_sound_tooltip = {
		en = "Play a sound when the stimm becomes ready to use.",
		ru = "Воспроизводить звук, когда стим становится готовым к использованию.",
	},
	ready_sound_event = {
		en = "Ready sound",
		ru = "Звук готовности",
	},
	preview_ready_sound = {
		en = "Preview sound",
		ru = "Предпрослушивание звука",
	},
	preview_button = {
		en = "Play",
		ru = "Воспроизвести",
	},
	sound_option_stimm_component_unlocked = {
		en = "Stimm component unlocked",
		ru = "Компонент стимулятора открыт",
	},
	sound_option_stimm_component_selected = {
		en = "Stimm component selected",
		ru = "Компонент стимулятора выбран",
	},
	sound_option_objective_updated = {
		en = "Objective update",
		ru = "Цель обновлена",
	},
	sound_option_objective_completed = {
		en = "Objective completed",
		ru = "Цель выполнена",
	},
	sound_option_new_objective = {
		en = "New objective",
		ru = "Новая цель",
	},
	sound_option_penance_completed = {
		en = "Penance completed",
		ru = "Искупление завершено",
	},
	sound_option_currency_received = {
		en = "Currency received",
		ru = "Получена валюта",
	},
	sound_option_warning = {
		en = "Warning",
		ru = "Предупреждение",
	},
	sound_option_ability_selected = {
		en = "Ability selected",
		ru = "Выбор способности",
	},
	sound_option_keystone_selected = {
		en = "Keystone selected",
		ru = "Выбор ключевого таланта",
	},
	sound_option_blessing_unlocked = {
		en = "Blessing unlocked",
		ru = "Благословение разблокировано",
	},
	sound_option_mastery_level_up = {
		en = "Mastery level up",
		ru = "Новый уровень мастерства",
	},
	sound_option_invitation_received = {
		en = "Strike Team invitation",
		ru = "Приглашение в ударную группу",
	},

	reset_button = {
		en = "Reset",
		ru = "Сбросить",
	},
	reset_color_settings = {
		en = "Reset color settings",
		ru = "Сбросить настройки цвета",
	},
	reset_color_settings_done = {
		en = "Color settings restored to defaults",
		ru = "Настройки цвета сброшены",
	},
	reset_font_settings = {
		en = "Reset font settings",
		ru = "Сбросить настройки шрифта",
	},
	reset_font_settings_done = {
		en = "Font settings restored to defaults",
		ru = "Настройки шрифта сброшены",
	},
	reset_sound_settings = {
		en = "Reset sound settings",
		ru = "Сбросить настройки звука",
	},
	reset_sound_settings_done = {
		en = "Sound settings restored to defaults",
		ru = "Настройки звука сброшены",
	},
	reset_position_settings = {
		en = "Reset position settings",
		ru = "Сбросить настройки позиции",
	},
	reset_position_settings_done = {
		en = "Position settings restored to defaults",
		ru = "Настройки позиции сброшены",
	},
}

return localizations
