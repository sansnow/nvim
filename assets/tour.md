# 静 · A quiet workspace

Press **Space mr** to compare rendered Markdown with raw text. Insert mode reveals
the source around your cursor. Headings, links, lists, tables, code, and callouts
stay editable in the same buffer.

> [!TIP] Try the task workflow
> Put your cursor on a checkbox and press **Space nc**. It cycles from todo to
> doing to done. Press **Space na** to add another task below your cursor.

## Small steps

- [ ] Find a file with Space pf
- [-] Make something useful
- [x] Take a breath

Use **Space nT** to see open tasks in the current project, or **Space nt** for your
Obsidian vault. Press Enter on a result to jump to its checkbox, then **Space nc**
to update it and **Ctrl-s** to save. Completed tasks disappear from the next search.
Task searches include unsaved edits and exclude fenced examples and templates.

## Links and notes

Your vault is `~/Documents/notes`. Press **Space nd** for today's journal,
**Space nn** to create a note, or **Space nf** to switch notes. Inside the vault,
type `[[` for note completion and `#` for tag completion. Press Enter on a link to
follow it; **Space nb** shows backlinks. Use **Space np** for existing templates.

## A tiny table

| Mood | Theme | Key |
| --- | --- | --- |
| Ink | Sumi | Space ut |
| Forest | Moss | Space ut |
| Paper | Paper | Space ub |

## Code remains code

```typescript
// TODO: build one small thing today
const focus = { calm: true, distractions: 0 };

// Code examples do not become tasks in the agenda:
// - [ ] this is a comment, not a note task
```

> [!NOTE]
> Themes are saved when selected with Space ut. Space ub switches between your
> last dark and light selections. Space uz enables a centered writing space.

---

[Complete keymap reference](../README.md) · 少しずつ / little by little
