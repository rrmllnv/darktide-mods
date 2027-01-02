# StimmCountdown — план изменений

План исправлений, доработок и новых функций мода `darktide-mods/StimmCountdown`.

**Статус плана (02.01.2027):** все изменения кода выполнены. Код проверен в LuaJIT на имитации игрового окружения. Остались ручные проверки в игре: пункты 4.1.3 и 4.6.4, проверки в разделах 3.1–3.5 и раздел 9.

Источники, по которым сверены игровые методы и API:

- `Darktide-Source-Code/scripts/` — исходники игры;
- `mods/dmf/scripts/mods/dmf/modules/` — актуальный DMF с виджетами `button` и `color`;
- `darktide-mods/DivisionHUD` — единственный найденный потребитель API мода.

Пути к файлам мода указаны относительно `darktide-mods/StimmCountdown/scripts/mods/StimmCountdown/`, пути к исходникам игры — относительно `Darktide-Source-Code/scripts/`, пути к коду DMF — относительно `mods/dmf/scripts/mods/dmf/modules/`. Номера строк в описаниях проблем относятся к коду до изменений.

---

## 1. Что сохраняем без изменений

**Статус:** сохранено.

- [x] Формулу расчёта перезарядки в `StimmCountdownCore.remaining_ability_cooldown`. Она совпадает с `PlayerUnitAbilityExtension._update_ability_resources` (`extension_systems/ability/player_unit_ability_extension.lua`).
- [x] Расчёт оставшегося времени эффекта как `buff:duration() * buff:duration_progress()`. `buff:duration()` уже включает бонус `syringe_duration`.
- [x] Разделение на `StimmCountdown.lua` и `StimmCountdown_core.lua`.
- [x] Кэш настроек `settings_cache`, обновляемый в `mod.on_setting_changed`.
- [x] Подключение к `HudElementPlayerWeapon.update` через `mod:hook_safe`.
- [x] Сохранение прозрачности иконки при перекраске: игра сама приглушает иконку без зарядов.
- [x] Существующие `setting_id`, чтобы не терять настройки пользователей.
- [x] Существующие поля результата `mod.stimm_countdown_api.get_display_for_unit`.

---

## 2. Порядок работ

| Этап | Содержание | Раздел | Статус |
| --- | --- | --- | --- |
| 1 | Критичные исправления: отключение мода, путь звука, цвет иконки, определение готовности | 3.1–3.4 | Выполнено |
| 2 | Остальные исправления: уведомления, зависимые настройки, сброс | 3.5–3.7 | Выполнено |
| 3 | Рефакторинг и оптимизация | 6 | Выполнено |
| 4 | Интерфейс, цвета, звук, совместимость, локализация | 4 | Код выполнен, остались проверки 4.1.3 и 4.6.4 |
| 5 | Расширение API и обновление `DivisionHUD` | 5 | Выполнено |
| 6 | Новые функции | 7 | Выполнено |

Этап 1 можно выпустить отдельно, не дожидаясь рефакторинга. Рефакторинг идёт перед доработкой интерфейса, чтобы новые настройки сразу попадали в единый файл значений по умолчанию.

---

## 3. Исправление ошибок

### 3.1. Очистка HUD при отключении мода

**Статус:** выполнено. Файлы: `StimmCountdown.lua`, `StimmCountdown_api.lua`.

**Проблема.** Очистка таймера и цветов находится внутри хука `HudElementPlayerWeapon.update` (`StimmCountdown.lua`, строки 560–567). DMF в `dmf.set_mod_state` сначала вызывает `mod:disable_all_hooks()`, поэтому этот блок никогда не выполняется. После отключения мода в миссии на экране остаются застывшее число и перекрашенная иконка.

**Изменения в `StimmCountdown.lua`:**

1. [x] Удалить проверку `if mod.is_enabled and not mod:is_enabled()` из хука.
2. [x] Добавить функцию поиска текущего элемента слота:

```lua
local function get_stimm_slot_element()
	local hud = Managers.ui and Managers.ui:get_hud()
	local handler = hud and hud:element("HudElementPlayerWeaponHandler")
	local slot_data = handler and handler._player_weapons and handler._player_weapons[STIMM_SLOT_NAME]

	return slot_data and slot_data.hud_element_player_weapon
end
```

3. [x] Добавить функцию `cleanup_stimm_slot_element(element)`, которая:
   - восстанавливает исходные цвета;
   - очищает текст, скрывает виджет `stimm_timer` и ставит `widget.dirty = true`;
   - сбрасывает состояние отслеживания перезарядки.
4. [x] Вызывать очистку в `mod.on_disabled(initial_call)`, если `initial_call` ложно.
5. [x] Вызывать очистку в `mod.on_unload(exit_game)`, если `exit_game` ложно.
6. [x] В `mod.on_enabled(initial_call)` сбрасывать состояние отслеживания перезарядки и обновлять `settings_cache`.
7. [x] В `get_display_for_unit` оставить проверку `mod:is_enabled()` без проверки существования метода.

- [ ] **Проверка.** Отключить мод во время перезарядки: таймер исчезает, цвета возвращаются. Включить мод после окончания перезарядки: уведомления и звука нет.

### 3.2. Неверный путь звука

**Статус:** выполнено. Файлы: `StimmCountdown_settings.lua`. Список звуков и миграция перенесены в этот файл. После замены списка в разделе 4.6 этого звука в моде нет, и сохранённое значение сбрасывается по пункту 3.

**Проблема.** В `StimmCountdown_data.lua` (строка 66) указан `wwise/events/weapon/play_horde_mode_heal_self_confirmation`. В `network_lookup/network_lookup.lua`, `settings/sound/sound_events.lua` и `settings/buff/hordes_buffs/hordes_buffs_utilities.lua` событие называется `wwise/events/player/play_horde_mode_heal_self_confirmation`.

**Изменения:**

1. [x] Заменить путь в списке звуков.
2. [x] При загрузке мода, если в `ready_sound_event` сохранён старый путь, записать новый через `mod:set`.
3. [x] Если сохранённого значения нет в списке звуков, записывать значение по умолчанию.

- [ ] **Проверка.** Выбрать этот звук и дождаться окончания перезарядки в обычной миссии и в режиме орды.

### 3.3. Цвет иконки не зависит от видимости таймера

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`, `StimmCountdown_settings.lua`, `StimmCountdown.lua`.

**Проблема.** Цвет выбирается по `tr.phase` (`StimmCountdown.lua`, строки 636–658), а `phase` заполняется только при видимом таймере. Если скрыть таймер действия или перезарядки, перекраска иконки для этого состояния отключается.

**Изменения:**

1. [x] В результат ядра добавить поле `state`, которое не зависит от настроек отображения: `"active"`, `"cooldown"`, `"ready"`, `"unavailable"`, `"none"`.
2. [x] Выбирать цвет иконки по `state`.
3. [x] Поле `phase` оставить в прежнем смысле: оно описывает показанный таймер. На него опирается `DivisionHUD`.

- [ ] **Проверка.** Выключить `show_active` и `show_cooldown`, включить свои цвета для обоих состояний. Иконка меняет цвет, текст не показывается.

### 3.4. Определение готовности

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`. Расчёт состояния вынесен в `fill_profile_state`. `has_cooldown` истинен и во время действия эффекта, если способность нельзя использовать. Для текста без десятых долей минимум равен `1`.

**Проблема.** `is_ready` вычисляется как отсутствие эффекта и перезарядки (`StimmCountdown_core.lua`, строка 234). В последние 0.05 с эффекта мод уже не считает его активным, а игра ещё держит восстановление заряда на паузе (`pause_resource_regen_settings` в `settings/ability/player_abilities/abilities/broker_abilities.lua`). В этот промежуток `is_ready` равен `true`.

**Изменения в `compute_pocketable_stimm_timer_state`:**

1. [x] `has_active_buff = true`, пока бафф существует. Для `syringe_broker_buff` это совпадает с условием, по которому игра держит паузу восстановления.
2. [x] Готовность способности брать из `ability_extension:can_use_ability(ability_type)`, как в `ui/hud/elements/player_ability/hud_element_player_ability.lua`.
3. [x] Правила состояния:
   - `has_active_buff` → `state = "active"`;
   - иначе, если `not ability_extension:ability_enabled(ability_type)` → `state = "unavailable"`;
   - иначе, если `can_use_ability` → `state = "ready"`;
   - иначе → `state = "cooldown"`.
4. [x] `is_ready = state == "ready"`. `has_cooldown` означает, что способность включена и её нельзя использовать, даже если оставшееся время сейчас не вычисляется.
5. [x] Порог 0.05 с убрать из определения состояния. Для текста с десятыми долями показывать минимум `0.1`, чтобы не выводить `0.0`.
6. [x] Если `state == "cooldown"` и время не вычисляется, текст скрывать, а цвет состояния применять.

- [ ] **Проверка.** Включить свой цвет готовности и проследить конец действия стима: цвет готовности не мигает. Уведомление приходит в момент, когда стим действительно можно использовать.

### 3.5. Единое отслеживание окончания перезарядки

**Статус:** выполнено. Файлы: `StimmCountdown.lua`, `StimmCountdown_notify.lua`. Флаг хранится в поле `_stimmcountdown_was_on_cooldown`.

**Проблема.** Звук и уведомление используют разные флаги: `_stimmcountdown_was_on_cooldown` и пару `_stimm_ready_prev`, `_stimm_prev_has_cooldown`. Флаги уведомления обновляются только при включённых уведомлениях, поэтому после повторного включения настройки приходит запоздалое уведомление.

**Изменения:**

1. [x] Заменить три флага одним состоянием на элементе слота: `was_on_cooldown`.
2. [x] Обновлять его каждый кадр независимо от настроек:
   - если `has_cooldown` → `was_on_cooldown = true`;
   - если `was_on_cooldown` и `is_ready` → сбросить флаг и вызвать `on_stimm_became_ready()`;
   - если `state == "unavailable"` или профиль не найден → сбросить флаг.
3. [x] Внутри `on_stimm_became_ready()` проверять `show_ready_notification` и `enable_ready_sound`.
4. [x] Сбрасывать флаг в `mod.on_enabled` и `mod.on_disabled`.

- [ ] **Проверка.** Выключить уведомления во время перезарядки, дождаться её окончания и включить снова: уведомления нет. Следующая перезарядка завершается одним уведомлением.

### 3.6. Зависимые настройки

**Статус:** выполнено. Файлы: `StimmCountdown_data.lua`.

**Проблема.** DMF не читает поле `disabled` у виджетов настроек. В актуальном DMF вложенные `sub_widgets` переключателя автоматически скрываются, когда он выключен (`update_widget_set_visibility` в `ui/options/mod_options.lua`). Это работает и при вложенности в несколько уровней: вместе со скрытым переключателем скрываются все его вложенные настройки.

**Изменения в `StimmCountdown_data.lua`:**

1. [x] Удалить все поля `disabled = function() ... end`.
2. [x] Перенести `ready_sound_event` в `sub_widgets` переключателя `enable_ready_sound`.
3. [x] Вынести `show_ready_notification` в отдельную верхнюю группу `notification_group` («Уведомление») и перенести `enable_notification_color_override` вместе с его цветами в `sub_widgets` этого переключателя. Прежнюю группу `notification_color_group` удалить.

### 3.7. Сброс настроек

**Статус:** выполнено. Файлы: `StimmCountdown_data.lua`, `StimmCountdown_settings.lua`, `StimmCountdown.lua`, `StimmCountdown_localization.lua`.

**Проблема.** Пустой пункт `{ text = "", value = 0 }` проходит через `mod:localize` и отображается как `<>`. После сброса выводится название действия.

**Изменения:**

1. [x] Заменить три выпадающих списка кнопками DMF:

```lua
{
	setting_id = "reset_color_settings",
	type = "button",
	button_text = "reset_button",
	button_trigger = "held",
	function_name = "reset_color_settings",
}
```

   Правила для всех кнопок DMF в этом плане (`validate_button_data` в `core/options.lua`):
   - `button_text` и `function_name` обязательны. Без любого из этих полей DMF не загрузит мод;
   - `button_text` — ключ локализации подписи на самой кнопке, `setting_id` — ключ локализации названия строки;
   - DMF вызывает `mod[function_name]()` без аргументов;
   - `button_trigger` принимает `"pressed"` (по умолчанию) или `"held"`;
   - у кнопки с `"held"` DMF сам добавляет перед подписью подсказку об удержании (`Localize("loc_input_hold")`), поэтому в `button_text` её не дублировать;
   - время удержания по умолчанию 1 секунда. Его можно изменить необязательным полем `button_hold_duration` (положительное число секунд). Для кнопок сброса оставить значение по умолчанию.
2. [x] Объявить `mod.reset_color_settings`, `mod.reset_font_settings`, `mod.reset_sound_settings`. Каждая записывает значения своей группы из общего файла значений по умолчанию (раздел 6.5), один раз обновляет кэш и показывает сообщение.
3. [x] Добавить строки локализации:
   - `reset_button` — «Reset» / «Сбросить»;
   - `reset_color_settings_done` — «Color settings restored to defaults» / «Настройки цвета сброшены»;
   - `reset_font_settings_done` — «Font settings restored to defaults» / «Настройки шрифта сброшены»;
   - `reset_sound_settings_done` — «Sound settings restored to defaults» / «Настройки звука сброшены».
4. [x] Добавить `mod.on_settings_reset`, который обновляет `settings_cache` после общего сброса средствами DMF. DMF сбрасывает все настройки мода, включая скрытые, вызывает для каждой `on_setting_changed`, а затем `on_settings_reset`.
5. [x] Удалить старые сохранённые значения этих трёх ключей через `mod:set(key, nil)`.

---

## 4. Интерфейс и настройки

### 4.1. Перекраска фона слота

**Статус:** выполнено частично, осталась проверка в игре. Файлы: `StimmCountdown_colors.lua`, `StimmCountdown_settings.lua`, `StimmCountdown_data.lua`. `slot_background_mode` входит в группу сброса цветов и размещена в подгруппе `slot_color_group`. Каналы R и B не переставляются: игра красит этот материал тем же цветом, что и текст (`ui/hud/elements/mission_objective_feed/hud_element_mission_objective_feed_definitions.lua`).

**Проблема.** Настройка «Цвет иконки» красит тем же цветом иконку, полосу и фон слота. По умолчанию текст таймера того же цвета, что снижает контраст.

**Изменения:**

1. [x] Настройка цвета иконки красит только иконку и полосу.
2. [x] Добавить настройку `slot_background_mode` (dropdown) в группу цветов:
   - `"default"` — фон игры, значение по умолчанию;
   - `"dimmed"` — затемнённый цвет иконки: каналы RGB умножаются на 0.4, альфа 255;
   - `"full"` — прежнее поведение, тот же цвет, что у иконки.
3. [ ] В режиме `"dimmed"` проверить в игре, что материал `content/ui/materials/hud/backgrounds/terminal_background_weapon` отображает цвет ожидаемо. Автор `StimmsPickupIcon` меняет местами каналы R и B для этого фона. Если проверка подтвердит перестановку, применять её только к фону.
4. [x] При смене режима на `"default"` сразу восстанавливать исходный цвет фона.

### 4.2. Названия настроек готовности

**Статус:** выполнено. Файлы: `StimmCountdown_localization.lua`.

Ключи `setting_id` не менять, обновить только тексты:

| Ключ | en | ru |
| --- | --- | --- |
| `ready_timer_color_group` | Ready State Color | Цвет состояния готовности |
| `enable_ready_color_override` | Custom ready color | Свой цвет готовности |
| `enable_ready_color_override_tooltip` | Use a custom color for the icon when the stimm is ready. | Использовать свой цвет иконки, когда стим готов. |

Аналогично уточнить подсказки для состояний действия и перезарядки: цвет иконки применяется независимо от показа таймера.

### 4.3. Выбор цвета

**Статус:** выполнено. Файлы: `StimmCountdown_settings.lua`, `StimmCountdown_data.lua`, `StimmCountdown.lua`, `StimmCountdown_localization.lua`.

**Проблема.** Девять списков содержат больше 400 цветов из `Color.list`, а DMF показывает по 5 строк.

**Изменения:**

1. [x] Заменить каждый список цвета виджетом DMF `type = "color"`. Значение хранится как таблица `{ a, r, g, b }` в диапазоне 0–255.
2. [x] `has_alpha = true` только для `notification_background_color`. Для остальных `has_alpha = false`: в этом режиме DMF при изменении цвета ставит альфу 255.
3. [x] Значения по умолчанию получать из тех же имён `Color`, что используются сейчас. Кнопки сброса из раздела 3.7 записывают эти же таблицы.
4. [x] Миграцию выполнять в начале `StimmCountdown_data.lua`, до того как DMF инициализирует настройки. DMF не проверяет сохранённое значение цвета и не преобразует старые строки. Виджет `color` ожидает таблицу и сломается на сохранённой строке.
   - Мигрировать все девять настроек независимо от того, включены ли свои цвета: `ready_icon_color`, `active_countdown_color`, `active_icon_color`, `cooldown_countdown_color`, `cooldown_icon_color`, `notification_text_color`, `notification_icon_color`, `notification_background_color`, `notification_line_color`. DMF создаёт виджеты всех модов сразу при открытии меню, в том числе скрытые (`_setup_settings_config` в `ui/options/dmf_options_view.lua`). Одна оставшаяся строка вызовет ошибку при открытии всего меню настроек модов.
   - Имя старого цвета проверять по `Color.list`. В `Color` есть служебные поля `list`, `short_list`, `lerp`, `rgb_to_hsv`, `hsv_to_rgb`, `hsv_lerp`, поэтому проверки `Color[name]` недостаточно. Для проверки один раз построить словарь `table.set(Color.list)`.
   - Строка с именем из `Color.list` → `Color[name](alpha, true)`. `alpha` равна 180 для `notification_background_color` и 255 для остальных.
   - Неизвестная строка, некорректная таблица или значение другого типа → значение по умолчанию. Корректная таблица содержит четыре числа в диапазоне 0–255.
   - Если значения нет (`nil`), ничего не записывать: DMF сам подставит `default_value`.
5. [x] `resolve_color_from_setting_value` принимает таблицу из четырёх чисел и приводит каналы к целым в диапазоне 0–255.
6. [x] Читать цвета через `mod:get` только при заполнении `settings_cache`, а во время работы брать их из кэша. `mod:get` копирует таблицу при каждом вызове (`core/settings.lua`).
7. [x] В `mod.on_setting_changed(setting_id)` обновлять в `settings_cache` только одну изменённую настройку. Пока пользователь тянет ползунок цвета, DMF вызывает этот обработчик на каждое изменение. Полный `refresh_settings()` оставить для загрузки, включения мода и сброса настроек. Для настроек, чьи имена в кэше отличаются от `setting_id` (например, `enable_ready_color_override` → `enable_ready_override`), задать соответствие в `StimmCountdown_settings.lua`.
8. [x] Удалить генерацию `color_options` и локализацию всех цветов `Color.list`.

### 4.4. Прозрачность фона уведомления

**Статус:** выполнено. Файлы: `StimmCountdown_settings.lua`.

1. [x] Значение по умолчанию для `notification_background_color` — `Color.terminal_grid_background(180, true)`.
2. [x] При миграции старого строкового значения ставить альфу 180.
3. [x] Прозрачность настраивается каналом альфы виджета `color`.

### 4.5. Один звук при готовности

**Статус:** выполнено. Файлы: `StimmCountdown_notify.lua`.

**Проблема.** Уведомление типа `custom` само проигрывает `notification_default_enter`, и вместе со своим звуком получаются два сигнала.

**Изменения:**

1. [x] Если включены уведомление и свой звук, передавать звук четвёртым аргументом события и не проигрывать его отдельно:

```lua
Managers.event:trigger("event_add_notification_message", "custom", data, nil, ready_sound_event)
```

2. [x] Если включён только звук, проигрывать его через `Managers.ui:play_2d_sound(ready_sound_event)`.
3. [x] Цвет текста уведомления передавать в штатном поле `line_1_color` вместо разметки `{#color(...)}`.
4. [x] Учесть, что при заполненной ленте (больше 5 уведомлений) звук прозвучит вместе с появлением уведомления из очереди.

### 4.6. Список звуков и предпрослушивание

**Статус:** выполнено частично, осталась проверка в игре. Файлы: `StimmCountdown_settings.lua`, `StimmCountdown_data.lua`, `StimmCountdown_notify.lua`, `StimmCountdown.lua`, `StimmCountdown_localization.lua`. Прежний список звуков заменён целиком.

1. [x] Заменить список звуков. При открытом меню DMF действует состояние Wwise `options` = `ingame_menu`: оно снижает громкость игровых звуков на 9 дБ и включает фильтр LPF 60, а для `play_hud_heal_2d` это применяется дважды. Кроме того, `play_horde_mode_*`, `play_indicator_crit` и `play_indicator_weakspot` загружаются отдельными пакетами по необходимости. В новый список входят только события, чей ресурс `wwise_event` лежит внутри `packages/boot_assets` и чья цепочка микшеров и шин не зависит от состояний Wwise. Значение по умолчанию — первый звук. Сохранённые старые значения сбрасываются на него.

| Событие `wwise/events/ui/` | en | ru |
| --- | --- | --- |
| `play_ui_stimm_talents_unlock` | Stimm component unlocked | Компонент стимулятора открыт |
| `play_ui_stimm_talents_keystone_select` | Stimm component selected | Компонент стимулятора выбран |
| `play_hud_objective_part_done` | Objective update | Цель обновлена |
| `play_hud_tg_objective_complete` | Objective completed | Цель выполнена |
| `play_hud_tg_new_objective` | New objective | Новая цель |
| `play_hud_notifications_item_tier_1` | Penance completed | Искупление завершено |
| `play_hud_notifications_credits_received` | Currency received | Получена валюта |
| `play_hud_notifications_warning` | Warning | Предупреждение |
| `play_ui_talents_ability_select` | Ability selected | Выбор способности |
| `play_ui_talents_keystone_select` | Keystone selected | Выбор ключевого таланта |
| `play_ui_mastery_trait_unlocked` | Blessing unlocked | Благословение разблокировано |
| `play_ui_eor_mastery_xp_level_up` | Mastery level up | Новый уровень мастерства |
| `play_ui_social_receive` | Strike Team invitation | Приглашение в ударную группу |

2. [x] Добавить кнопку `preview_ready_sound` сразу после `ready_sound_event` в `sub_widgets` переключателя `enable_ready_sound`:

```lua
{
	setting_id = "preview_ready_sound",
	type = "button",
	button_text = "preview_button",
	button_trigger = "pressed",
	function_name = "preview_ready_sound",
}
```

   Объявить `mod.preview_ready_sound`, которая вызывает `Managers.ui:play_2d_sound(settings_cache.ready_sound_event)`. Добавить строки локализации:
   - `preview_ready_sound` — «Preview sound» / «Предпрослушивание звука»;
   - `preview_button` — «Play» / «Воспроизвести».
3. [x] Проигрывать звук при смене `ready_sound_event` в `mod.on_setting_changed`. Общий сброс DMF вызывает `on_setting_changed` для каждой настройки, а затем `on_settings_reset`. Поэтому воспроизведение откладывать до следующего `mod.update` и отменять его в `mod.on_settings_reset`. Проигрывать только при фактическом изменении значения и включённом `enable_ready_sound`.
4. [ ] Вручную проверить каждый звук списка в обычной миссии, в режиме орды и в главном меню. Звуки, которые где-то не слышны, убрать из списка.

### 4.7. Совместимость с модами перекраски

**Статус:** выполнено. Файлы: `StimmCountdown_compat.lua`, `StimmCountdown_colors.lua`, `StimmCountdown.lua`, `StimmCountdown_data.lua`. `color_compat_mode` размещена в подгруппе `slot_color_group` группы цветов. Сохранённые значения возвращаются во все поля при любом восстановлении.

**Проблема.** `StimmsPickupIcon` (`show_self_weapon_color`) и `markers_aio` (`broker_stimm_enable`) каждый кадр перекрашивают иконку `syringe_broker_pocketable` в том же хуке. Результат зависит от порядка загрузки.

**Изменения:**

1. [x] В `mod.on_all_mods_loaded` запомнить ссылки `get_mod("StimmsPickupIcon")` и `get_mod("markers_aio")`.
2. [x] Добавить настройку `color_compat_mode`:
   - `"override"` — цвета `StimmCountdown` имеют приоритет, значение по умолчанию;
   - `"yield"` — если другой мод красит эту иконку, `StimmCountdown` не трогает цвета слота.
3. [x] Для режима `"override"` применять цвета в `mod:hook("HudElementPlayerWeaponHandler", "draw", ...)` перед вызовом оригинала. К этому моменту все `hook_safe` на `update` уже выполнены.
4. [x] В режиме `"yield"` проверять, что другой мод включён и его настройка активна. Проверку выполнять при загрузке и не чаще раза в секунду.
5. [x] При восстановлении цветов, если другой мод красит иконку, возвращать сохранённые значения во все поля. Для `markers_aio`, который не трогает `default_color` и `highlight_color`, это обязательно. Текущий `color` другой мод перезапишет сам в следующем кадре.
6. [x] Перед первой записью подставлять в каждое поле собственную копию таблицы цвета и дальше менять её на месте. Это исключает изменение общих таблиц, которые `StimmsPickupIcon` подставляет в стиль. Если другой мод заменил таблицу, снова подставлять свою.

### 4.8. Русская локализация

**Статус:** выполнено. Файлы: `StimmCountdown_localization.lua`.

1. [x] Выбрать единый термин. В моде чаще всего используется «стим», поэтому привести все строки к нему: «Счётчик стима», «Стим готов», «Лечение стимом от союзника».
2. [x] Название класса брать из игры: `Localize("loc_class_broker_name")` (ключ из `settings/archetype/archetypes/broker_archetype.lua`). Подставлять его в `mod_description` для `en` и `ru`. Если в строке игры встретится `%`, экранировать его как `%%`, потому что DMF пропускает строки через `string.format`.
3. [x] Расставить пропущенные запятые перед «когда» и исправить формулировки:
   - «Показывать десятичные» → «Показывать десятые доли секунды»;
   - «Использовать свои цвета таймера и иконки в активности» → «Использовать свои цвета таймера и иконки, пока стим действует»;
   - «HUD когерентность включена» → «Сплочённость: вход».
4. [x] Выровнять регистр английских подписей в одном стиле.

### 4.9. Немецкая, французская и китайская локализация

**Статус:** выполнено. Файлы: `StimmCountdown_localization.lua`.

1. [x] Добавить для всех строк переводы `de`, `fr` и `zh-cn`, чтобы набор языков совпадал с `HolyLight`.
2. [x] Использовать официальные термины игры: Aufputschmittel / stimulant / 兴奋剂, Abklingzeit / temps de recharge / 冷却时间, Aufladungen / charges / 充能, а также названия компонентов стимулятора, искуплений, ключевых талантов, благословений, мастерства и ударной группы.
3. [x] Подставлять `broker_class_name` в `mod_description` на всех языках. Название мода и названия шрифтов не переводить.

---

## 5. API для других модов

### 5.1. Числовые значения

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`, `StimmCountdown_api.lua`.

Добавить в результат `get_display_for_unit`:

| Поле | Значение |
| --- | --- |
| `state` | Состояние из раздела 3.3 |
| `remaining_time` | Оставшиеся секунды показанного таймера, иначе 0 |
| `total_time` | Полная длительность показанного таймера, иначе 0 |
| `progress` | `remaining_time / total_time` в диапазоне 0–1 |
| `buff_remaining_time`, `buff_total_time` | Время активного эффекта |
| `cooldown_remaining_time`, `cooldown_total_time` | Время перезарядки |
| `buff_template` | Имя шаблона активного эффекта или `nil` |
| `charges`, `max_charges` | `remaining_ability_charges` и `max_ability_charges` |

`cooldown_total_time` считать как `ability_extension:get_ability_resource_cost_per_charge(ability_type)`, делённое на ту же скорость восстановления, что и в `remaining_ability_cooldown`.

Добавить в корень API поле `version = 2`.

### 5.2. Корректные флаги состояния

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`. `state`, `has_cooldown` и `is_ready` описывают способность профиля. `has_active_buff`, `buff_template` и время эффекта не зависят от `show_active`: сначала учитывается эффект профиля, затем эффект другого стима. Без профиля активный эффект даёт `state = "active"`.

1. [x] Если профиль найден и таймер скрыт, возвращать заполненный результат с `visible = false`, `text = ""`, `phase = "none"` и настоящими `is_ready`, `has_cooldown`, `has_active_buff`. `DivisionHUD` проверяет `r.visible`, поэтому для него поведение не меняется.
2. [x] Для обычных стимов `has_matched_pocketable` отражает только наличие профиля способности.
3. [x] `profile_id` всегда содержит `id` профиля или `nil`. Имя эффекта передаётся в `buff_template`.

### 5.3. Общая логика выбора таймера

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`. Эффекты обычных стимов, у которых `buff:finished()` истинен, пропускаются: на клиенте они остаются в списке до подтверждения удаления сервером. Лечебный стим учитывается только при включённом `show_heal_stimm`.

1. [x] Удалить отдельную ветку `player_archetype == "broker"` в `compute_timer_display_for_consuming_mods`.
2. [x] Порядок выбора:
   1. активный эффект профиля, если `show_active`;
   2. активный эффект из `buff_entries`, если `show_active`;
   3. перезарядка профиля, если `show_cooldown`;
   4. скрытый результат с состоянием профиля.
3. [x] Это меняет поведение в одном случае: если во время перезарядки союзник применил к игроку обычный стим, API покажет его эффект. В собственном интерфейсе мода такой эффект появится после добавления отдельного HUD-элемента (раздел 7.1).

### 5.4. Ограничение `syringe_broker_buff` по классу

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`.

**Уточнение к первоначальному разбору.** Шаблон `syringe_broker_pocketable` содержит действие `action_use_ally`, но из-за `auto_use = true` стим сразу применяется на себя, когда кнопка атаки не нажата. Союзникам этот эффект в обычной игре передаётся через поле стима отдельным баффом `syringe_broker_buff_stimm_field` без фиксированной длительности.

**Изменение.** Убрать `archetype_name = "broker"` у записи `syringe_broker_buff` в `buff_entries`. Это безопасное упрощение с низким приоритетом: бафф без ограничения будет показан у любого класса, если окажется на игроке.

### 5.5. Настройки и защита данных

**Статус:** выполнено. Файлы: `StimmCountdown_api.lua`, `StimmCountdown_core.lua`.

1. [x] В `get_display_for_unit` передавать `settings_cache`.
2. [x] Внутренний код использует собственные таблицы профилей. В API отдавать их копии, чтобы внешний мод не мог изменить работу `StimmCountdown`.

### 5.6. Обновление `DivisionHUD`

**Статус:** выполнено. Файлы: `hud_element_division_hud.lua`.

В `darktide-mods/DivisionHUD/scripts/mods/DivisionHUD/hud/hud_element_division_hud.lua`:

1. [x] Вызывать `get_stimm_countdown_display_for_player_unit` один раз за обновление слота и передавать результат в `apply_right_slot_icon_color`.
2. [x] Брать число из `remaining_time`, а разбор `text` оставить запасным вариантом для старых версий `StimmCountdown`.

---

## 6. Качество кода и производительность

### 6.1. Перерисовка только при изменениях

**Статус:** выполнено. Файлы: `StimmCountdown.lua`. `show_timer_widget` дополнительно принимает текст и цвет счётчика зарядов. Ранние выходы скрывают виджет через `cleanup_stimm_slot_element`.

1. [x] Вынести обновление виджета в две функции: `hide_timer_widget(widget)` и `show_timer_widget(widget, text, color, offset_x, offset_y)`.
2. [x] Ставить `widget.dirty = true` только если изменились видимость, текст, цвет, шрифт, размер или позиция.
3. [x] Использовать один признак видимости — `widget.content.visible`, как в игровом коде.
4. [x] Все ранние выходы из хука вызывают `hide_timer_widget`. Сейчас часть из них скрывает виджет без `dirty`.
5. [x] Вертикальное смещение записывать в `widget.offset[2]`, как это делает `HudElementPlayerWeapon.set_height_offset`.

### 6.2. Меньше работы в каждом кадре

**Статус:** выполнено. Файлы: `StimmCountdown.lua`, `StimmCountdown_core.lua`.

1. [x] Брать игрока из `self._data.player`, `ability_extension` из `self._ability_extension`, `buff_extension` из `self._parent:player_extensions().buff`.
2. [x] Ядро принимает контекст `{ player, player_unit, ability_extension, buff_extension }`.
3. [x] Передавать `settings_cache` напрямую.
4. [x] Для внутреннего HUD переиспользовать одну таблицу результата.
5. [x] Проверку наличия методов `ability_extension` выполнять один раз на экземпляр расширения. При отсутствии метода писать одно предупреждение через `mod:warning`.
6. [x] Имена статов `*_resource_flat_regen`, `*_resource_regen_modifier`, `*_resource_regen_multiplier` собирать заранее.
7. [x] Форматировать строку заново только при изменении округлённого значения.
8. [x] Для чужих классов выходить из хука сразу, если `self._ability_extension:ability_is_equipped("pocketable_ability")` пусто.

### 6.3. Один проход по баффам и кэш

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`, `StimmCountdown_api.lua`, `StimmCountdown.lua`.

1. [x] Построить словарь `buff_entries_by_template`.
2. [x] Искать все нужные эффекты за один проход по `buff_extension:buffs()`.
3. [x] Пропускать перебор, если `buff_extension:has_keyword("syringe")` ложно. Ключевые слова обновляются в конце `PlayerUnitBuffExtension.fixed_update` и могут отставать на один тик, поэтому перебор всё равно выполнять, пока `ability_extension:is_ability_resource_regen_paused(ability_type)` истинно.
4. [x] Кэшировать результат API по ключу `player_unit` и `Managers.time:time("main")`. Сбрасывать кэш при изменении настроек и выходе из `StateGameplay`.
5. [x] В описании API указать, что возвращённую таблицу нельзя изменять.

### 6.4. Публичные методы игры

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`, `StimmCountdown_api.lua`.

1. [x] `buff_extension._buffs_by_index` → `buff_extension:buffs()` с циклом `for i = 1, #buffs`.
2. [x] `ability_extension._buff_extension` → `buff_extension`, переданный аргументом.
3. [x] `buff:template().name` → `buff:template_name()`.
4. [x] Убрать запасное значение `duration or 15`: баффы без длительности пропускать.
5. [x] Для API использовать `Managers.player:local_player_safe(1)`.

### 6.5. Устранение дублирования

**Статус:** выполнено. Файлы: `StimmCountdown_settings.lua`, `StimmCountdown_colors.lua`, `StimmCountdown_core.lua`, `StimmCountdown.lua`. `StimmCountdown.lua` берёт уже загруженный в `StimmCountdown_data.lua` экземпляр настроек.

1. [x] Создать `StimmCountdown_settings.lua` с таблицей значений по умолчанию, группами для сброса, списками звуков и шрифтов. Подключать его через `mod:io_dofile` в `StimmCountdown_data.lua` и `StimmCountdown.lua`.
2. [x] Заменить повторяющиеся блоки работы с цветами списком полей и одним циклом:

```lua
local COLOR_TARGETS = {
	{ widget = "icon", style = "icon", field = "color", role = "icon" },
	{ widget = "icon", style = "icon", field = "default_color", role = "icon" },
	{ widget = "icon", style = "icon_cooldown_done", field = "color", role = "icon" },
	{ widget = "background", style = "line", field = "color", role = "icon" },
	{ widget = "background", style = "line", field = "default_color", role = "icon" },
	{ widget = "background", style = "line", field = "highlight_color", role = "icon" },
	{ widget = "background", style = "background", field = "color", role = "background" },
}
```

   Поля `icon.highlight_color`, `icon_cooldown_done.default_color` и `icon_cooldown_done.highlight_color` игра не использует, их можно не трогать.
3. [x] При восстановлении пересчитывать текущий цвет иконки и полосы по `self._wield_anim_progress`, повторяя формулу из `HudElementPlayerWeapon.set_wield_anim_progress`.
4. [x] Вынести форматирование секунд в одну функцию `format_seconds`.
5. [x] Убрать длинный список локальных копий полей `settings_cache` внутри хука.

### 6.6. Удаление мёртвого кода

**Статус:** выполнено. Файлы: `StimmCountdown.lua`, `StimmCountdown_data.lua`, `StimmCountdown_localization.lua`.

- [x] `ready_countdown_color` в кэше, `refresh_settings`, локализации и закомментированный блок в `StimmCountdown_data.lua`.
- [x] `READY_COLOR`, если он больше нигде не нужен.
- [x] `UIFontSettings` и `hud_body_font_settings` в `StimmCountdown_data.lua`.
- [x] Запасной путь воспроизведения звука через `Managers.world`.
- [x] `visible = false` в описании pass. Начальную видимость задавать третьим аргументом `UIWidget.create_definition(passes, "background", { visible = false })`.
- [x] `definitions.scenegraph_definition = definitions.scenegraph_definition or {}`.
- [x] 12 неиспользуемых строк локализации: девять `default_*_option`, `sound_option_pick_up_ammo`, `sound_option_backstab_indicator_melee`, `sound_option_backstab_indicator_ranged`.

### 6.7. Пакет иконки

**Статус:** выполнено. Файлы: `StimmCountdown_notify.lua`, `StimmCountdown.lua`. Выбран рекомендуемый вариант. `Required.md` оставлен без изменений.

`ConstantElementNotificationFeed._create_notification_entry` сам загружает пакет иконки и освобождает его при удалении уведомления. При этом `darktide-mods/Required.md` требует удерживать такие пакеты, а в `message.txt` есть падение при выгрузке именно `content/ui/materials/icons/pocketables/hud/syringe_broker` в версии игры 1.11.0.

**Рекомендуемый вариант — сохранить удержание и исправить загрузку:**

1. [x] Перед загрузкой проверять `Application.can_get_resource("package", STIMM_ICON_MATERIAL)`. Если пакета нет, один раз записать `mod:warning` и показывать уведомление без иконки.
2. [x] Убрать `pcall`, который скрывает ошибки.
3. [x] Загружать пакет через `mod:load_package(name)` и освобождать через `mod:unload_package(name)` в `mod.on_unload`. Перед обоими вызовами проверять `mod:package_status(name)`. Метод возвращает `"loading"`, `"loaded"` или `nil`, если пакет не загружался:
   - загружать, только если статус `nil`, потому что повторная загрузка считается ошибкой;
   - освобождать, только если статус не `nil`, потому что выгрузка незагруженного пакета тоже считается ошибкой. Это нужно, например, если пакета нет или `mod.on_all_mods_loaded` ещё не вызывался.
4. [x] Убрать повторный вызов загрузки перед каждым уведомлением.

**Альтернатива (не выбрана).** Полностью удалить ручную загрузку. Допустимо только после проверки сценария из `message.txt`: несколько миссий подряд и выход из миссии, пока уведомление на экране. В этом случае обновить раздел `StimmCountdown` в `Required.md`.

---

## 7. Новые функции

### 7.1. Таймер обычных стимов для всех классов

**Статус:** выполнено. Файлы: `hud_element_stimm_countdown.lua`, `StimmCountdown_core.lua`, `StimmCountdown_compat.lua`, `StimmCountdown.lua`, `StimmCountdown_data.lua`, `StimmCountdown_localization.lua`. Настройки собраны в группе `pickup_stimms_group`. При выключенном `pickup_stimm_color_by_type` используется общий цвет таймера действия.

После использования обычного стима предмет удаляется из `slot_pocketable_small`, и `HudElementPlayerWeaponHandler` уничтожает элемент слота. Поэтому нужен отдельный HUD-элемент.

**Поддерживаемые эффекты** (`settings/buff/syringe_buff_templates.lua`):

| Бафф | Предмет | Цвет по умолчанию |
| --- | --- | --- |
| `syringe_speed_boost_buff` | `syringe_speed_boost_pocketable` | `{ 255, 0, 127, 218 }` |
| `syringe_power_boost_buff` | `syringe_power_boost_pocketable` | `{ 255, 205, 51, 26 }` |
| `syringe_ability_boost_buff` | `syringe_ability_boost_pocketable` | `{ 255, 230, 192, 13 }` |
| `syringe_heal_corruption_buff` | `syringe_corruption_pocketable` | `{ 255, 38, 205, 26 }` |
| `syringe_broker_buff` (если у игрока нет профиля) | `syringe_broker_pocketable` | `{ 255, 208, 69, 255 }` |

Цвета взяты из `DIVISION_STIMM_SLOT_TYPE_COLORS` в `DivisionHUD`. Варианты `*_stimm_field` не отслеживаются.

**Реализация:**

1. [x] Создать `hud_element_stimm_countdown.lua` с классом `HudElementStimmCountdown`, наследником `HudElementBase`.
2. [x] Зарегистрировать элемент и задать слой отрисовки:

```lua
UIHudSettings.element_draw_layers.HudElementStimmCountdown = 301

mod:register_hud_element({
	class_name = "HudElementStimmCountdown",
	filename = "StimmCountdown/scripts/mods/StimmCountdown/hud_element_stimm_countdown",
	use_hud_scale = true,
	visibility_groups = { "alive", "communication_wheel", "tactical_overlay", "player_in_danger_zone" },
	validation_function = function(params)
		local game_mode_name = Managers.state.game_mode:game_mode_name()

		return not params.renderer_name and game_mode_name ~= "hub" and game_mode_name ~= "prologue_hub"
	end,
})
```

   `params.renderer_name` задаётся только для HUD наблюдателя, так элемент не попадёт туда.
3. [x] Данные игрока брать из `self._parent:player()` и `self._parent:player_extensions()`.
4. [x] Позиция: корневой узел повторяет `weapon_pivot` из `ui/hud/elements/player_weapon_handler/hud_element_player_weapon_handler_definitions.lua`, а его текущие координаты и выравнивание копируются из `handler._ui_scenegraph.weapon_pivot` (`position`, `horizontal_alignment`, `vertical_alignment`), где `handler = self._parent:element("HudElementPlayerWeaponHandler")`. Вложенный узел размером `size_small` выравнивается по правому нижнему углу. Элемент ставится над верхним слотом оружия: смещение вверх равно сумме высот слотов из `handler._player_weapons_array` и `weapon_spacing[2]`. Высоту каждого слота считать по `data.wield_progress` так же, как в `HudElementPlayerWeaponHandler.update`.
5. [x] Содержимое: текст таймера в цвете типа стима и иконка. Иконку брать из `MasterItems.get_cached()["content/items/pocketable/<предмет>"].hud_icon`, загружать как отдельный пакет по правилам раздела 6.7 и показывать только после загрузки. Если отдельного пакета нет, выводить только текст.
6. [x] `syringe_heal_corruption_buff` не имеет `unique_buff_id` и может действовать одновременно с другим стимом. Показывать до двух строк, по одной на эффект. Если у игрока есть профиль `broker_syringe`, его собственный эффект остаётся в слоте оружия, а этот элемент показывает только обычные стимы.
7. [x] Шрифт и десятые доли берутся из общих настроек.
8. [x] Скрывать элемент, если включён `DivisionHUD` и в нём активны `integration_stimm_countdown` и `hide_vanilla_weapon_pivot`.

**Настройки:**

| setting_id | Тип | По умолчанию |
| --- | --- | --- |
| `show_pickup_stimms` | checkbox | `true` |
| `show_heal_stimm` | checkbox | `false`, лечение срабатывает сразу (`heal_duration = 0`) |
| `pickup_stimm_color_by_type` | checkbox | `true` |
| `pickup_stimm_offset_x` | numeric, -1800..100, `step_size_value = 5` | 0 |
| `pickup_stimm_offset_y` | numeric, -900..100, `step_size_value = 5` | 0 |

`pickup_stimm_color_by_type`, `pickup_stimm_offset_x` и `pickup_stimm_offset_y` вложить в `sub_widgets` переключателя `show_pickup_stimms`, чтобы они скрывались вместе с выключенной функцией. `show_heal_stimm` стоит отдельно в той же группе, потому что влияет и на API для других модов.

`step_size_value` задаёт шаг ползунка, без него шаг равен 1. DMF отсчитывает шаги от нижней границы диапазона, поэтому расстояние от неё до значения по умолчанию должно делиться на шаг. Точное значение, в том числе отрицательное и не кратное шагу, пользователь может ввести с клавиатуры (`ui/options/numeric/numeric_input.lua`).

После добавления функции обновить `mod_description`.

### 7.2. Несколько зарядов

**Статус:** выполнено. Файлы: `StimmCountdown_core.lua`, `StimmCountdown.lua`, `StimmCountdown_data.lua`. Таймер до следующего заряда показывается только в слоте оружия и учитывает `show_cooldown`. Когда таймера нет, счётчик зарядов стоит на его месте.

Бафф режима орды `hordes_buff_extra_ability_charge` добавляет 2 заряда через `ability_extra_charges`, и `broker_ability_syringe` учитывает этот стат. У шаблона стима `uses_ammunition = false`, поэтому число зарядов в HUD не видно.

1. [x] В ядре считать время до следующего заряда независимо от наличия зарядов. Отдельный результат `next_charge_remaining_time` не влияет на `has_cooldown` и `is_ready`.
2. [x] Добавить в виджет `stimm_timer` второй текстовый pass `charges` с форматом `2/3`, меньшим шрифтом (70% от `font_size`) и размещением под таймером.
3. [x] Показывать счётчик только при `max_charges > 1`.
4. [x] Если заряды есть, но не все, и эффект не активен, показывать время до следующего заряда цветом перезарядки.
5. [x] Уведомление и звук по-прежнему срабатывают при переходе из 0 зарядов в 1.

**Настройки:** `show_charges` (checkbox, `true`) и `show_next_charge_timer` (checkbox, `true`).

### 7.3. Смещение таймера

**Статус:** выполнено. Файлы: `StimmCountdown.lua`, `StimmCountdown_data.lua`, `StimmCountdown_settings.lua`, `StimmCountdown_localization.lua`.

1. [x] Добавить группу `position_group` с настройками `timer_offset_x` и `timer_offset_y`: `numeric`, диапазон -300..300, `step_size_value = 5`, по умолчанию 0.
2. [x] Итоговая позиция: `x = -60 + timer_offset_x`, `y = (self._height_offset or 0) + timer_offset_y`.
3. [x] Задать тексту собственный `size = { 300, 80 }`, `horizontal_alignment = "right"` и `vertical_alignment = "center"`, чтобы крупный шрифт не зависел от ширины слота.
4. [x] Добавить в группу `system_settings_group` между `reset_font_settings` и `reset_sound_settings` кнопку сброса:

```lua
{
	setting_id = "reset_position_settings",
	type = "button",
	button_text = "reset_button",
	button_trigger = "held",
	function_name = "reset_position_settings",
}
```

   Объявить `mod.reset_position_settings` по правилам раздела 3.7. Она сбрасывает `timer_offset_x`, `timer_offset_y`, `pickup_stimm_offset_x` и `pickup_stimm_offset_y`. Добавить строки локализации:
   - `reset_position_settings` — «Reset position settings» / «Сбросить настройки позиции»;
   - `reset_position_settings_done` — «Position settings restored to defaults» / «Настройки позиции сброшены».

---

## 8. Итоговая структура файлов

**Статус:** выполнено.

```text
StimmCountdown/
  StimmCountdown.mod
  scripts/mods/StimmCountdown/
    StimmCountdown.lua                 -- события DMF, хуки, сборка модулей
    StimmCountdown_data.lua            -- меню настроек
    StimmCountdown_localization.lua
    StimmCountdown_settings.lua        -- значения по умолчанию, группы сброса, миграции
    StimmCountdown_core.lua            -- расчёт состояния
    StimmCountdown_api.lua             -- публичный API и кэш
    StimmCountdown_colors.lua          -- применение и восстановление цветов слота
    StimmCountdown_notify.lua          -- уведомление, звук, пакет иконки
    StimmCountdown_compat.lua          -- StimmsPickupIcon, markers_aio, DivisionHUD
    hud_element_stimm_countdown.lua    -- таймер обычных стимов
```

---

## 9. Итоговая проверка в игре

**Статус:** не выполнено.

- [ ] Hive Scum со своим стимом: действие, перезарядка, готовность, одно уведомление за цикл.
- [ ] Hive Scum без вложенных очков стима и другие классы: ошибок нет.
- [ ] Поле стима расходует заряд: сразу показывается перезарядка.
- [ ] Таланты `broker_passive_stimm_increased_duration` и `broker_passive_stimm_cd_on_kill` отражаются в таймере.
- [ ] Отключение и включение мода в миссии, перезагрузка модов.
- [ ] Скрытые таймеры при включённых своих цветах.
- [ ] Миграция настроек со старой версии мода: меню DMF открывается при выключенных своих цветах, все девять цветов сохранены.
- [ ] Сброс каждой группы и общий сброс DMF.
- [ ] Каждый звук из списка.
- [ ] Совместная работа с `StimmsPickupIcon`, `markers_aio`, `NumericUI`, `DivisionHUD`.
- [ ] Обычные стимы на любом классе, в том числе полученные от союзника.
- [ ] Режим орды с дополнительными зарядами.
- [ ] Смерть и возрождение, смена разрешения и масштаба HUD.
- [ ] Проверка в роли клиента на выделенном сервере и в роли хоста.
