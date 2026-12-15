# Google Search AI Chat Organizer

**Версия в main:** v0.6.0. **Кандидат в этой ветке:** v0.6.1 (82/82 DOM tests + Playwright Chromium CI прошли; продолжается крупная MVP-веха).  
**Merge commit:** `a15e6ab6f7594f88d4e05db06127d4afe410b11f`.  
**Post-merge CI:** [run #49166734002](https://github.com/SarvasGD/Projects/actions/runs/49166734002) — success; Manifest V3, JavaScript syntax, 67/67 DOM smoke tests и Playwright Chromium прошли. Независимое AI-review для этой интеграции не проводилось: владелец явно распорядился выполнить merge без ожидания отдельного review. Это решение не обозначается как review passed.

Расширение Manifest V3 для Яндекс Браузера, Vivaldi, Opera и Chromium. Заменяет штатную область истории Google AI Mode деревом папок и локальным поиском.

## Что реализовано

- Overlay занимает область штатной истории Google; оригинальный список возвращается при сворачивании.
- Папки до четырёх уровней, цвет, переименование, удаление папки и Drag-and-Drop.
- Локальное хранение в `chrome.storage.local` профиля браузера; у Яндекс Браузера и Vivaldi отдельные базы.
- Markdown-экспорт и локальный поиск по названию/уже захваченному тексту.
- Фильтр по числу реплик пользователя: все, одна, две и более, не рассчитано. Количество считывается из явно распознанных user-message nodes; неопределённое состояние не подменяется нулём.
- Строгая идентификация: запрос `q` и само наличие кликабельной строки не доказывают, что это диалог.
- Legacy-записи без подтверждённого ID сохраняются, но не показываются как подтверждённые диалоги.
- Строки с обычным `q` без `mtid` исключаются как поисковые записи, а не диалоги. Неоднозначные элементы и незавершённая подгрузка не позволяют скрывать родную историю Google.

## Идентификация

Подтверждённый URL-идентификатор Google AI Mode — параметр `mtid` в URL вида `/search?mtid=...`. Chromium использует `https://google.com/search?mtid=123` как пример thread URL в тестах Contextual Tasks. Значения `q`, `udm`, `tid`, `thread` и hash без `mtid` самостоятельным ID не считаются.

В живой истории Google подтверждён `data-thread-id` на вложенной кнопке внутри `div[role=listitem]`. Внешний listitem содержит полный заголовок; кнопка — стабильный ID. Другие атрибуты (`data-session-thread-id`, `data-conversation-id`, `data-chat-id`, `data-session-id`, `data-mtid`) остаются резервными кандидатами и не считаются доказанными live-маркерами без отдельного снимка.

## Подсчёт сообщений

Считаются реплики пользователя, не ответы AI. Приоритет у role markers; текстовые маркеры применяются только внутри явного заголовка AI Mode Conversation. Неизвестное остаётся «не рассчитано», а не превращается в 0 или 1.

## Подгрузка истории

Список прокручивается до устойчивого конца. Стабильные ID накапливаются на каждом проходе, поэтому поддерживается и вариант виртуализированного списка, где Google заменяет одни DOM-строки другими. Требуются четыре стабильных прохода; если Google сообщает ожидаемое количество через `aria-setsize`, сканирование останавливается после обнаружения этого количества ID. Любая DOM-мутация в области истории инвалидирует снимок и запускает повторное сканирование. Неполный проход не разрешает скрытие Google history и не подтверждает удаления.

## Проверки

- `npm test` — jsdom/DOM fixtures для ID, отказа от q-only, реплик, фильтров, overlay, миграций, папок, partial scan и виртуализированной подгрузки.
- `npm run test:browser` — запуск самой MV3-сборки в Chromium на Google-origin fixtures.
- `npm run test:all` — полный набор.
- GitHub Actions выполняет все проверки для PR и изменений проекта.

## Диагностика живого Google DOM

Кнопка «Снимок DOM» выводит обезличенную структуру:
- имена атрибутов и роли без значений;
- путь и имена URL-параметров без поисковых запросов и ID;
- структуру user/assistant message nodes без текста сообщений;
- счётчик user turns и источник подсчёта.

Снимок не отправляется на сторонний сервер. Оставшаяся проверка: открыть существующий многоходовой AI Mode-сеанс с несколькими сообщениями пользователя и нажать «Снимок DOM». Вставить сюда весь результат: он не содержит текста сообщений и значений ID, но показывает роли/атрибуты, распознанный ID и число user turns.

## Текущие ограничения

Автоматические тесты проверяют алгоритм на контролируемых DOM-fixtures; они не доказывают все варианты разметки Google в каждом аккаунте. Для истории подтверждены `data-thread-id` на вложенной кнопке и внешний `div[role=listitem]`. v0.6.0 включает последовательный импорт доступных stable-ID диалогов с progress/Resume/Retry и первую reconciliation sync видимой истории. Это не фоновая загрузка закрытых чатов: полный transcript/count захватывается только когда Google отображает сессию в активной вкладке. Для закрытия MVP остаются проверка полного сквозного сценария и один сводный live smoke в поддерживаемых браузерах, если эти условия нельзя доказать автоматикой.

Подробнее: `Документация/Функциональная дорожная карта продукта.md` и `Документация/План-реализации-и-контрольные-вехи.md`.

## Источники технической гипотезы

- Chromium test: https://chromium.googlesource.com/chromium/src/+/4fef79f06e4aec6e52462437cee96021459e4639/chrome/browser/contextual_tasks/contextual_tasks_page_handler_unittest.cc
- Google AI Mode history: https://support.google.com/websearch/answer/16011537
- LLMnesia Google AI Mode history importer: https://www.llmnesia.com/blog/google-ai-mode-history


## Проверка на живой странице Google — 26.11.2026

Получен реальный DOM-снимок версии 0.3.2: 20 строк истории, у всех 20 найден `data-thread-id`; ID находится на вложенном `button`, а полный заголовок — на внешнем `div[role=listitem]`. Область истории имеет размер 261×763 CSS px и scrollHeight около 11 492 px; Google сообщил, что список полностью загружен. В коде v0.4.1 строка теперь нормализуется к внешнему `role=listitem`, ID читается с вложенной кнопки, заголовок — с внешнего элемента, а открытие проксируется на вложенную кнопку.

Снимок подтверждает identity истории и структуру строк, но не содержит достаточных сведений о DOM user/assistant внутри открытой сессии. Подсчёт реплик остаётся отдельным незакрытым пунктом Prototype Gate.


## v0.4.2: изменения после пользовательского smoke test

- Подготовка полной истории ускорена: adaptive scroll steps, короткие интервалы ожидания, ранняя остановка по `aria-setsize`, меньше стабильных проходов. После сканирования исходная позиция списка восстанавливается.
- Отдельная закреплённая кнопка запуска находится слева вне overlay. Во время подготовки или при неоднозначном DOM она показывает причину блокировки и не скрывает штатную историю Google.
- Диагностика автоматически показывается после обновления с v0.4.1; кнопку `i` в заголовке можно использовать, чтобы снова открыть/скрыть её. В отчёте есть источник ID и результат последней попытки захвата.
- Текущий чат определяется по `mtid`, однозначному ID в DOM открытой сессии или последнему конкретному клику пользователя по строке истории. Расширение не должно выбирать первый чат списка только потому, что он первый.
- Для счётчика добавлены точечные варианты user-message markers Google (`user-query`, `data-message-type=user`, и другие явные role/test-id markers). Ответы, inline-ссылки, source chips и карточки не являются репликами пользователя.
- Экспорт не вызывает блокирующий `window.alert`: он показывает небольшое уведомление на странице и сначала повторно пытается захватить текущую сессию.
- Temporary threads Google не должны попадать в локальный архив. Это отдельный режим, не сохраняющий историю аккаунта.

## Подготовка истории и кнопка открытия

При первой загрузке v0.4.2 может автоматически прокрутить штатную историю Google, чтобы собрать строки, которые Google подгружает только при прокрутке. Шаги быстрые и адаптивные; расширение старается остановиться по `aria-setsize`, иначе — по устойчивому концу. После сканирования позиция прокрутки возвращается.

Закреплённая кнопка слева остаётся снаружи списка. Во время загрузки она визуально приглушена; нажатие показывает сообщение о статусе. Когда все строки получили стабильную identity и сканирование завершено, она позволяет открыть органайзер. При неизвестных строках Google остаётся видимым.

## Экспорт и индексация

Организация чата по папкам не требует полного текстового индекса. Markdown export доступен после захвата текста открытой сессии. Если Google DOM не даёт безопасно извлечь текст, расширение сообщает об этом неблокирующим уведомлением; конкретная причина видна в «Диагностика» → «Снимок DOM».

## Проверка в Vivaldi

Vivaldi построен на Chromium и позволяет загружать unpacked extensions. Для локального теста открой `vivaldi://extensions`, включи Developer mode → Load unpacked и выбери папку `Google-Search-AI-Chat-Organizer`. Данные `chrome.storage.local` раздельные для каждого браузера: папки и индекс из Яндекс Браузера автоматически в Vivaldi не перенесутся. Поддержка MV3/Chrome API делает такой тест уместным, но один ручной smoke в Vivaldi всё равно нужен.

Официальная инструкция: https://help.vivaldi.com/desktop/appearance-customization/extensions/


## Перенос данных между браузерами и резервная копия (v0.4.3)

В панели есть две отдельные кнопки:

- **Сохранить копию JSON** — открывает системный диалог сохранения, в котором пользователь выбирает диск, папку и имя файла.
- **Восстановить из JSON** — открывает диалог выбора файла, проверяет формат и после подтверждения заменяет данные текущего браузера.

В резервную копию входят все папки/подпапки, привязки чатов, локальные индексы текста, счётчики и настройки фильтра. Для переноса из Яндекс Браузера в Vivaldi: сохранить JSON в Яндексе, затем выбрать этот файл через «Восстановить из JSON» в Vivaldi. Импорт заменяет существующие данные текущего браузера; перед импортом стоит сохранить его копию, если там уже что-то есть.

**Где находится рабочая база:** сейчас она хранится через `chrome.storage.local` внутри профиля браузера. Это не папка, которую расширение само выбирает на диске C, и не произвольный путь, настраиваемый в органайзере. Расположением управляет профиль браузера; в Vivaldi его можно увидеть на `vivaldi://about` в поле Profile Path. Кнопка «↓ Сохранить» открывает выбор расположения резервной копии, а «↑ Восстановить» — выбор файла JSON. Они не меняют место расположения внутреннего рабочего хранилища.

Источники: https://developer.chrome.com/docs/extensions/reference/api/storage/ ; https://developer.chrome.com/docs/capabilities/web-apis/file-system-access ; https://help.vivaldi.com/desktop/install-update/about-page/.


## Какую папку выбирать в Vivaldi / Load unpacked

Выбирай корневую папку проекта расширения — в ней непосредственно лежит manifest.json:

~~~text
E:\\AI\\Projects\\Google-Search-AI-Chat-Organizer
|-- manifest.json        активный manifest
|-- content.js           единственный подключённый content script
|-- package.json         тестовая конфигурация
|-- README.md            документация
|-- preview.webp         изображение-превью
|-- preview (1).webp     изображение-превью
|-- Org - Claude         отдельная вложенная версия v0.3.0
|-- Документация         документы проекта
|-- Meta                 реестр решений и контекста
|-- tests                автоматические тесты и fixtures
~~~

Это не конфликтует. Браузер читает manifest.json из выбранного корня; он не обходит вложенные папки в поисках других manifest-файлов. В активном корневом manifest в content_scripts.js указан только content.js из корня. Поэтому Org - Claude, превью, README, Meta, документация и тесты не загружаются как часть расширения и не исполняются.

Не выбирай Projects, Org - Claude, Документация или tests. Выбирай именно Google-Search-AI-Chat-Organizer. Вложенная Org - Claude/manifest.json относится к отдельной версии v0.3.0 и нужна только как исторический материал.

Официальное правило Chrome: manifest находится в корне выбранного каталога; скрипты, запускаемые на страницах, перечислены в content_scripts: https://developer.chrome.com/docs/extensions/get-started/tutorial/hello-world/ ; https://developer.chrome.com/docs/extensions/reference/manifest/content-scripts/.

## Регламент разработки

В текущей крупной вехе Organizer исполнитель продолжает реализацию, самопроверку и автоматизированную регрессию до функциональной готовности MVP. По прямому указанию владельца независимое AI-review не проводится на промежуточных этапах и PR; оно возможно только после завершения крупной вехи и по отдельному прямому поручению пользователя. Пользовательская проверка консолидируется в один gate для реального аккаунта/браузера и оставшихся продуктовых решений.

Подробно: Документация/Регламент-разработки-и-межнейросетевого-QA.md.


## Импорт доступной истории Google AI Mode — v0.5.1 candidate

В панели появилась секция **«Импорт истории»**. Она последовательно открывает подтверждённые stable-ID диалоги через штатный список Google в текущей вкладке и сохраняет локальный текстовый индекс и число реплик пользователя.

- Перед запуском требуется завершённое сканирование истории без неизвестных строк. Q-only записи не становятся диалогами.
- Импорт обрабатывает один диалог за раз. Очередь, позиция, обработанные элементы и ошибки сохраняются в локальном хранилище. При переносе backup v2 cursor сохраняется, но незавершённый переход, текущий target и старый fingerprint сбрасываются: задача приостанавливается и повторно проверяет чат после восстановления.
- После перезагрузки вкладки активная задача автоматически возобновляется; кнопку **«Пауза»** можно нажать вручную. После паузы и завершения исходная прокрутка списка восстанавливается.
- **«Retry»** повторяет только неудачные или частично импортированные диалоги.
- Перед началом и перед каждым переходом проверяется незавершённый ввод в composer. При найденном черновике импорт останавливается, не переключая чат.
- Импорт не обращается к приватным API, cookies или сетевым endpoint Google: он читает содержимое открытой Google AI Mode страницы после штатного перехода по stable-ID строке.
- Импортируются только доступные Google сессии. Удалённые, недоступные и не отображённые Google материалы восстановить таким способом нельзя.

Текущая верхняя граница индекса — 100 000 символов на одну сессию. Старое ограничение в 100 индексированных чатов снято. Добавлено разрешение Manifest V3 `unlimitedStorage` для локального архива; фактическое свободное место диска всё равно ограничено. Внутреннее хранилище остаётся профильно-локальным (`chrome.storage.local`), а не пользовательским путём на диске.

Импортёр и первая реализация reconciliation sync входят в v0.6.0 в main. Reconciliation покрывает видимую историю и активную сессию; она не получает транскрипты закрытых чатов в фоне. Оставшаяся проверка полноты сквозного MVP-сценария описана в Roadmap и не блокировала интеграцию v0.6.0 по прямому решению владельца.


## Источники и метод импорта

Внешний референс LLMnesia описывает тот же общий паттерн безопасного импорта видимой истории: поочерёдно открывать чаты в Google-вкладке, сохранять прогресс, продолжать после прерывания и повторять отдельные медленные/частичные чаты. Это ориентир поведения, не заимствование кода: https://www.llmnesia.com/blog/google-ai-mode-history ; https://www.llmnesia.com/changelog.

Chrome Storage API: `storage.local` имеет стандартную квоту 10 MB, которую расширение может увеличить разрешением `unlimitedStorage`: https://developer.chrome.com/docs/extensions/reference/api/storage.


Историческая проверка начального кода v0.5.0 (55/55; до v0.5.1 hardening):
- Push CI: https://github.com/SarvasGD/Projects/actions/runs/47164335924
- PR CI: https://github.com/SarvasGD/Projects/actions/runs/47164350100
- Initial importer code head v0.5.0: f586efd008949bef830639729fe0a4e96c185fd4.
- v0.5.1 hardening commits: 56ad56ca9bf7666447aa0d998c34df8c6ebfa36c and 6d1c8556184192678fbcdc059b04e1c6bed588fe.
- Push CI: https://github.com/SarvasGD/Projects/actions/runs/47167751327 — 59/59 DOM + Playwright Chromium passed.
- PR CI: https://github.com/SarvasGD/Projects/actions/runs/47167765603 — 59/59 DOM + Playwright Chromium passed.


### v0.5.1 importer hardening

- Run-generation token invalidates stale async steps immediately on Pause/Resume/Retry; an old pending step cannot click or write after a pause.
- Importer progress writes return an explicit success result. Navigation and cursor advancement stop if queue/progress or captured chat data could not be saved.
- A stale pending current key is cleared before programmatic native click. When Google omits a usable content ID/URL, fallback acceptance requires a fresh native-row click for the same stable key plus changed conversation content.
- Loading state has a bounded wait (25 busy passes); permanently busy pages become failed/retryable instead of looping forever.
- Texts reaching the 100,000-character extraction limit carry an explicit truncation flag and are not considered fully imported. Existing truncated entries are not silently skipped on the next import.
- Regression coverage added for in-flight Pause, progress-write failure, transcript-write failure and truncation at the extraction cap.

## v0.6.0 — reconciliation sync (merged)

v0.6.0 integrated into `main` via PR #19 on 14.12.2026. Post-merge CI run #49166734002 passed: Manifest V3, JavaScript syntax, 67/67 DOM smoke tests and Playwright Chromium.

Implemented: stable-ID add/rename/order reconciliation, active-thread transcript/count refresh after DOM mutations and tab return, cross-tab storage change propagation within one browser profile, restore data epoch to replace stale tabs, and soft-hide for Google-side deletions after two distinct complete observations (minimum 2.2 seconds). Partial/empty/ambiguous scans cancel pending deletion. The same stable ID returning reactivates the prior entry.

Soft-hide retains local text and folder bindings in a hidden recovery state. The acceptance document still marks long-term retention of local text after Google Delete as pending user approval. This is a reversible technical fallback to avoid data loss, not an approved permanent archive policy. There is no browse/purge UI for hidden entries yet.

Limits: no background scraping of closed conversations, no private APIs/cookies/hidden endpoints; cross-tab sync is profile-local, Yandex and Vivaldi remain separate profiles. Independent AI review is pending.

Push CI: https://github.com/SarvasGD/Projects/actions/runs/48176802333
PR CI: https://github.com/SarvasGD/Projects/actions/runs/48176812639

## Защита current chat ID при SPA-переходах — hardening v0.6.0

Клик по native history row создаёт только временную подсказку stable ID. Пока Google не сменил содержимое транскрипта, старый контент не индексируется под ID новой строки. Если SPA-маршрут сменился без нового стабильного ID, pending-подсказка сбрасывается. Если старый URL/DOM ID конфликтует со свежим кликом, захват ждёт изменения текста и не переносит несовпадающий threadId/URL в новую запись.

Регрессии: обычный клик не меняет current chat до прихода нового transcript; unrelated SPA route change сбрасывает старый pending ID; старый URL ID не заменяет stable ID выбранной строки.

## Интеграция v0.6.0 — 14.12.2026

PR #19 [merged](https://github.com/SarvasGD/Projects/pull/19). Merge commit: `a15e6ab6f7594f88d4e05db06127d4afe410b11f`. Ветка `organizer-ui-workflow-0.4.4` автоматически удалена; после cleanup GitHub вернул только `main`.

В PR вошли последовательный importer с восстановлением очереди и retry, stable-ID reconciliation, синхронизация вкладок одного профиля, data epoch после Restore, обратимый soft-hide Google-side удаления, защита от монтирования на обычный Google Search и сериализация одновременных изменений папок через Web Locks.

Владелец отдельно разрешил интеграцию без ожидания независимого AI-review. Фактический review не выполнялся и не помечается как пройденный. Продуктовое решение о постоянном хранении локального текста после Google Delete остаётся открытым.


## v0.6.1 candidate — сходимость конфликтующих обновлений вкладок

Найдена гонка при слиянии одной записи из двух вкладок: разные снимки могли получить одинаковый `updatedAt` (точность `Date.now()` — миллисекунда). Старый алгоритм при равенстве всегда предпочитал локальную запись, поэтому две вкладки могли выбрать разные результаты.

Теперь при равном `updatedAt` применяется детерминированная сигнатура нормализованных полей записи. При большем timestamp по-прежнему побеждает более новое обновление. Это обеспечивает одинаковый результат при слиянии A←B и B←A, но не восстанавливает реальную хронологию двух конкурентных обновлений с одинаковой меткой времени.

Добавлены регрессии на симметричное слияние, много-сессионный importer и пользовательские сценарии папок/поиска/экспорта. На code/test HEAD `767d61fee6e0f645a0eaff050978c612d7678315` push CI [#49611371083](https://github.com/SarvasGD/Projects/actions/runs/49611371083) завершился success. После синхронизации с main PR CI [#49611383759](https://github.com/SarvasGD/Projects/actions/runs/49611383759) на branch HEAD `767d61fee6e0f645a0eaff050978c612d7678315` также success: Manifest V3, JavaScript syntax, **82/82 DOM tests** и Playwright Chromium. Ветка синхронизирована с main `3247a9b256b01af1cec4e4cf56bd69a18ad0cf80`: 0 коммитов позади; PR #30 содержит 11 файлов только внутри Organizer. По поручению владельца независимое review не инициируется до завершения всей MVP-вехи и отдельного заказа.


### v0.6.1 — current MVP automation checkpoint

В кандидате проверены:
- deterministic merge при равных updatedAt, включая зеркальный порядок входов двух вкладок;
- собственный chrome.storage.onChanged echo для importer progress не отменяет generation/первый таймер; внешнее изменение job по-прежнему обновляет состояние вкладки;
- re-key по подтверждённому threadId сохраняет transcript, count и папочную привязку;
- sequential importer проходит очередь из двух диалогов через native click, сохраняет оба transcript/count и завершает job без failed items;
- активный transcript/count обновляется во второй вкладке;
- папки до четырёх уровней, drag-and-drop без открытия чата, удаление родительской папки с сохранением дочерних папок/чатов;
- полнотекстовый поиск и Markdown export;
- adaptive history priming: бюджет проходов рассчитывается по геометрии scroller и `aria-setsize` (обычная нижняя планка 120, жёсткий предел 10 000); регрессия собирает 2 500 stable IDs за более чем 120 шагов, включая повторное монтирование виртуализированных строк после восстановления scroll;
- runtime diagnostic version синхронизирована с версией manifest/package (v0.6.1).

Chromium browser smoke дополнительно проходит создание папки, перенос чата, поиск по transcript, скачивание .md, фильтр, внешние изменения Google history, collapse/restore, q-only и обычный Search fallback. На code/test HEAD `767d61fee6e0f645a0eaff050978c612d7678315` push CI [#49611371083](https://github.com/SarvasGD/Projects/actions/runs/49611371083) прошёл, а PR CI [#49611383759](https://github.com/SarvasGD/Projects/actions/runs/49611383759) на branch HEAD `767d61fee6e0f645a0eaff050978c612d7678315` подтвердил Manifest V3, JS syntax, **82/82 DOM tests** и Playwright Chromium. Scanner budget больше не обрывает историю фиксированно на 120 шагах; завершённый snapshot публикуется только после восстановления исходной позиции и обработки virtualized DOM remount. The importer job normalizer preserves up to 100,000 stable-ID queue, processed, failed and virtualized-position entries across reload. Equal-timestamp conflict resolution explicitly prefers an active, non-pending-delete record over a hidden/pending recovery snapshot. Runtime diagnostics now report v0.6.1 to match manifest/package.

Кандидат ещё не в main: main остаётся v0.6.0. PR #30 синхронизирован с main `3247a9b256b01af1cec4e4cf56bd69a18ad0cf80`; сравнение на момент проверки показывало 0 коммитов позади и 11 файлов Organizer. MVP Gate не объявляется пройденным до проверки всей доступной истории в реальном Google DOM и закрытия продуктовых решений из критериев приёмки. Независимое ревью до завершения этой крупной вехи не проводится по прямому указанию владельца.


**Граница размера очереди importer:** до 100 000 stable-ID сессий на одну задачу (согласовано с верхней границей `aria-setsize`). Очередь, processed, failed и карта позиций сохраняются/нормализуются в одном диапазоне; больше прежнего лимита 20 000 не отбрасывается при reload. Это не меняет лимит текста 100 000 символов на одну сессию.
