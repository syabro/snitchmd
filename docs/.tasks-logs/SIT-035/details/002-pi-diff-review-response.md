Review scope is the uncommitted SIT-035 changes over 2714960.

Repository files — rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch.

Lightpanda files — src/site_rules.zig, src/lightpanda.zig, src/browser/trafilatura.zig, src/test_routes.zig, src/rust/trafilatura/src/lib.rs, src/rust/trafilatura/src/sections.rs, src/rust/trafilatura/Cargo.toml, src/rust/Cargo.lock, src/browser/tests/snitchmd/apify_actor.md.

I will inspect these changes and their relevant call paths. Command execution is unavailable, so I cannot independently rerun the reported tests.
revise

No P0/P1 findings. Three P2 correctness issues remain.

### P2 — Section removal can merge retained content into a setext heading

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, lines 21–22

```rust
let end = found[i + 1..].iter().find(|(l, _)| l <= level).map_or(text.len(), |(_, r)| r.start);
cuts.push(range.start..end);
```

Removing `## Drop` from this input joins the introductory paragraph directly to the retained setext heading.

```text
intro
## Drop
removed

Kept
----
```

The output becomes `intro\nKept\n----\n`. CommonMark interprets both retained lines as one H2. The introductory paragraph changes meaning.

Fix by preserving a blank-line separator when a cut joins retained blocks that would otherwise merge. Add a setext-endpoint regression asserting that `intro` remains a paragraph.

### P2 — EOF cleanup modifies retained content, not just blank lines

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, lines 40–42

```rust
if at == text.len() {
    kept.truncate(kept.trim_end().len());
    kept.push('\n');
}
```

When the retained content ends with indented code, trim_end removes trailing spaces from the code itself. It also removes Unicode whitespace characters and replaces the retained final CRLF with LF.

The result path repeats the whitespace loss in 3rdparty/lightpanda/src/browser/trafilatura.zig, line 63.

```zig
try fill(result, frame, "", std.mem.trim(u8, text, " \t\r\n"), null, null, null);
```

Fix by removing only complete trailing blank lines, preserving the last nonblank line’s content and terminator. Avoid broad trimming of filtered content in the result path. Add trailing-code-space, Unicode-whitespace and CRLF cases through both output paths.

### P2 — Accepted heading rules can never match their identical source lines

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, lines 70–72

```rust
fn heading_line<'a>(text: &'a str, range: &Range<usize>) -> &'a str {
    let source = &text[range.clone()];
    source.lines().next().unwrap_or("").trim_end()
}
```

Validation accepts a rule containing `"# API "`. An identical source heading is reduced to `"# API"` before comparison, while the rule retains its trailing space. The section silently remains.

Fix by removing only the source line terminator, preserving exact heading text. Add a regression using the accepted trailing-space rule and an identical source heading.

Static review only. The reported tests were not independently rerun.**revise**

P0/P1 не обнаружены. Три замечания P2.

Область ревью — незакоммиченные изменения поверх 2714960.

- Репозиторий — rules.json, tests/rules.bats, docs/design.md, patches/lightpanda.patch.
- Дерево 3rdparty/lightpanda — src/site_rules.zig, src/lightpanda.zig, src/browser/trafilatura.zig, src/test_routes.zig, src/rust/trafilatura/src/lib.rs, src/rust/trafilatura/src/sections.rs, src/rust/trafilatura/Cargo.toml, src/rust/Cargo.lock, src/browser/tests/snitchmd/apify_actor.md.

### P2 — Удаление раздела меняет структуру сохранённого текста

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, строки 21–22

```rust
let end = found[i + 1..].iter().find(|(l, _)| l <= level).map_or(text.len(), |(_, r)| r.start);
cuts.push(range.start..end);
```

При удалении `## Drop` из такого документа пропадает разделитель перед сохранённым setext-заголовком.

```text
intro
## Drop
removed

Kept
----
```

Получается `intro\nKept\n----\n`. CommonMark разбирает обе сохранённые строки как один H2. Абзац intro становится частью заголовка.

Исправление — сохранять пустую строку на стыке, если без неё сохранённые блоки объединяются. Добавить тест, проверяющий, что intro остаётся абзацем.

### P2 — Очистка конца документа удаляет сохранённые символы

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, строки 40–42

```rust
if at == text.len() {
    kept.truncate(kept.trim_end().len());
    kept.push('\n');
}
```

trim_end удаляет не только пустые строки. Если перед удаляемым конечным разделом находится блок кода с отступом, исчезают конечные пробелы самого кода. Удаляются также пробельные Unicode-символы, а последнее сохранённое окончание CRLF заменяется на LF.

Ветка сохранения результата повторяет потерю обычных пробелов.

3rdparty/lightpanda/src/browser/trafilatura.zig, строка 63

```zig
try fill(result, frame, "", std.mem.trim(u8, text, " \t\r\n"), null, null, null);
```

Исправление — удалять только целые конечные пустые строки, сохраняя содержимое последней непустой строки и её окончание. Для отфильтрованного текста исключить широкое обрезание в ветке результата. Добавить случаи с конечными пробелами кода, Unicode-пробелом и CRLF для обеих веток вывода.

### P2 — Допустимое правило не совпадает с идентичной строкой заголовка

3rdparty/lightpanda/src/rust/trafilatura/src/sections.rs, строки 70–72

```rust
fn heading_line<'a>(text: &'a str, range: &Range<usize>) -> &'a str {
    let source = &text[range.clone()];
    source.lines().next().unwrap_or("").trim_end()
}
```

Валидация принимает строку правила `"# API "`, но перед сравнением идентичный исходный заголовок превращается в `"# API"`. Пробел в самом правиле сохраняется, поэтому раздел не удаляется.

Исправление — для точного сравнения удалять только окончание строки, а не пробелы заголовка. Добавить тест с правилом и исходным заголовком, содержащими одинаковый конечный пробел.

Повторный запуск коротких локальных тестов допустим в рамках ревью, но в этой сессии нет инструмента выполнения команд. Замечания основаны на проверке исходников, без запуска приведённых воспроизведений.