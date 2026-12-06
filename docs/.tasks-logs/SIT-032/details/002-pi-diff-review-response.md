Review scope is the uncommitted changes against HEAD f61fd4c. Files under review are rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch, and the six engine files represented by that patch. I’ll inspect both diffs and relevant source context. Command execution is unavailable, so I cannot rerun tests.
## Verdict — revise

Two P2 findings. No P0/P1 findings.

Scope is the supplied uncommitted diff against f61fd4c. Inspected rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch, and these engine files under 3rdparty/lightpanda/

- src/browser/dump.zig
- src/browser/trafilatura.zig
- src/lightpanda.zig
- src/browser/tests/snitchmd/content_tags.html
- src/browser/tests/snitchmd/n8n_integration.html
- src/browser/tests/snitchmd/n8n_workflow.html

### P2 — Category listings still receive unguarded removals

rules.json

```json
      "path": "/workflows/*/",
      "remove": [
        "p.sr-only:has(a[href$=\"llms.txt\"])",
        "a.back-link",
        "ul[class~=\"group/icons\"]",
        "body:has(n8n-demo) section:has(header.section-header):not(:has(h1))"
      ]
```

The URL matcher uses prefix matching, so category listings receive this rule. The canvas guard protects only section removal. A listing card using the shared group/icons markup still loses its node list without any n8n-demo.

The category negative test checks that “Listed template” survives, but contains neither node metadata nor back links. It therefore misses this collateral removal.

Guard the workflow-only removals with the template discriminator. Extend the category fixture with card node lists and back links, then assert their retention.

### P2 — Live workflow test does not require workflow content

tests/rules.bats

```bash
  [[ "$output" == $'# Automate support QA reviews with Intercom, GPT and Google Sheets\n\nCreated by\n\n'* ]]
  [[ "$output" == *$'\n\nCategories\n\n'* ]]
```

These positive assertions require only the title and metadata. Output containing no workflow description or setup instructions can pass every assertion in this test.

Require representative description text and setup content. Add persistent coverage for workflow 8225 as well. The exact-output Zig fixture provides useful deterministic coverage, but cannot detect live layout changes absent from that fixture.

## Remaining assessment

- Tag serialization looks correct. Opening and closing tags share the normalized name. Non-class attributes retain the existing formatter and escaping. Class filtering preserves quote and entity escaping.
- With both options disabled, the existing el.format path remains intact.
- The whole-heading check excludes mixed heading text and unrelated buttons. The generic extraction fixture covers page headers, aside/navigation chrome, and copy-link buttons.
- Pair selectors are component-based rather than tied to the three example URLs. No additional demonstrated selector defect found.
- No n8n-specific engine logic found. No documentation inconsistency found within the agreed scope.

Static inspection only. Tests, live extraction, and clean patch replay were not independently rerun.## Вердикт — revise

Два замечания P2. Замечаний P0/P1 нет.

Проверены предоставленные незакоммиченные изменения относительно f61fd4c в rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch и шести файлах движка под 3rdparty/lightpanda/

- src/browser/dump.zig
- src/browser/trafilatura.zig
- src/lightpanda.zig
- src/browser/tests/snitchmd/content_tags.html
- src/browser/tests/snitchmd/n8n_integration.html
- src/browser/tests/snitchmd/n8n_workflow.html

### P2 — Ограничение для каталогов распространяется не на все удаления

rules.json

```json
      "path": "/workflows/*/",
      "remove": [
        "p.sr-only:has(a[href$=\"llms.txt\"])",
        "a.back-link",
        "ul[class~=\"group/icons\"]",
        "body:has(n8n-demo) section:has(header.section-header):not(:has(h1))"
      ]
```

Сопоставление пути префиксное. Правило применяется также к `/workflows/categories/…`. Наличие n8n-demo требуется только для удаления секций. Ссылки back-link и списки group/icons удаляются независимо от него.

Это подтверждённая по коду недостаточная изоляция правила, а не установленная потеря содержимого на живом каталоге. Отрицательный тест содержит только заголовок и карточку без списков узлов и обратных ссылок. Он проверяет сохранение секций, но не всего содержимого каталога.

Нужно ограничить удаления, предназначенные для шаблонов, условием n8n-demo. В отрицательный тест добавить списки узлов и обратные ссылки с проверкой сохранения.

### P2 — Живой тест workflow не требует основного текста

tests/rules.bats

```bash
  [[ "$output" == $'# Automate support QA reviews with Intercom, GPT and Google Sheets\n\nCreated by\n\n'* ]]
  [[ "$output" == *$'\n\nCategories\n\n'* ]]
```

Положительные проверки требуют только заголовок и метаданные. Все утверждения теста допускают результат без описания workflow и инструкций настройки.

Нужно проверять характерный текст описания и содержимое раздела настройки. Проверка workflow 8225 выполнена вручную и отражена в журнале, но постоянного теста для него нет. Полное сравнение Markdown в Zig полезно, однако не обнаруживает изменения живой страницы, отсутствующие в фикстуре.

## Остальная оценка

- В сериализации открывающего и закрывающего тегов используется одно нормализованное имя.
- Атрибуты сохраняют существующий форматтер и экранирование. Фильтрация классов корректно обрабатывает кавычки и HTML-сущности.
- При выключенных опциях сохраняется путь через el.format.
- Проверка кнопки исключает смешанный текст заголовка и посторонние кнопки. Фикстура покрывает исключение шапки сайта, aside, nav и кнопки копирования.
- Селекторы парных интеграций привязаны к компонентам, а не конкретным проверочным URL. Других обоснованных дефектов селекторов не найдено.
- Специфичной для n8n логики в изменениях движка нет. Изменённое описание в docs/design.md соответствует реализации и указанным ограничениям.

## Основания проверки

Прочитан журнал исполнителя. В нём зафиксированы 2476 успешных тестов, Bats 2/2, проверка трёх целевых URL без потери согласованного содержимого и побайтовое совпадение шести файлов после чистого применения патча. A/B дал одинаковый Markdown на GitHub, MDN, Wikipedia и paulgraham. На Stack Overflow различались языки блоков кода, журнал связывает это с различиями гидратации DOM.

Повторно запустить тесты и применение патча невозможно через доступные здесь инструменты чтения и поиска файлов. Новые запросы к n8n также выходят за согласованный лимит восьми запросов, который уже исчерпан. Поэтому результаты запусков приведены по журналу, а выводы ревью основаны на непосредственном чтении кода и тестов.