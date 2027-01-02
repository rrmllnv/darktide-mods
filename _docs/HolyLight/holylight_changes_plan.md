# HolyLight — план изменений

План исправлений, доработок и новых функций мода `darktide-mods/HolyLight`.

**Статус плана (02.01.2027):** все изменения кода выполнены, формулировки из раздела 7 согласованы. Код проверен в LuaJIT на имитации игрового окружения. Остались ручные проверки в игре: пункты «Проверка» в разделах 3, 5, 6 и раздел 9.

Источники, по которым сверены игровые методы, API и тексты:

- `Darktide-Source-Code/scripts/` — исходники игры;
- `mods/dmf/scripts/mods/dmf/modules/` — актуальный DMF;
- пакеты установленной игры: `packages/strings` (официальные тексты), `packages/boot_assets` (эффект свечения), список предметов в `scripts/settings/pickup/pickups`.

Пути к файлам мода указаны относительно `darktide-mods/HolyLight/scripts/mods/HolyLight/`, пути к исходникам игры — относительно `Darktide-Source-Code/scripts/`, пути к коду DMF — относительно `mods/dmf/scripts/mods/dmf/modules/`. Номера строк в описаниях проблем относятся к коду до изменений.

---

## 1. Что сохраняем без изменений

- Эффект `content/fx/particles/player_buffs/buff_preacher_holy_light`. Он входит в `packages/boot_assets`, поэтому загружен всегда и отдельный пакет в `HolyLight.mod` не нужен. Замена эффекта, настройка цвета и размера в план не входят.
- Способ создания и остановки эффекта: `World.create_particles`, `World.link_particles` с правилом `"destroy"`, `World.stop_spawning_particles`. Так же эффект использует сама игра (`settings/fx/effect_templates/zealot_relic_blessed.lua`).
- Существующие `setting_id` и их значения по умолчанию, чтобы не терять настройки пользователей. Исключение — удалённый `enable_mod` (раздел 7.6).
- Встроенный выключатель DMF `is_togglable = true`.
- Диапазон `effect_height` 0.1–2.0 и два знака после запятой.
- Структуру меню: группы, вложенную группу `modes_group`, порядок режимов и вложенность `show_in_expedition_safe_zone`.
- Регистр заголовков групп и шаблон подписей «Свечение на …» / «Glow on …».
- Пять языков локализации: `en`, `ru`, `de`, `fr`, `zh-cn`.
- Правила определения обычной миссии и миссии Havoc (раздел 4.4).

---

## 2. Порядок работ

| Этап | Содержание | Раздел | Статус |
| --- | --- | --- | --- |
| 1 | Исправление ошибок: потеря предметов, отключение через DMF, поиск предметов, переносимые предметы, Псайканиум, шаг ползунка | 3 | Выполнено |
| 2 | Рефакторинг и оптимизация | 4 | Выполнено |
| 3 | Согласование формулировок для меню | 7.1 | Выполнено |
| 4 | Новые предметы | 5 | Выполнено |
| 5 | Новые настройки | 6 | Выполнено |
| 6 | Подсказки, переводы, описание мода, правки меню | 7.2–7.6 | Выполнено |
| 7 | Итоговая проверка в игре | 9 | Не начато |

Разделы 3.1, 3.3 и 4.1 затрагивают один и тот же код, поэтому этапы 1 и 2 выполняются вместе. Их можно выпустить отдельно от новых функций.

---

## 3. Исправление ошибок

### 3.1. Потеря предметов при выключении свечения

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight.lua`.

**Проблема.** `stop_all_effects` (`HolyLight.lua`, строки 399–406) вместе с эффектами очищает списки `tracked_pickups_by_unit` и `tracked_deployables_by_unit`. `add_registered_pickup_units` (строки 467–475) и `add_deployable_units` (строки 504–512) удаляют из списков предметы выключенных категорий. Кроме того, `mod.on_game_state_changed` (строки 592–596) вызывает очистку при выходе из любого состояния, включая каждый шаг загрузки `GameplayInitStep*`.

После этого предметы находятся только через метки HUD. Игра создаёт метку взаимодействия не дальше примерно 31.6 м от камеры (`max_spawn_distance_sq = 1000` в `ui/hud/elements/interaction/hud_element_interaction_settings.lua`) и убирает её, когда игрок обездвижен (`PlayerUnitStatus.is_disabled`). Установленный контейнер с медикаментами не имеет `pickup_type`, а поле `marker.data.type` заполняет только мод `markers_aio`, поэтому без него свечение на таком контейнере не возвращается.

В экспедициях это происходит в каждом прохождении. Игра раскладывает добычу следующей зоны в `PickupSystem.on_location_setup`, пока игроки находятся в убежище (`utilities/expeditions/expedition_generation_handler.lua`, строки 196–208). Выход из убежища открывается только после этого (`GameModeExpedition.server_on_location_ready`). При выключенном по умолчанию `show_in_expedition_safe_zone` вся добыча начиная со второй зоны сразу удаляется из списка.

**Изменения:**

1. [x] `stop_all_effects` только гасит эффекты.
2. [x] Предметы выключенных категорий остаются в списке. Из списка удаляются только исчезнувшие объекты.
3. [x] Добавить `clear_mission_state()`, которая гасит эффекты, очищает список предметов и сбрасывает определённый режим игры.
4. [x] Вызывать `clear_mission_state()` в `mod.on_game_state_changed(status, state_name)` только при `status == "exit"` и `state_name == "StateGameplay"`. По логу игры это событие приходит до уничтожения игровых систем.
5. [x] Вызывать `clear_mission_state()` в `mod.on_unload(exit_game)`, если `exit_game` ложно.

- [ ] **Проверка.** В миссии выключить и снова включить мод, затем отдельную категорию: свечение возвращается на все предметы, включая дальние и установленный контейнер с медикаментами. В экспедиции после выхода из убежища добыча следующей зоны светится так же, как в первой.

### 3.2. Отключение мода через DMF

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight.lua`.

**Проблема.** При отключении мода в общем списке DMF выключает хуки и вызывает `mod.on_disabled`, но продолжает вызывать `mod.update` (`dmf.mods_update_event` в `core/events.lua`). `mod_enabled` (строки 270–272) не учитывает состояние DMF, и на следующем кадре эффекты создаются снова.

**Изменения:**

1. [x] Учитывать состояние DMF:

```lua
local function mod_enabled()
	return mod:is_enabled() and effects_allowed_in_current_zone()
end
```

2. [x] В `mod.on_disabled(initial_call)` гасить эффекты, если `initial_call` ложно.
3. [x] Добавить `mod.on_enabled(initial_call)`: обновить кэш настроек и запросить немедленное обновление эффектов (раздел 4.1).

- [ ] **Проверка.** Отключить мод в списке DMF посреди миссии: свечение исчезает. Включить: свечение возвращается. Запустить игру с отключённым модом и включить его в миссии.

### 3.3. Поиск предметов через систему взаимодействий

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight.lua`.

**Проблема.** Предметы регистрируются только хуками появления (строки 539–573). DMF отключает хуки выключенного мода, а после перезагрузки модов уже существующие предметы повторно не появляются. Запасной поиск по меткам HUD ограничен расстоянием и зависит от `markers_aio`.

**Решение.** Брать предметы из `interactee_system`, как это делает `HudElementInteraction._interaction_extension_scan` (`ui/hud/elements/interaction/hud_element_interaction.lua`). У каждого предмета, созданного через `pickup_unit_template`, и у установленного контейнера с медикаментами есть `InteracteeExtension` и на хосте, и на клиенте.

**Изменения:**

1. [x] Получать объекты так:

```lua
local interactee_system = Managers.state.extension:system("interactee_system")
local unit_to_extension_map = interactee_system:unit_to_extension_map()
```

2. [x] Определять тип объекта один раз при первом обнаружении:
   - если `Unit.has_data(unit, "pickup_type")` → `Unit.get_data(unit, "pickup_type")`;
   - иначе если `extension:interaction_type() == "deployable_marker"` → `"medical_crate_deployable"`. Этот тип взаимодействия используется только в `extension_systems/unit_templates/medical_crate_deployable_unit_template.lua`;
   - иначе если `ScriptUnit.has_extension(unit, "health_station_system")` → медстанция (раздел 5.3).
3. [x] Хранить результат в таблице `tracked_units[unit]`. Для неподдерживаемых объектов записывать `false`, чтобы не проверять их повторно.
4. [x] Удалять запись и гасить эффект, если объекта больше нет в `unit_to_extension_map` или `ALIVE[unit]` ложно.
5. [x] Удалить хуки на `unit_templates`, `mod.on_all_mods_loaded`, `add_marker_units`, `pickup_type_from_marker_data`, `register_pickup_unit`, `register_deployable_unit` и отдельный список `tracked_deployables_by_unit`.

Так находится и `large_ammunition_crate`: у его модели `content/environment/gameplay/expeditions/large_ammo_crate/ammo_crate_large_01` поле `pickup_type` и `InteracteeExtension` заданы в самом ресурсе, и игра читает его у объекта уровня (`settings/expeditions/expedition_level_templates.lua`, строки 480–491).

В той же таблице лежат игроки с `PlayerInteracteeExtension`. У них нет метода `used()`, поэтому обращаться к специфичным методам `InteracteeExtension` можно только после определения типа объекта.

- [ ] **Проверка.** Перезагрузить моды посреди миссии рядом с установленным контейнером с медикаментами: свечение возвращается. Повторить без `markers_aio`. В убежище экспедиции при включённом `show_in_expedition_safe_zone` светится большой контейнер с боеприпасами.

### 3.4. Свечение на переносимых предметах

**Статус:** выполнено. Файлы: `HolyLight_core.lua`. Переносимые предметы с активным эффектом собраны в отдельной таблице `active_luggable_units`.

**Проблема.** Когда игрок берёт реликварий данных или бочку с прометием, тот же объект прикрепляется к персонажу (`Luggable.link_to_player_unit` в `utilities/luggable.lua`), и эффект движется вместе с ним. Сама игра скрывает этот эффект от первого лица (`zealot_relic_blessed.lua`).

**Изменения:**

1. [x] Для предметов с `Pickups.by_name[pickup_type].group == "luggable"` сохранять в записи `ScriptUnit.has_extension(unit, "locomotion_system")`.
2. [x] Не показывать эффект, пока `locomotion_extension:current_state() == ProjectileLocomotionSettings.states.carried` (`settings/projectile_locomotion/projectile_locomotion_settings.lua`). Метод есть и у `ProjectileUnitLocomotionExtension`, и у `ProjectileHuskLocomotionExtension`.
3. [x] `LuggableExtension.is_currently_carried` для этого не подходит: `set_carried_by` вызывается только из `PlayerUnitVisualLoadoutExtension`, которого нет у чужих игроков на клиенте.
4. [x] Проверять это состояние каждый кадр только для переносимых предметов с активным эффектом, чтобы свечение гасло сразу. Возврат эффекта после броска выполняется при очередном общем обновлении.

- [ ] **Проверка.** Взять и бросить реликварий или бочку. Повторить, когда предмет несёт союзник.

### 3.5. Обучение в Псайканиуме

**Статус:** выполнено. Файлы: `HolyLight_core.lua`.

**Проблема.** `show_in_psykhanium` учитывает только режим `shooting_range` («Мясорубка»). Базовое и продвинутое обучение запускаются из того же меню Псайканиума как миссия `om_basic_combat_01` с режимом `training_grounds` (`settings/mission/templates/onboarding_mission_templates.lua`). В обучении игра выдаёт `small_grenade`, `medical_crate_pocketable` и `ammo_cache_pocketable` (`extension_systems/training_grounds/training_grounds_steps.lua`), и они светятся при выключенной настройке.

**Изменения:**

1. [x] Отнести режим `training_grounds` к `show_in_psykhanium`. Игра тоже объединяет эти режимы (`ui/hud/elements/team_panel_handler/hud_element_team_panel_handler.lua`, строка 200).
2. [x] Режим `survival` («Испытания Мортис») оставить отдельным, хотя его миссия называется `psykhanium`.

- [ ] **Проверка.** Пройти часть обучения с гранатой при выключенной и включённой настройке.

### 3.6. Шаг ползунка высоты

**Статус:** выполнено. Файлы: `HolyLight_data.lua`, `HolyLight_settings.lua`.

**Проблема.** Поле `interval = 0.05` (`HolyLight_data.lua`, строка 25) DMF игнорирует. Без `step_size_value` шаг равен `10 ^ -decimals_number`, то есть 0.01 (`create_value_slider_template` в `ui/options/mod_options.lua`). В `desc.md` указан шаг 0.05.

**Изменения:**

1. [x] Заменить `interval = 0.05` на `step_size_value = 0.05`.
2. [x] Ранее сохранённые значения, не кратные шагу, не изменять.

---

## 4. Качество кода и производительность

### 4.1. Обновление по таймеру

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight.lua`. Флаг `sync_requested` выставляет `request_sync()`.

**Проблема.** `sync_effects` выполняется каждый кадр, в том числе в главном меню и на корабле. Каждый вызов создаёт таблицу `desired_units`, перебирает все метки HUD и для каждой метки без `pickup_type` создаёт замыкание для `pcall`.

**Изменения:**

1. [x] Работать только во время игры: `Managers.ui:get_current_sub_state_name() == "GameplayStateRun"`. Так это проверяет сама игра (`ui/constant_elements/elements/onboarding_handler/constant_element_onboarding_handler.lua`). Проверка работает и после перезагрузки модов.
2. [x] Выполнять общее обновление раз в `SYNC_INTERVAL = 0.3` секунды. С таким же интервалом игра обновляет метки взаимодействия (`scan_delay` в `hud_element_interaction_settings.lua`).
3. [x] Добавить флаг `sync_requested`. Он выставляется при изменении и сбросе настроек и при включении мода, и тогда обновление выполняется в ближайшем `mod.update(dt)`.
4. [x] Хранить `effect_id` и `world` прямо в записи `tracked_units[unit]`. Обновление проходит одним циклом: для каждой записи решается, нужен ли эффект, и он создаётся или гасится. Временная таблица `desired_units` не нужна.
5. [x] Пока свечение выключено, перебор объектов не выполнять. После включения недостающие объекты добавятся при первом обновлении.

### 4.2. Реакция на изменение настроек

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight.lua`. Высота текущих эффектов хранится в `applied_effect_height`.

**Проблема.** `mod.on_setting_changed` (строки 579–590) гасит все эффекты при изменении любой настройки. DMF применяет значение ползунка во время перетаскивания (`apply_on_drag = true`), поэтому эффекты пересоздаются многократно.

**Изменения:**

1. [x] В `mod.on_setting_changed(setting_id)` обновлять в кэше одну настройку и выставлять `sync_requested`.
2. [x] Пересоздавать все эффекты только при фактическом изменении `effect_height`. Для этого хранить высоту, с которой созданы текущие эффекты, и сравнивать её при обновлении.
3. [x] Добавить `mod.on_settings_reset`, который обновляет весь кэш и выставляет `sync_requested`.

### 4.3. Единая таблица категорий и кэш настроек

**Статус:** выполнено. Файлы: `HolyLight_categories.lua`, `HolyLight_settings.lua`, `HolyLight_localization.lua`, `HolyLight_data.lua`, `HolyLight.lua`. Экземпляр настроек создаётся в `HolyLight_data.lua` и передаётся через `mod._holy_light_settings`. Числовые значения в кэше ограничиваются диапазоном.

1. [x] Создать `HolyLight_categories.lua` со списком категорий. Из него один раз строится словарь `category_by_pickup_type`.

```lua
{
	setting_id = "enable_ammo_pickups",
	group = "targets_group",
	default_value = true,
	pickup_types = { "small_clip", "large_clip" },
},
```

   Этот список используется для поиска категории, построения переключателей в меню и сборки подсказок (раздел 7.2). Порядок записей задаёт порядок в меню.
2. [x] Удалить 16 таблиц `*_PICKUP_TYPES` и цепочку `if` в `pickup_type_enabled`.
3. [x] Создать `HolyLight_settings.lua` со значениями по умолчанию, диапазонами и кэшем `settings_cache`:
   - `get_default(setting_id)`, `get_range(setting_id)`;
   - `refresh_setting(setting_id)` возвращает `false` для неизвестных ключей, например для горячей клавиши;
   - `refresh_settings()`;
   - если сохранённое значение имеет неверный тип, в кэш попадает значение по умолчанию.
4. [x] Подключать модули через `mod:io_dofile`. Файл локализации загружается первым, поэтому он загружает `HolyLight_categories` и сохраняет экземпляр в `mod._holy_light_categories`. Остальные файлы берут уже загруженный экземпляр.

### 4.4. Определение режима игры

**Статус:** выполнено. Файлы: `HolyLight_core.lua`.

**Проблема.** Режим определяется каждый кадр, `game_mode_name` запрашивается до четырёх раз, и каждый вызов обёрнут в `pcall` с проверкой существования метода.

**Изменения:**

1. [x] Определять режим один раз при первом обновлении в `GameplayStateRun` и запоминать ключ настройки. К этому моменту все игровые менеджеры созданы.
2. [x] Правила в порядке проверки:

| Условие | Настройка |
| --- | --- |
| `game_mode_name` равен `shooting_range` или `training_grounds` | `show_in_psykhanium` |
| `game_mode_name == "survival"` | `show_in_mortis_trials` |
| `game_mode_name == "expedition"` | `show_in_expeditions` |
| `host_type == "mission_server"` и есть `mechanism_data.havoc_data` | `show_in_havoc_missions` |
| `host_type == "mission_server"`, есть `mechanism_data`, нет `havoc_data` | `show_in_missions` |
| Остальное | Свечение разрешено, как сейчас |

   Последние два правила повторяют `validation_is_in_havoc_mission` и `validation_is_in_standard_mission` из `ui/views/system_view/system_view_content_list.lua`.
3. [x] Для экспедиции запомнить `Managers.state.game_mode:game_mode()` и при каждом обновлении проверять `game_mode:in_safe_zone()`. В начале экспедиции метод возвращает `nil`.
4. [x] Убрать `pcall` и проверки существования методов. Проверку `mission_name == "tg_shooting_range"` удалить: это единственная миссия режима `shooting_range`.

### 4.5. Удаление мёртвого кода

**Статус:** выполнено. Файлы: `HolyLight_categories.lua`, `HolyLight_data.lua`, `HolyLight_core.lua`.

- [x] Семь имён, которых нет в `settings/pickup/pickups.lua` и в установленной игре: `syringe_broker_pocketable`, `grimoire_pocketable`, `tome_pocketable`, `scripture_pocketable`, `expedition_loot_crate_tier_1`, `expedition_loot_crate_tier_2`, `expedition_loot_crate_tier_3`.
- [x] Поле `text` у всех пяти групп в `HolyLight_data.lua`. DMF берёт заголовок из локализации по `setting_id`.
- [x] Проверку `type(unit) == "userdata"` в `is_alive_unit`: после отказа от меток HUD в списке остаются только игровые объекты. Использовать `ALIVE[unit]`.
- [x] Лишнюю проверку `effect_data.pickup_type ~= nil` и сравнение типов при обновлении.

---

## 5. Новые предметы

### 5.1. Предметы событий

**Статус:** выполнено. Файлы: `HolyLight_categories.lua`, `HolyLight_core.lua`.

Добавить в группу `events_group` после `enable_event_skulls` по одному переключателю на событие. Значение по умолчанию `true`, как у остальных категорий.

| setting_id | Событие | Предметы (`pickup_type`) | Где появляются |
| --- | --- | --- | --- |
| `enable_event_stolen_rations` | «Украденные пайки» / Stolen Rations | `stolen_rations_01_pickup_small`, `stolen_rations_01_pickup_medium` | `mutator_drop_stolen_rations_*` |
| `enable_event_saints` | «День искупления» / The Day of Atonement | `live_event_saints_01_pickup_small`, `live_event_saints_01_pickup_medium`, `live_event_saints_01_pickup_large` | `mutator_saints_main_path_pickup_spawns` |
| `enable_event_leftover` | «Артефакты еретиков» / Heretical Artefacts | `live_event_leftover_01_pickup_small`, `live_event_leftover_01_pickup_medium`, `live_event_leftover_01_pickup_large` | `mutator_live_event_leftover_loot_point_spawns`, `mutator_live_event_leftover_drop_large_pickups_on_death` |
| `enable_event_communication_hack` | «Нарушение связи» / Communication Breakdown | `communications_hack_device` | Побочная цель `side_mission_hack_communications` |

Мутаторы подключены в `settings/circumstance/templates/live_event_*_circumstance_template.lua`. Имена файлов для «Артефактов еретиков» пишутся через `pick_up`, а в `pickup_type` используется `pickup`.

**Смещение для повёрнутых предметов.** У `communications_hack_device` задано `spawn_rotation = Vector3Box(0, -90, 0)`. Текущее смещение откладывается вдоль локальной оси предмета. Для предметов с полем `spawn_rotation` в `Pickups.by_name` считать смещение вверх относительно мира по той же формуле, что в `PlayerMovement.calculate_relative_rotation_position` (`utilities/player_movement.lua`):

```lua
local function world_up_attachment_pose(unit, node_index, effect_position)
	local inverted_node_pose = Matrix4x4.inverse(Unit.world_pose(unit, node_index))
	local effect_pose = Matrix4x4.from_quaternion_position(Quaternion.identity(), effect_position)

	return Matrix4x4.multiply(effect_pose, inverted_node_pose)
end
```

`effect_position` равен `Unit.world_position(unit, node_index) + Vector3(0, 0, height)`. Для остальных предметов привязка остаётся прежней.

- [ ] **Проверка.** Во время соответствующего события предметы светятся и переключатель работает. Если событие неактивно, сверить имена в таблице категорий с `Pickups.by_name`.

### 5.2. «Пустотный панцирь»

**Статус:** выполнено. Файлы: `HolyLight_categories.lua`.

`expedition_deployable_force_field_pocketable` входит в случайный ассортимент убежища экспедиций наравне с минами и маркерами (`store_info.pickups` в `settings/expeditions/settings_templates/base_expedition_template.lua`). Это единственный товар из этого списка, который мод не подсвечивает.

- [x] Добавить `enable_expedition_void_shell` (по умолчанию `true`) в `expedition_group` после `enable_expedition_mines`.

`expedition_time_syringe_timed` в план не входит: в скриптах игры не найдено, где этот предмет появляется.

### 5.3. Медстанции

**Статус:** выполнено. Файлы: `HolyLight_categories.lua`, `HolyLight_core.lua`.

1. [x] Добавить `enable_health_stations` в `targets_group` после `enable_medical_crates`. По умолчанию `false`, чтобы после обновления привычное поведение не менялось.
2. [x] Находить медстанцию по `ScriptUnit.has_extension(unit, "health_station_system")`.
3. [x] Показывать эффект, пока `health_station_extension:charge_amount() > 0`. Это же условие использует `HealthStationInteraction.interactor_condition_func`. Число зарядов синхронизируется с клиентами.
4. [x] Привязывать эффект к узлу `ui_interaction_marker`, где игра размещает метку (`ui/hud/elements/world_markers/templates/world_marker_template_interaction.lua`). У модели `content/environment/gameplay/health_station/health_station` этот узел есть. Если узла нет, использовать узел 1. Смещение считать вверх относительно мира по формуле из раздела 5.1.

- [ ] **Проверка.** Эффект виден у заряженной медстанции и гаснет после последнего заряда. Проверить, что положение эффекта у узла `ui_interaction_marker` выглядит удачно.

---

## 6. Новые настройки

Все три настройки размещаются в `general_group`: горячая клавиша первой, остальные между `effect_height` и `modes_group`. По умолчанию они не меняют привычное поведение мода.

### 6.1. Дальность свечения

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight_settings.lua`, `HolyLight_data.lua`.

Сейчас эффекты создаются для всех найденных предметов на уровне.

| setting_id | Тип | По умолчанию |
| --- | --- | --- |
| `limit_effect_distance` | checkbox | `false` |
| `max_effect_distance` | numeric, 10..150, `step_size_value = 5`, `decimals_number = 0`, `unit_text = "unit_meters"` | 50 |

1. [x] Вложить `max_effect_distance` в `sub_widgets` переключателя `limit_effect_distance`.
2. [x] `unit_text` — ключ локализации. DMF выводит его после числа через пробел.
3. [x] Брать позицию камеры один раз за обновление. Камера подходит и при наблюдении за союзником:

```lua
local player = Managers.player:local_player_safe(1)
local camera_manager = Managers.state.camera
local viewport_name = player and player.viewport_name
local camera_position = viewport_name and camera_manager:has_camera(viewport_name) and camera_manager:camera_position(viewport_name)
```

4. [x] Сравнивать `Vector3.distance_squared(Unit.world_position(unit, 1), camera_position)` с квадратом дальности.
5. [x] Чтобы эффект не мигал на границе, создавать его в пределах дальности, а гасить при превышении дальности на 2 м.
6. [x] Если камеры нет, ограничение в этом обновлении не применять.

- [ ] **Проверка.** Подойти к предмету и отойти. Постоять на границе дальности. Проверить в режиме наблюдения после смерти.

### 6.2. Скрытие ненужных боеприпасов и гранат

**Статус:** выполнено. Файлы: `HolyLight_core.lua`, `HolyLight_settings.lua`, `HolyLight_data.lua`. Тип взаимодействия берётся из `Pickups.by_name[pickup_type].interaction_type`.

Настройка `hide_unneeded_supplies` (checkbox, по умолчанию `false`). Действует на предметы с типом взаимодействия `ammunition` (`small_clip`, `large_clip`, `ammo_cache_deployable`, `large_ammunition_crate`) и `grenade` (`small_grenade`). Переносимый `ammo_cache_pocketable` не затрагивается.

**Уточнение к первоначальному разбору.** `InteracteeExtension:can_interact` возвращает `false` и по посторонним причинам: задержка после появления предмета, временная блокировка в открывающемся сундуке, нехватка лома в убежище. Поэтому проверяется конкретная причина блокировки.

1. [x] Один раз за обновление получить `player.player_unit` и `ScriptUnit.has_extension(player_unit, "interactor_system")`.
2. [x] Пропускать проверку, если игрока нет, у него нет `interactor_system` или он не состоит в команде (`Managers.state.extension:system("side_system").side_by_unit[player_unit]`). Последнее нужно для `ammo_cache_deployable` с `allow_grenade_sharing`.
3. [x] Получать причину так же, как `InteractorExtension.hud_block_text` (`extension_systems/interaction/interactor_extension.lua`):

```lua
local interaction = interactor_extension:interaction(interaction_type)
local block_text = interaction:hud_block_text(player_unit, unit)
```

4. [x] Скрывать эффект только при одной из причин:
   - `loc_action_interaction_inactive_ammo_full`;
   - `loc_action_interaction_inactive_no_ammo`;
   - `loc_action_interaction_inactive_grenades_full`;
   - `loc_action_interaction_inactive_no_grenades`.
5. [x] Результат одинаков для всех предметов одного `pickup_type`, поэтому за одно обновление вычислять его один раз на тип.
6. [x] Выполнять проверку после проверки категории и дальности.

Игровая проверка уже учитывает таланты, при которых боеприпасы восполняют гранаты или гранаты недоступны (`ammunition_interaction.lua`, `grenade_interaction.lua`).

- [ ] **Проверка.** Полный и неполный запас боеприпасов и гранат. Персонаж, который не использует боеприпасы или гранаты. Сбитый с ног игрок с неполным запасом продолжает видеть свечение.

### 6.3. Горячая клавиша

**Статус:** выполнено. Файлы: `HolyLight.lua`, `HolyLight_data.lua`.

1. [x] Добавить виджет первым в `general_group`.

```lua
{
	setting_id = "toggle_glow_keybind",
	type = "keybind",
	default_value = {},
	keybind_trigger = "pressed",
	keybind_type = "mod_toggle",
}
```

2. [x] Клавиша переключает то же состояние, что и встроенная кнопка DMF, и это состояние сохраняется. Тип `mod_toggle` срабатывает и при выключенном моде, в отличие от `function_call`.
3. [x] Игнорировать нажатие вне `GameplayStateRun` и когда `Managers.ui:using_input()` истинно. DMF сам этого не проверяет (`is_dmf_input_service_active` в `core/keybindings.lua` всегда возвращает `true`). `using_input()` охватывает чат, открытые меню и всплывающие окна. Для проверки перехватываются `dmf.check_keybinds` и `dmf.mod_state_changed`, причём фильтруются только переключения с клавиши. В `mod.on_disabled` эти хуки включаются обратно через `mod:hook_enable`, чтобы проверка работала и при выключенном моде.
4. [x] Показывать короткое уведомление `mod:notify("%s", mod:localize(message_key))` с ключами `glow_enabled_message` и `glow_disabled_message`.

- [ ] **Проверка.** Назначить клавишу и переключить свечение. Набор этой клавиши в чате и в меню ничего не переключает.

---

## 7. Меню, переводы и описание

### 7.1. Согласование формулировок

**Статус:** выполнено. Файлы: `HolyLight_localization.lua`. Согласованные подписи перечислены в конце раздела.

1. [x] Подготовить для каждой изменяемой и новой строки варианты на русском и английском на основе официальных текстов из разделов 7.3 и 7.4.
2. [x] Согласовать выбранные варианты. До согласования тексты в `HolyLight_localization.lua` не менять.
3. [x] После согласования подготовить переводы на `de`, `fr` и `zh-cn` с теми же официальными терминами.

Согласованные подписи. Английские подписи, не указанные в таблице, остались прежними.

| setting_id | ru | en |
| --- | --- | --- |
| `show_in_havoc_missions` | Показывать в миссиях «Верная смерть» | Show in Havoc missions |
| `show_in_expedition_safe_zone` | В убежище дэтсайдеров | In Deadsider Sanctuary |
| `enable_ammo_pickups` | Свечение на боеприпасах | Glow on ammo pickups |
| `enable_ammo_crates` | Свечение на контейнерах с боеприпасами | Glow on ammo crates |
| `enable_medical_crates` | Свечение на контейнерах с медикаментами | Glow on medical crates |
| `enable_plasteel_pickups` | Свечение на пластали | Glow on plasteel |
| `enable_expedition_reliquaries` | Свечение на реликвариях данных | Glow on Data Reliquaries |
| `enable_expedition_strikes` | Свечение на предметах вызова поддержки | Glow on support call-in items |
| `enable_expedition_modified_grenades` | Свечение на усиленных гранатах | Glow on Modified Grenades |
| `enable_expedition_mines` | Свечение на минах и ловушках | Glow on mines and snares |
| `enable_expedition_luggables` | Свечение на бочках с прометием | Glow on Promethium Barrels |
| `enable_event_skulls` | Свечение на оскверненных черепах | Glow on Tainted Skulls |
| `enable_health_stations` | Свечение на медстанциях | Glow on Medicae Stations |
| `enable_expedition_void_shell` | Свечение на пустотных панцирях | Glow on Void Shells |
| `enable_event_stolen_rations` | Свечение на схронах с пайками | Glow on Rations Stashes |
| `enable_event_saints` | Свечение на священных реликвиях | Glow on holy relics |
| `enable_event_leftover` | Свечение на артефактах еретиков | Glow on Heretical Artefacts |
| `enable_event_communication_hack` | Свечение на оскверненных средствах связи | Glow on Corrupted Communications Devices |
| `limit_effect_distance` | Ограничить расстояние свечения | Limit glow distance |
| `max_effect_distance` | Максимальное расстояние | Maximum distance |
| `hide_unneeded_supplies` | Скрывать ненужные боеприпасы и гранаты | Hide unneeded ammo and grenades |
| `toggle_glow_keybind` | Горячая клавиша свечения | Glow toggle hotkey |
| `glow_enabled_message` | Свечение включено | Glow enabled |
| `glow_disabled_message` | Свечение выключено | Glow disabled |

### 7.2. Подсказки

**Статус:** выполнено. Файлы: `HolyLight_localization.lua`, `HolyLight_categories.lua`. Для черепов в первой строке указаны оба события через « / ».

DMF сам подставляет подсказку из ключа `<setting_id>_description` и выводит перед ней название настройки (`core/options.lua`). У групп подсказок нет.

1. [x] Для категорий собирать подсказку из официальных названий предметов: `Localize(Pickups.by_name[pickup_type].description)`. Названия получаются на языке игры, в том числе на языках, которых нет в моде.
2. [x] По одному названию в строке, без повторов. Перенос строки внутри названия (есть у техноостанков) заменять пробелом.
3. [x] Собранную строку записывать только в поле `en`: для остальных языков DMF возьмёт её же. `dmf.quick_localize` не пропускает такие строки через `string.format`.
4. [x] Исключения:
   - `ammo_cache_deployable`, `large_ammunition_crate` и `medical_crate_deployable` не перечислять: их `description` содержит действие («Пополнить боеприпасы», «Восстановить здоровье»);
   - для категорий событий первой строкой выводить название события;
   - для `enable_health_stations` использовать текст о том, что подсвечиваются только медстанции с зарядами.
5. [x] Добавить обычные подсказки на пяти языках для `effect_height`, `limit_effect_distance`, `max_effect_distance`, `hide_unneeded_supplies`, `toggle_glow_keybind` и `show_in_psykhanium`.

### 7.3. Официальные названия для существующих строк

**Статус:** выполнено. Файлы: `HolyLight_localization.lua`, `HolyLight_categories.lua`, `HolyLight_settings.lua`.

| setting_id | Сейчас (ru) | Ключ игры | en | ru |
| --- | --- | --- | --- | --- |
| `show_in_havoc_missions` | Показывать в Havoc миссиях | `loc_havoc_name` | Havoc | Верная смерть |
| `show_in_expeditions` | Показывать в Экспедициях | `loc_zone_expeditions` | Expeditions | Экспедиции |
| `show_in_expedition_safe_zone` | В безопасной зоне | `loc_expeditions_onboarding_06_title` | Deadsider Sanctuary | Убежище дэтсайдеров |
| `show_in_mortis_trials` | Показывать в Испытаниях Мортис | `loc_horde_title` | Mortis Trials | Испытания Мортис |
| `show_in_psykhanium` | Показывать в Псайканиуме | `loc_training_ground_view` | Psykhanium | Псайканиум |
| `enable_stimms` | Свечение на стимуляторах | `loc_achievement_total_syringes_used_description` | Stimms | стимуляторы |
| `enable_ammo_pickups` | Свечение на патронах | `loc_glossary_term_ammunition` | Ammo | Боеприпасы |
| `enable_grenade_pickups` | Свечение на гранатах | `loc_pickup_consumable_small_grenade_01` | Grenade | Граната |
| `enable_ammo_crates` | Свечение на ящиках боеприпасов | `loc_pickup_pocketable_ammo_crate_01` | Ammo Crate | Контейнер с боеприпасами |
| `enable_medical_crates` | Свечение на медицинских ящиках | `loc_pickup_pocketable_medical_crate_01` | Medical Crate | Контейнер с медикаментами |
| `enable_plasteel_pickups` | Свечение на пластиле | `loc_currency_name_plasteel` | Plasteel | Пласталь |
| `enable_diamantine_pickups` | Свечение на диамантине | `loc_currency_name_diamantine` | Diamantine | Диамантин |
| `enable_grimoires` | Свечение на гримуарах | `loc_contract_task_pickup_type_grimoire` | Grimoires | Гримуары |
| `enable_scriptures` | Свечение на писаниях | `loc_contract_task_pickup_type_tome` | Scriptures | Писания |
| `enable_expedition_salvage` | Свечение на ломе | `loc_currency_name_expedition_salvage` | Salvage | Лом |
| `enable_expedition_tech_remnants` | Свечение на техноостанках | `loc_currency_name_expedition_loot` | Tech-Remnants | Техноостанки |
| `enable_expedition_reliquaries` | Свечение на реликвариях | `loc_expeditions_luggable_loot_deposit_description` | Data Reliquaries | реликварии данных |
| `enable_expedition_mines` | Свечение на сервоминах | `loc_expeditions_modifier_simple_store_mines_only` | Mine and Snare items | мины и ловушки |
| `enable_expedition_luggables` | Свечение на переносимых взрывных бочках | `loc_expeditions_pickup_explosive_luggable_01` | Promethium Barrel | Бочка с прометием |
| `enable_event_skulls` | Свечение на черепах | `loc_tainted_skull_pickup` | Tainted Skull | Оскверненный череп |
| `events_group` | СОБЫТИЯ | `loc_live_events_view_title` | Events | События |

Для `show_in_expedition_safe_zone` в игре есть и короткая форма «убежище» / Sanctuary (`loc_achievement_expeditions_complete_exit_within_description`).

Те же термины на остальных языках:

| setting_id | de | fr | zh-cn |
| --- | --- | --- | --- |
| `show_in_havoc_missions` | Verwüstung | Dévastation | 浩劫 |
| `show_in_expeditions` | Expeditionen | Expéditions | 探险 |
| `show_in_expedition_safe_zone` | Todesfall-Zuflucht | Sanctuaire de Chute mortelle | 死区客避难所 |
| `show_in_mortis_trials` | Mortis-Prüfungen | Épreuves Mortis | 死灵试炼 |
| `show_in_psykhanium` | Psykhanium | Psykhanium | 灵能室 |
| `enable_stimms` | Aufputschmittel | stimulants | 兴奋剂 |
| `enable_ammo_pickups` | Munition | Munitions | 弹药 |
| `enable_grenade_pickups` | Granate | Grenade | 手雷 |
| `enable_ammo_crates` | Munitionskiste | Caisse de munitions | 弹药箱 |
| `enable_medical_crates` | Medizinkiste | Caisse de soins | 医疗箱 |
| `enable_plasteel_pickups` | Plaststahl | Plastacier | 塑钢 |
| `enable_diamantine_pickups` | Diamantin | Diamantine | 金刚砂 |
| `enable_grimoires` | Grimoires | Grimoires | 魔法书 |
| `enable_scriptures` | Schriften | Textes sacrés | 经文 |
| `enable_expedition_salvage` | Bergungsmaterial | Recyclage | 回收物 |
| `enable_expedition_tech_remnants` | Tech-Überreste | Techno-vestiges | 科技遗物 |
| `enable_expedition_reliquaries` | Datenreliquien | reliquaires de données | 数据圣骨匣 |
| `enable_expedition_mines` | Minen und Fallen | mine et piège | 地雷和陷阱 |
| `enable_expedition_luggables` | Promethium-Fass | Baril de Prométhium | 钷桶 |
| `enable_event_skulls` | Verdorbener Schädel | Crâne corrompu | 腐化颅骨 |
| `events_group` | Events | Événements | 事件 |

**Категория `enable_expedition_strikes`.** Общего названия в игре нет. В неё входят:

| pickup_type | en | ru |
| --- | --- | --- |
| `expedition_grenade_airstrike_pocketable` | Bombing Run Signal Marker | Маркер сигнала для авиаудара |
| `expedition_grenade_valkyrie_hover_pocketable` | Fire-Support Signal Marker | Маркер сигнала огневой поддержки |
| `expedition_grenade_artillery_strike_pocketable` | Artillery Locator Beacon | Маячок наведения артиллерии |
| `expedition_grenade_big_pocketable` | Modified Grenade | Усиленная граната |

В текстах игры встречаются слова «маркер сигнала», «маячок», «авиаудар», «артиллерийский удар», «огневая поддержка», «атака поддержки». При согласовании предложить два пути: общее название для всей категории или перенос «Усиленной гранаты» в отдельный переключатель, чтобы остальные три предмета получили более точное общее название.

Принятое решение:

- [x] В `enable_expedition_strikes` («Свечение на предметах вызова поддержки») остаются два маркера сигнала и маячок наведения артиллерии.
- [x] `expedition_grenade_big_pocketable` перенесён в `enable_expedition_modified_grenades` («Свечение на усиленных гранатах») сразу после первой категории. При первом запуске `migrate_settings()` в `HolyLight_settings.lua` переносит в неё сохранённое значение `enable_expedition_strikes`.

**Орфография.** Восстановить пропущенные буквы и диакритику: «Fugt» → «Fügt», «Hohenversatz» → «Höhenversatz», «Schadeln» → «Schädeln», «Decalage» → «Décalage», «CATEGORIES» → «CATÉGORIES», «EVENEMENTS» → «ÉVÉNEMENTS». Исправить падеж в «Leuchten auf Reliquiare» и заменить «Munitionsaufnahmen».

### 7.4. Официальные названия для новых строк

**Статус:** выполнено. Файлы: `HolyLight_localization.lua`.

| setting_id | Ключ игры | en | ru | de | fr | zh-cn |
| --- | --- | --- | --- | --- | --- | --- |
| `enable_event_stolen_rations` | `loc_stolen_rations_01_name` | Stolen Rations | Украденные пайки | Gestohlene Rationen | Rations volées | 失窃口粮 |
| `enable_event_saints` | `loc_saints_name` | The Day of Atonement | День искупления | Der Tag der Buße | Le jour de la rédemption | 赎罪日 |
| `enable_event_leftover` | `loc_leftover_name` | Heretical Artefacts | Артефакты еретиков | Ketzerische Artefakte | Artefacts hérétiques | 异端遗物 |
| `enable_event_communication_hack` | `loc_communication_hack_name` | Communication Breakdown | Нарушение связи | Kommunikationsausfall | Panne de communication | 通讯中断 |
| `enable_expedition_void_shell` | `loc_expeditions_pickup_description_force_field_pocketable` | Void Shell | Пустотный панцирь | Leerenhülle | Coque du Vide | 虚空盾 |
| `enable_health_stations` | `loc_health_station_tutorial` | Medicae Stations | Медстанции | Medicae-Stationen | Stations médicales | 医疗站 |

Как игра называет сами предметы событий:

| Событие | Ключ игры | en | ru |
| --- | --- | --- | --- |
| Украденные пайки | `loc_stolen_rations_first_round` | Rations Stashes | схроны с пайками |
| День искупления | `loc_saints_condition` | holy relics | священные реликвии |
| Артефакты еретиков | `loc_leftover_event_context` | Relics | реликвии |
| Нарушение связи | `loc_objective_side_mission_communications_hack` | Corrupted Communications Devices | Оскверненные средства связи |

Опорные термины для новых настроек:

- расстояние: «distance» / «расстояние» / «Abstand» / «distance» / «距离» и единицы «m» / «м» / «m» / «m» / «米» (`loc_talent_adamant_charge_longer_distance_desc`);
- горячие клавиши: «Hotkeys» / «Горячие клавиши» / «Tastenkombinationen» / «Raccourcis» / «快捷键» (`loc_keybind_category_hotkeys`);
- причины скрытия: «Боеприпасы полны», «Нельзя использовать боеприпасы», «Нет места для гранат», «Нельзя использовать гранаты» (ключи из раздела 6.2).

### 7.5. Описание мода

**Статус:** выполнено. Файлы: `desc.md`, `HolyLight_localization.lua`.

1. [x] Обновить `darktide-mods/_docs/HolyLight/desc.md` в прежнем формате BBCode: новые настройки, их значения по умолчанию, диапазоны и согласованные английские названия. Внутренние имена из кода в описание не включать.
2. [x] Для черепов указать события «Admonition Ascendant» и «Dark Rites»: оба используют `skulls_01_pickup`.
3. [x] Для каждой новой категории событий указать название события.
4. [x] Обновить `mod_description` на пяти языках.

### 7.6. Правки меню после проверки в игре

**Статус:** выполнено. Файлы: `HolyLight.lua`, `HolyLight_data.lua`, `HolyLight_settings.lua`, `HolyLight_core.lua`, `HolyLight_localization.lua`, `desc.md`.

1. [x] Удалить переключатель `enable_mod`: мод включается и выключается встроенной кнопкой DMF. Сохранённое значение удаляется в `migrate_settings()`.
2. [x] Убрать иконки перед заголовками групп на всех языках.
3. [x] Убрать ручной отступ из восьми неразрывных пробелов у заголовка `modes_group`. Актуальный DMF сам сдвигает заголовки вложенных групп (`indentation_level` в `create_group_template`, `ui/options/mod_options.lua`), и отступ складывался дважды. Группа остаётся внутри `general_group`.

---

## 8. Итоговая структура файлов

**Статус:** выполнено.

```text
HolyLight/
  HolyLight.mod
  scripts/mods/HolyLight/
    HolyLight.lua                 -- события DMF, горячая клавиша, сборка модулей
    HolyLight_data.lua            -- меню настроек
    HolyLight_localization.lua
    HolyLight_settings.lua        -- значения по умолчанию, диапазоны, кэш настроек
    HolyLight_categories.lua      -- категории и входящие в них предметы
    HolyLight_core.lua            -- режим игры, поиск предметов, условия показа, эффекты
```

---

## 9. Итоговая проверка в игре

**Статус:** не выполнено.

- [ ] Обычная миссия на выделенном сервере: все категории светятся, после подбора эффект исчезает.
- [ ] Установленные контейнеры с боеприпасами и медикаментами.
- [ ] Выключение и включение отдельных категорий и режима посреди миссии.
- [ ] Отключение и включение мода в списке DMF, перезагрузка модов посреди миссии.
- [ ] Экспедиция: первая зона, убежище, следующие зоны, товары в убежище.
- [ ] Переноска реликвария и бочки самим игроком и союзником.
- [ ] Миссия Havoc, «Испытания Мортис», «Мясорубка» и обучение в Псайканиуме.
- [ ] Предметы текущего события, если оно идёт.
- [ ] Медстанции, дальность свечения, скрытие ненужных припасов, горячая клавиша.
- [ ] Обездвиживание, смерть и возрождение игрока.
- [ ] Несколько миссий подряд и выход на корабль без ошибок в логе.
- [ ] Сохранённые настройки прошлой версии мода и общий сброс DMF. При выключенной до обновления категории `enable_expedition_strikes` выключена и `enable_expedition_modified_grenades`.
- [ ] Меню и подсказки на всех пяти языках: строки помещаются, нет ключей вида `<setting_id>`.
- [ ] Совместная работа с `markers_aio` и без него.
