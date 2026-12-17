# Протокол пользовательского smoke test — 03.12.2026

**Проект:** Google Search AI Chat Organizer  
**Проверяемая версия:** v0.4.1  
**Корректирующая версия:** v0.4.2, PR #17  
**Основание:** два скриншота пользователя и его текстовый отчёт.

## 1. Наблюдавшиеся проблемы

| Симптом | Что подтверждено материалами | Корректирующая работа |
|---|---|---|
| Все счётчики показывают `?` | На первом снимке все видимые count badges не рассчитаны | Добавлены Google-specific user message selectors, capture after scan, debug-строка последнего capture |
| Неверно выделен текущий чат | На первом снимке открыт ответ на запрос о сериале, но в списке выделение осталось на первом чате | Удалён fallback к первой строке; приоритет mtid/content ID/active row; запоминание конкретного клика |
| Export вызывает системный alert | Второй скриншот показывает именно alert о неиндексированном тексте | Заменён на неблокирующее уведомление; перед предупреждением повторяется capture текущей сессии |
| Диагностика не появилась | На первом снимке правой панели нет | Диагностика сбрасывает старое hide preference при обновлении и имеет toggle в заголовке |
| Прокрутка тормозит и после конца панель застревает | Сообщено пользователем; скриншот не показывает внутреннее состояние прокрутки | Адаптивные интервалы, остановка по aria-setsize или четырём стабильным проходам, восстановление scrollTop |
| Общий count около 300 может быть верным | Пользователь оценку не перепроверял | Не утверждать точность; статус v0.4.2 отдельно показывает Google scan count и локальную базу. Перепроверить на меньшем аккаунте |

Сами скриншоты не копируются в публичный Git: на первом видны личный запрос и содержимое ответа Google. В репозитории сохраняются только структурные наблюдения и описание симптомов.

## 2. Что изменено в v0.4.2

- Постоянный launcher закреплён слева вне overlay.
- Пока история загружается или содержит неоднозначные строки, launcher остаётся видимым, сообщает причину и не позволяет скрыть штатную Google history.
- Подготовка истории использует быстрые adaptive waits, early-stop по `aria-setsize`, четыре стабильных прохода при отсутствии ожидаемого размера и восстановление начальной прокрутки.
- Диагностика снова появляется после обновления с v0.4.1; кнопку `i` можно использовать для повторного открытия/скрытия.
- Диагностика показывает current ID source, candidate count, message markers, count source, последнюю попытку capture и её результат.
- Current chat не выбирается по первой строке. Используются mtid, unique content-root ID, active row signals и конкретный клик пользователя.
- Добавлены явные selector candidates для Google user-query и data-message-type markers. Ответы/inline-source cards не трактуются как user messages.
- Export не блокирует браузерным alert.
- Temporary threads исключаются из локального архива.

## 3. Проверки

- 36 jsdom tests passed.
- Playwright Chromium MV3 smoke passed.
- PR #17 push CI: https://github.com/SarvasGD/Projects/actions/runs/47102332351
- PR #17 pull-request CI: https://github.com/SarvasGD/Projects/actions/runs/47102341946

## 4. Что ещё требует реального аккаунта

Автотесты подтверждают общую логику и новые сценарии, но они не могут доказать, что все message-role selectors совпадают с текущей разметкой конкретного аккаунта Google. После установки v0.4.2 проверить:

1. Открыть существующую многоходовую ветку и увидеть, что именно она выделена.
2. Убедиться, что count обновился и в диагностике указан источник.
3. Открыть новую ветку и повторить; убедиться, что текст не попал в соседнюю запись.
4. Свернуть органайзер; launcher должен остаться слева, открывать панель после завершения scan.
5. Нажать MD на открытой проиндексированной и неиндексированной ветке: ни в одном случае не должно появляться системное blocking alert.
6. Повторить один раз в Vivaldi.

Для дальнейшего разбора присылать новый «Снимок DOM» только если active ID или count ещё остаются нераспознанными. В нём важны строки «ID текущей сессии», «Реплик пользователя», «Источник» и «Последний захват».

## 5. Официальные изменения Google и совместимость Vivaldi

- AI Mode history: recent threads и search past threads через левую панель; https://support.google.com/websearch/answer/16011537
- Temporary threads: отдельная иконка справа сверху, ветка не сохраняется в истории и исчезает после выхода; https://support.google.com/websearch/answer/18752729
- Google announcement, 17.11.2026: https://blog.google/products-and-platforms/products/search/temporary-threads-ai-mode/
- Обновление AI answers: inline links, официальные сайты, article carousels, creator profiles; https://blog.google/products-and-platforms/products/search/updates-ai-mode-overviews-explore-web/
- Vivaldi is Chromium-based and supports unpacked Chrome extensions; some extensions can behave differently; https://help.vivaldi.com/desktop/appearance-customization/extensions/

CI uses Playwright Chromium, not Vivaldi. Browser-local `chrome.storage.local` data is separate in each browser profile.
