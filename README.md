# 黒 / KURO

A quiet Neovim 0.12+ workspace with a dithered-skull ASCII dashboard,
16 calm dark and light themes, coding tools, and an Obsidian writing workspace.
Fresh installs open in Paradise, the charcoal palette used by this setup.

## Install on a fresh Linux system

Install Git, then run these commands from your normal user account. The clone
command expects an unused config directory. Move an existing config aside first
if you want to keep it.

```sh
config="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
git clone https://github.com/sansnow/nvim.git "$config"
bash "$config/scripts/bootstrap.sh" --deps
export PATH="$HOME/.local/bin:$PATH"
nvim
```

Add the PATH line to your shell profile if your distro does not include it.
For a private repository, authenticate with GitHub or clone using
`git@github.com:sansnow/nvim.git`. The installer supports apt (Ubuntu/Debian),
dnf (Fedora), and pacman (Arch). On another distribution, install the packages
under **Dependencies** and run the script without `--deps`. On Arch, start from
an up-to-date system. Use a current Node.js LTS for web projects.

The script reuses compatible tools already on PATH. On x86-64 or ARM64 glibc
Linux it can install verified user-local builds of Neovim 0.12.6 and Tree-sitter
0.26.11 if needed. Plugins install at the revisions in `lazy-lock.json`.
Open a project to install its language tools on demand, or run `:KuroInstall`
and wait for Mason to finish. Run `:checkhealth kuro` to inspect the result.

The repository includes the dashboard, themes, mappings and note templates.
Sync your Obsidian vault separately to `~/Documents/notes` or set
`OBSIDIAN_VAULT`. Configure your terminal font and WakaTime credentials on the
new machine if you use them. Mason tools and system packages follow their
respective package registries.

## Try the features in five minutes

**Leader = Space.** Press a key sequence in normal mode; press `Esc` first if unsure.
Press Space and pause to browse the key guide. `Space pk` searches every mapping.

On the dashboard, use these **single keys**, without Space:

| Key | Action |
| --- | --- |
| `a` | Floating calendar; Enter on a date opens its journal |
| `l` | Plugins / Lazy manager |
| `r` | Recent files |
| `e` | New empty buffer in insert mode; Esc, then `:w filename` saves it |

Use `f/g/n/d/c/q` for files, grep, notes, the daily journal, themes, and quit.

| Try this | Keys | What happens |
| --- | --- | --- |
| Find your code | `Space pf` → type a filename → Enter | Fast file picker; `Space ps` searches file contents |
| Read a tool's manual | `Space pm` → type `git`, `curl`, etc. → Enter | Search installed man pages, preview them, then open with `:Man` |
| Manage files | `-` → edit names / add a line → `:w` | Floating Oil explorer; review changes, then `q` to close |
| Bookmark two files | `Space a` in each → `Ctrl-e` | Harpoon menu; `Space 1/2` jumps instantly |
| Learn the controls | `Space hl`, `Space hw`, `Space hs` | Built-in help for LSP, layouts and search; Ctrl-] follows links |
| Search the project | `Space /` or `Space sg`; `Space sw` for a word/selection | Live grep from the current file's Git root; `Space sG` searches its directory |
| Arrange your workspace | `Space wv/ws`, then `Space wV/wS/wt` | Create splits, arrange them side by side / stacked, or toggle the layout |
| Explore language tools | Open a code file → `K`, `gd`, `gr` | Hover, definitions, references; first use installs missing tools |
| Refactor / format | `Space cr`, `Space ca`, `Space f` | Rename, code actions, formatting |
| Check problems | `Space cd`, then `[d` / `]d` | Project diagnostics and diagnostic navigation |
| Explore Git | `Space gg`, `Space gp`, `Space gb` | Status, hunk preview, line blame inside a Git repo |
| Open a terminal | `Space tt` | Floating terminal; use the same key to hide it |
| Try Markdown | `Space mt`, then `Space mr` | Open the included feature tour; toggle rendering |
| Try tasks | On a checkbox: `Space nc`; `Space na` adds one | Cycle `[ ]` → `[-]` → `[x]` → `[ ]`; Ctrl-s saves |
| See open tasks | `Space nt` / `Space nT` | Vault / current-project task picker; Enter jumps to a task |
| Find code TODOs | `Space nC`, or `[t` / `]t` | Search or jump between TODO / FIXME / NOTE comments |
| Open your vault | `Space nf` / `Space ns` | Switch notes / search `~/Documents/notes` |
| Start today's journal | `Space nd` | Create/open today's entry in the existing `Journals` folder |
| Browse journal dates | `Space nD` | Floating month calendar; Enter opens the selected date |
| Create linked notes | `Space nn`, then type `[[` in a vault note | Create a note; get link completion; Enter follows links |
| Explore note context | `Space nb`, `Space ng`, `Space np` | Backlinks, tags, existing note templates |
| Try every theme | `Space ut`; `Space ub` switches dark/light | Select a theme and press Enter to save it |
| Focus on writing | `Space uz`; `Space ms` in Markdown | Centered Zen mode; optional spell checking |
| Debug | `Space tb`, then `F5` | Add a breakpoint; install an adapter on first use and launch |
| Resume work | Quit, reopen in the project, `Space pr` | Restore the project session |

Start with `Space mt` for a safe, editable Markdown/task demo. Debugging additionally
needs a build or running dev server; see the debugging section below.

![KURO dashboard, rendered from its captured Neovim buffer and highlight groups](assets/dashboard-preview.png)

## Start

Open `nvim`. Plugins are installed by lazy.nvim on first launch. Language servers,
formatters and syntax parsers install asynchronously when you first open a supported file.
Give installations time to finish before exiting. Subsequent launches use the installed tools.

Useful commands:

```vim
:KuroInstall          " Preinstall the main web, Go, C/C++ and Lua tooling / parsers
:KuroInstallExtras    " Preinstall the additional configured language servers
:KuroDebugInstall     " Install JS, C/C++ and Go debug adapters
:KuroLspRestart       " Restart configured language servers
:KuroCalendar         " Floating calendar; Enter opens a daily journal
:checkhealth kuro
:Mason
:ConformInfo
:Lazy profile
```

`KuroInstall` commands load their plugins on demand. Extra languages need their
own compilers / runtimes; Mason installs editor tools, not project runtimes.
Set `KURO_OFFLINE=1` to stop automatic Mason and parser installation during offline
use or tests. Lazy can still install a missing plugin during bootstrap.

## Help, search and window layouts

Use `:KuroHelp` (`Space hh`) for the local guide, or `:KuroHelp lsp`,
`:KuroHelp windows`, `:KuroHelp search`, `:KuroHelp keys`. The same pages open
with `:help kuro-lsp` and `:help kuro-windows`. Follow help links with Ctrl-]
and go back with Ctrl-t. `Space sh` searches all Neovim help tags.

| Keys | Action |
| --- | --- |
| `Space /`, `Space sg`, `Space ps` | Live project grep (current file's Git root, otherwise cwd) |
| `Space sG` | Grep the current file's directory |
| `Space sw`, `Space pw` | Literal word / visual selection search |
| `Space sb` | Current-buffer lines |
| `Space ss`, `Space sS` | Document / workspace symbols, after an LSP attaches |
| `Space sm`, `Space sk`, `Space sc`, `Space sR` | Man pages / keymaps / commands / resume picker |
| `Space sr` | Replace current word in the file; edit the replacement before Enter |
| `Space hl`, `Space hw`, `Space hs`, `Space hk` | LSP / windows / search / key reference |
| `Space cl`, `Space cR` | LSP health / restart configured servers |
| `grr`, `gri`, `grt`, `grn`, `gra` | References / implementations / type / rename / actions |
| `Space wH/wJ/wK/wL` | Move this split to an outer edge |
| `Space wV`, `Space wS`, `Space wt` | Arrange existing splits side by side / stacked / toggle |
| `Space wx`, `Space wr/wR`, `Space wT` | Swap / rotate splits / move split to a new tab |
| `Space w=`, `Ctrl-arrow` | Equalize / resize splits |
| `Space wc`, `Space wo` | Close split / keep only this split |

Layout commands preserve unsaved buffers and exclude floats. They also work as
`:KuroLayout vertical`, `:KuroLayout horizontal`, or `:KuroLayout toggle`.
`Space wh/wj/wk/wl` focus adjacent splits; `Space wv/ws` create them.
`Space w` still saves and `Space s` still starts replacement after the mapping
timeout; use Ctrl-s and `Space sr` for explicit alternatives. `gr` retains the
reference picker and waits briefly for its longer LSP aliases.

## Daily DSA practice

Open Neovim without a file to see three practice shortcuts on the KURO dashboard.
Press **L** for LeetCode and your current streak, **S** for your Striver progress
and **D** for today's challenge. Lowercase `d` still opens your journal.
The dashboard reads local progress immediately and refreshes LeetCode in the
background. Only the current UTC day's challenge is shown from the cache.

Start with `:StriverDaily` (**Space ln**) for the first unfinished exercise.
The bundled [Striver A2Z sheet](https://takeuforward.org/prep-hub/strivers-a2z-dsa-sheet)
has 453 practice problems and 42 lessons. `:Striver` (**Space ls**) opens
the whole sheet. Try `:Striver two sum` or `:Striver binary search` to narrow it down.

| In the sheet | Action |
| --- | --- |
| `p` / `t` | Find any problem / pick a topic. |
| `j` / `k` | Move between entries. Counts such as `5j` use relative line numbers. |
| `Tab` / `Shift-Tab` | Jump to the next / previous unfinished exercise in this view. |
| `[` / `]` | Jump between topics. |
| `Enter` | Read the prompt, examples and constraints with solutions hidden. |
| `c` / `C` | Code in the last language used this session / choose a language. |
| `l` | Open the linked problem in LeetCode. The sheet marks 287 links with `L`. |
| `v` | Watch the linked video (`▶`, 369 entries) or search YouTube. |
| `s` | Reveal the explanation and reference code where available. |
| `o` / `O` | Open the original problem or lesson / the full A2Z website. |
| `x` / `*` | Toggle completion / flag for review. |
| `f` / `F` / `Esc` | Choose a view / filter by words / clear filters. |
| `?` / `q` | Show shortcuts / close the view. |

In the reader, press `e` for examples, `s` to reveal or hide explanations and
`a` to jump to reference code. After revealing a solution, use `L` to choose a
reference language and `[` or `]` to compare approaches. Press `b` to return to
your position in the sheet, `O` for the editorial or `R` to refresh the page.

Press `c` to open your answer beside the prompt, or below it in a narrow window.
New files use takeUforward's public starter code for C++, Python, Java,
JavaScript, Go or C# when available. Python hints and JavaScript JSDoc use
the matching Java signature where possible. Save with `:w`. Existing files
and unsaved answers are preserved. While coding, use `,p` for the prompt,
`,s` for the solution, `,x` for completion and `,b` for the sheet.

The reader uses curl and Python 3 to cache public pages on demand. Source
languages and comments vary. Use `o` for diagrams. Progress, cached exercises,
and eight local C++ and Python example pairs work offline.

Accepted submissions from leetcode.nvim immediately check every row with
the same LeetCode link. To pick up solves from the website, the sheet syncs
when opened or refocused (at most once per minute) and every five minutes
while active. Use `:StriverSync` or press `R` in the sheet to sync now.
The sync only reads LeetCode and updates your local sheet.

The status list provides no completion dates, so imports count toward totals
without increasing today's count. Manual checks and review stars are preserved.
Uncheck a synced row with `x` to practice again. It stays unchecked on later
imports until you check it or submit another accepted solution in Neovim.
Rows without a LeetCode link stay manual.

Your solutions and progress live under
`stdpath("data")/striver`, and editorial copies under `stdpath("cache")/striver`.
Keep account cookies private. They never belong in this repository.

### LeetCode

Open [leetcode.nvim](https://github.com/kawre/leetcode.nvim) with `:Leet`
(**Space ll**). Press `s` on its sign-in screen and follow the plugin's cookie
prompt in Neovim. After signing in, use **Space ld** for today's challenge,
`:Leet list` for the problem picker and `:Leet lang` to change from C++.
In a LeetCode question use **Space lr** to test and **Space lS** to submit.
`:Leet exit` closes the session and restores your project directory.
Launching `nvim leetcode.nvim` starts a dedicated session instead.

Run the offline checks with `python3 -B tests/striver_parser.py` and
`KURO_OFFLINE=1 nvim --headless -i NONE '+luafile tests/striver.lua'`.
To rebuild the index, pipe the public sheet HTML into
`python3 scripts/striver.py index`, review the output and update
`lua/kuro/striver/sheet.json` and the expected counts in the test together.

## Dependencies

- Neovim **0.12+**, Git, curl, tar, unzip, a C compiler, and **tree-sitter CLI 0.26.1+**.
  Install tree-sitter CLI from your OS package manager or upstream binaries, not npm.
- `rg` and `fd` for fast searching.
- Node.js and npm for web tools. Install project dependencies normally.
- **Go** on `PATH` for gopls, goimports, building, tests, and Delve.
- Rust / Cargo / rustfmt / Clippy for Rust projects.
- Python 3 with venv / pip support for Python tools and clang-format's Mason package.
- A **Nerd Font Mono** in your terminal, with Noto Sans CJK or another CJK fallback.
  Select the mono font in your terminal preferences.
- Clipboard operations need a working provider, e.g. `wl-clipboard` on Wayland or
  `xclip` / `xsel` on X11. See `:checkhealth vim.provider`.
- Optional: `lazygit` for its full terminal UI; otherwise `Space gg` opens git status.
  `trash-put` makes Oil use the trash; otherwise deletions are permanent after Oil's confirmation.

After installing Go or Rust, restart Neovim, then run `:KuroInstall` / open a Rust project.

## Obsidian, Markdown, and tasks

The vault is **`~/Documents/notes`**. Set `OBSIDIAN_VAULT=/absolute/path` before
starting Neovim to use a different vault. The config reads the vault's Obsidian
`daily-notes.json` and `templates.json`: your daily folder is `Journals`, with
`templates` used for existing templates. A configured Obsidian daily template
wins; otherwise new daily notes use the bundled Focus / Tasks / Notes / Reflection
template. Existing daily notes are opened as they are. No vault migration is needed.

The maintained [obsidian.nvim](https://github.com/obsidian-nvim/obsidian.nvim)
release provides wiki links, note/tag completion through its in-process LSP,
backlinks, tags, templates, daily notes, and note extraction. Note names use readable
slugs and avoid collisions; new notes start with a title heading. Existing frontmatter is preserved without automatic
insertion or rewriting. Format-on-save is disabled in vault buffers; `Space f`
remains available when you want explicit formatting.

| Key in normal mode | Notes / Markdown action |
| --- | --- |
| `Space nn`, `Space nd`, `Space ny` | New note / today / yesterday (calendar days) |
| `Space nD` / `:KuroCalendar` | Floating calendar linked to your daily journals |
| `Space nf`, `Space ns` | Find note / search vault text |
| `Space nb`, `Space ng`, `Space nl` | Backlinks / tags / links in current note |
| `Space np`, `Space nr` | Insert template / rename note and update backlinks |
| `Space nv`, `Space ni` | Floating vault explorer / existing vault `todo.md` |
| `Space no` | Open current note in the Obsidian desktop app |
| `Space ne` in visual mode | Extract selected text into a linked note |
| `Enter`, `[o`, `]o` in vault notes | Follow link / previous link / next link |
| `Space mt`, `Space mr`, `Space ms` | Feature tour / rendering toggle / spell checking |
| `Space na`, `Space nc` | Insert checkbox below cursor / cycle its status |
| `Space nt`, `Space nT`, `Space nC` | Vault tasks / project Markdown tasks / code comments |

[render-markdown.nvim](https://github.com/MeanderingProgrammer/render-markdown.nvim)
renders headings, tables, fenced code, links, checkboxes, and Obsidian-style
callouts directly in the editable buffer. In insert mode the source is exposed.
Obsidian's duplicate UI renderer is disabled. Markdown wraps at words and supports
optional spelling. The Obsidian app is only needed for `Space no` and its app-only
features such as graph view; cloud sync is not configured by this setup.

Task status is plain Markdown: `- [ ]` todo, `- [-]` in progress, `- [x]` done.
Both bullet and numbered checklists work. The agenda searches asynchronously
with ripgrep, excludes YAML frontmatter, fenced examples, templates and trash,
and incorporates unsaved edits from loaded Markdown buffers. In-progress tasks
appear first. Enter opens the source; update with `Space nc`, save with Ctrl-s,
and reopen the picker to refresh. Due dates or tags written on the task line
remain searchable. Tasks are edited in place, without a separate task database.

## Calendar

Press `a` on the dashboard, `Space nD` anywhere, or run `:KuroCalendar` for a
floating month calendar. It starts on today's date, with Monday as the first
weekday. Today's date uses the theme accent, the selected day is highlighted,
and dates with existing journals are underlined.

Use `h/l` or Left/Right for days, `j/k` or Down/Up for weeks, `[` / `]` or
PageUp/PageDown for months, and `t` to return to today. Click a day to select it.
Press **Enter** to open/create that day's Obsidian journal using your configured
daily-note folder, filename format, and template. `q` / Escape closes the
calendar; using its shortcut again also closes it. The calendar is local and
loads on demand, with no additional plugin or account required.

![Floating calendar](assets/calendar-preview.png)

## Themes

`Space ut` / `:KuroTheme` opens the live theme browser. Move with the arrow keys,
Ctrl-j / Ctrl-k, or hover a row with the mouse to preview it across the editor.
Each row has an eight-color palette strip on the right: background, text, and
accent colors. Type to filter the list. **Enter saves** the selected theme;
**Escape restores** the theme you had before opening the browser. Browsing alone
does not change your saved theme or remembered dark/light choices.

![Live theme browser with palette swatches](assets/theme-picker-preview.png)

`Space ub` / `:KuroThemeToggle` switches between your last confirmed dark and
light choices. The theme manager updates floats, icons, Markdown UI, tabline and
statusline for the new background, including light mode. Extra themes load only
when selected or when their palettes are needed by the browser, keeping startup lean.

| Theme name for `:KuroTheme NAME` | Style |
| --- | --- |
| `kuro` | Custom charcoal / ivory Gruvbox |
| `sumi` | Custom cool blue ink, dark |
| `moss` | Custom muted green, dark |
| `paper` | Custom warm rice paper, light |
| `mist` | Custom cool gray morning, light |
| `kanagawa-dragon`, `kanagawa-wave`, `kanagawa-lotus` | Muted dark ink, Hokusai blue, light parchment |
| `tokyonight-night`, `tokyonight-moon`, `tokyonight-day` | Dark indigo, blue gray, daylight |
| `everforest-dark`, `everforest-light` | Dark forest / light meadow |
| `catppuccin-mocha`, `catppuccin-latte` | Dark / light pastel |
| `paradise` | Default. Charcoal and muted accents from the [Paradise palette](https://github.com/paradise-theme/paradise), with KURO's Neovim highlights |

Example: `:KuroTheme sumi`. The choice is saved under Neovim's state directory
in `kuro/theme.json`. For a temporary launch override use `KURO_THEME=paper nvim`.
Custom palettes live in `lua/kuro/theme.lua`; upstream theme settings live in
`lua/plugins/themes.lua`.

![Paper light theme dashboard](assets/dashboard-light-preview.png)

## Language support

| Language / framework | Language server | Formatting |
| --- | --- | --- |
| JS, JSX, TS, TSX, React, Next.js | vtsls + project TypeScript plugins, ESLint | Project Prettier / prettierd, Mason Prettier fallback |
| Astro | Astro server with project or Mason TypeScript SDK, ESLint | Prettier + project Astro plugin |
| Tailwind CSS v3 / v4 | Tailwind language server, including `cn`, `clsx`, `cva` calls | Project Prettier plugins |
| Go | gopls, staticcheck analyses, inlay hints | goimports + gofmt |
| C, C++ | clangd with background index and clang-tidy | clang-format |
| Lua / Neovim config | LuaLS + lazydev | StyLua |
| Python | basedpyright + Ruff | Ruff imports + formatting |
| Rust | rust-analyzer + Clippy | rustfmt |
| Vue 3 | Vue LS + vtsls TypeScript plugin | Prettier |
| Svelte | Svelte LS + ESLint | Prettier + project Svelte plugin |
| HTML, CSS, SCSS, JSON | VS Code language servers | Prettier |
| YAML, TOML | YAML LS, Taplo | Prettier, Taplo |
| Bash / shell | bash-language-server | shfmt |
| Docker / Compose, Terraform | Docker servers, terraform-ls | Terraform CLI when present |
| Markdown / MDX | Marksman (Markdown features) | Prettier + MDX support |
| PHP | Intelephense | Server support / your project formatter |

LSP runs only for matching filetypes. Tailwind and ESLint also use their upstream
project-root checks. Python Ruff provides lint / import fixes while basedpyright
provides types. Inlay hints start hidden; toggle them with `Space uh`.
This config enables vtsls only; it does not also start a duplicate tsserver client.

For Next.js, install the project's dependencies and keep
`"plugins": [{ "name": "next" }]` under `compilerOptions` in `tsconfig.json`.
vtsls uses the workspace TypeScript SDK so the Next.js plugin can supply App
Router diagnostics and suggestions. For typed routes, run `next dev` or
`next typegen` through your package manager to generate the project's route types.

Type a component or exported symbol and select its completion with `Tab`,
then press `Enter` to insert it and its import. Auto-imports prefer configured
aliases such as `@/components/Button`. `Space ca` opens quick fixes and
refactors, and `Space cr` renames a symbol across imports and exports.
`Space cm` adds missing imports, `Space cu` removes unused imports, and
`Space ci` organizes imports for the current file. Renames made in NvimTree
or Oil can update TypeScript and JavaScript imports. Review the changed buffers
before saving them.
For Astro / Svelte formatting, install the matching plugin in the project:

```sh
npm install -D prettier prettier-plugin-astro   # Astro project
npm install -D prettier prettier-plugin-svelte # Svelte project
```

Add `"plugins": ["prettier-plugin-astro"]` or the corresponding Svelte plugin to
your project's Prettier config. Existing project configurations take precedence.
Format on save has an 800 ms budget; `Space f` performs manual asynchronous
formatting. `Space uf` toggles format on save. ESLint fixes are explicit with `Space cE`.

For C++, generate `compile_commands.json`, e.g. with
`cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`. clangd searches the project
and conventional build directory; use a project `.clangd` to point to another directory.
Without a compile database, simple files use clangd's fallback flags.

## Keys

Leader is **Space**. Your main bindings from both v1 configurations are retained.
Press Space and wait briefly for which-key.

| Key | Action |
| --- | --- |
| `Space e` / `Space ef` | Toggle the left file tree / reveal the current file |
| `-`, `Space pv` / `Space pj` | Floating editable file manager / files at cwd / beside current file |
| `Space pf` / `Ctrl-p` | All files / Git files (falls back outside a repo) |
| `Space ps` / `Space pw` | Live project search / current word or selection |
| `Space pb` / `Space po` / `Space pp` | Buffers / recent files / projects |
| `Space pc` / `Space pk` | Command palette / keymap search |
| `Space pm` / `Space ph` | Installed man pages / Neovim help |
| `Space a` / `Ctrl-e` | Add Harpoon bookmark / edit bookmark menu |
| `Ctrl-t`, `Ctrl-y`, `Ctrl-l`, `Ctrl-;` | Jump to Harpoon files 1–4 |
| `Space 1`–`Space 4` | Same jumps for terminals without Ctrl-semicolon support |
| `Tab` / `Shift-Tab` | Next / previous buffer |
| `Space bd` / `Space bo` | Close buffer / close other buffers |
| `Space bn` / `Space pL` | New empty buffer / plugin manager |
| `Space f` | Format buffer or selection |
| `gd`, `gD`, `gr`, `gI`, `gy`, `K` | Definition, declaration, references, implementation, type, hover |
| `Space cr` / `Space vrn` | Rename symbol |
| `Space ca` / `Space vca` | Code action (also visual selection) |
| `Space ci` / `Space cE` | Organize imports / ESLint fix all |
| `Space cm` / `Space cu` | Add missing imports / remove unused imports |
| `Space vrr` / `Space vws` / `Space vd` | References / workspace symbols / line diagnostics |
| `[d` / `]d` | Previous / next diagnostic (corrected from the reversed old maps) |
| `Space cd` / `Space cs` / `Space cq` | Diagnostics panel / outline / quickfix panel |
| `Ctrl-j` / `Ctrl-k` | Previous / next quickfix item (old bindings retained) |
| `Space wh/wj/wk/wl`, `Space wv/ws` | Window focus / vertical or horizontal split |
| `Space gg/gl/gs/gr/gp/gb` | Git status, log, stage hunk, reset hunk, preview, blame |
| `Space tt` / `Ctrl-\` | Toggle floating terminal (also inside terminal) |
| `Esc Esc` in terminal | Enter terminal normal mode |
| `Space pr` / `Space pS` | Restore project session / choose session |
| `Space uz/uh/uf/lx` | Zen / inlay hints / format on save / inline diagnostics |
| `Space uu` | Toggle the undo tree. Moving through the tree changes the buffer. |
| `gcc` / `gc` + motion or selection | Native comment toggle |
| `gsa` / `gsd` / `gsr` | Surround add / delete / replace (mini.surround) |
| `Space rc` | Remove parsed comments from the file; undo with `u` |
| `Ctrl-s` / `Space w` | Save |

Clipboard yank (`Space y/Y`), black-hole paste/delete (`Space p/d`), centered
scrolling, visual `J/K`, executable permission (`Space x`), `Space vpp`, and
`Space Space` to source the current Lua/Vimscript file are retained.
`Ctrl-f` uses your tmux-sessionizer when available, with a project picker fallback.
Old AI, co-editing and animation shortcuts that depended on unconfigured services
are omitted. Ctrl-l remains a Harpoon jump; window focus uses Space wl.

Completion uses `Ctrl-n/p` or arrows to select, **Enter to accept a selected item**,
`Ctrl-space` to request completion / docs, and `Tab` / `Shift-Tab` for snippet
placeholders or menu navigation. Enter starts a normal newline when nothing is selected.

## Files as a buffer

Open Oil with `-`. Edit names with normal Vim motions, add lines to create files,
append `/` to create directories, delete lines with `dd`, or copy entries with `yy/p`.
Use `:w` to review and apply filesystem changes. `Enter` opens a file, `-` or
Backspace goes up, `Ctrl-p` previews, `g.` toggles hidden files, `g?` opens help,
and `q` closes the float. Oil can request LSP import updates during file renames.
Use `:Oil` for a full-window buffer, or `nvim directory/` to open a directory directly.

## Side file tree

`Space e` toggles the persistent NvimTree sidebar. It follows the active file and
keeps its root synced with `:cd`; use `Space ef` to reveal the current file manually.
Press `g?` inside the tree for its built-in key guide. `a`, `r`, `d`, `x`, `c`, and
`p` create, rename, trash, cut, copy, and paste files. `H` shows or hides dotfiles,
`I` toggles Git-ignored files, and `q` closes the tree. File and directory Git state
and LSP diagnostics appear alongside the names.

## Debugging

Debug plugins load only on the first debug key / command. `F5` installs a missing
adapter, then asks you to press F5 after installation. `Space tb` toggles a
breakpoint, `Space tB` adds a condition, `F10/F11/F12` step over/in/out,
`Space tu` toggles panels, `Space te` evaluates, and `Space tq` stops debugging.

- C/C++ / Rust: build an executable with debug symbols (`-g`), then select it.
- Go: debug the current package or its tests with Delve.
- Next / Astro / Node: start the dev server with Node's inspector enabled, then
  choose **Attach Node**. Use the project's documented inspector command; for example
  `NODE_OPTIONS='--inspect' npm run dev` when supported by that dev script.
- Browser: install Chrome / Chromium and choose the dev server URL. Source maps
  must be enabled by your project's development build.
- nvim-dap also reads `.vscode/launch.json` configurations for registered adapters.
  Editor configuration cannot guarantee source-map behavior in every project.

## Appearance and performance

The dashboard uses a monochrome text-ASCII conversion of your supplied skull
image. All artwork characters are plain ASCII. Five precomputed sizes preserve
the image's proportions, and `lua/kuro/dashboard.lua` selects the largest size
that fits the terminal. Small terminals also use tighter spacing. The caption
無常 means “impermanence”; 静かな心 means “a quiet mind.”

Edit `assets/dashboard.txt` for the large (80 × 26) artwork. The smaller versions
are `dashboard-medium.txt` (64 × 21), `dashboard-compact.txt` (48 × 16),
`dashboard-tiny.txt` (32 × 10), and `dashboard-micro.txt` (20 × 6).
To convert another image and update all five sizes together:

```sh
python3 ~/.config/nvim/scripts/image_to_ascii.py /path/to/image.png
```

Conversion needs Python and Pillow. Neovim itself reads only the generated text;
no image viewer, image plugin, or converter runs during startup. Restart Neovim
after editing or regenerating the art.

No dashboard shell subprocesses, smooth scrolling, animated indent guides,
automatic update checks, or idle language servers. Lazy loads completion/LSP on
editing, formatters on save, and debug tools on demand. Notes and Markdown rendering load for Markdown or their keys;
additional themes load when selected or when browsing palettes. Treesitter, Oil, icons,
the theme and Snacks are the small eager core. Files over 1 MiB and minified files
use Snacks' bigfile filetype, avoiding LSP, completion and parser work.

`lazy-lock.json` records the plugin revisions used. Use `:Lazy restore` for those
versions; after intentional upgrades run `:TSUpdate`. `:Lazy profile` reports
startup timings on your own hardware; LSP indexing is separate from editor startup.

Tool discovery indexes servers by filetype and caches successful executable
lookups. Missing tools are checked again on later filetype events; restarting LSP
clears the cache. Installed tools skip Mason registry refreshes. Buffer-local LSP
keys are set once even when multiple servers attach. Markdown checkbox toggles
parse only through the cursor while retaining frontmatter and code-fence state.
An isolated run of 100 TSX filetype checks reduced executable probes from 2,600
to 3; this measures tool discovery, not total editor startup or server indexing.

## Integration checks

After installing core tools, run the smoke test without automatic downloads:

```sh
KURO_OFFLINE=1 nvim --headless "+lua dofile(vim.fn.stdpath('config') .. '/tests/smoke.lua')"
```

Search, native help tags, layout changes and unsaved-buffer preservation have a
separate integration check using temporary repositories:

```sh
KURO_OFFLINE=1 XDG_STATE_HOME=/tmp/kuro-navigation-check/state \
  nvim --headless "+lua dofile(vim.fn.stdpath('config') .. '/tests/navigation.lua')"
```

The notes/theme integration checks create their own temporary vault and never
write to your real notes. Use temporary state/cache directories so the theme
persistence check also stays isolated:

```sh
KURO_OFFLINE=1 XDG_STATE_HOME=/tmp/kuro-notes-check/state XDG_CACHE_HOME=/tmp/kuro-notes-check/cache \
  nvim --headless "+lua dofile(vim.fn.stdpath('config') .. '/tests/notes.lua')"
```

These checks cover the Obsidian LSP, wiki-link navigation, real daily/new note
creation, task cycling and agenda filtering, actual Markdown decorations, all
dark/light themes, and selection persistence. Markdown features and theme
plugins should already be installed via `:Lazy`.

The interactive theme-browser regression checks use real picker rendering,
mouse events, Escape, preview rollback, and confirmation:

```sh
KURO_OFFLINE=1 XDG_STATE_HOME=/tmp/kuro-theme-check/state XDG_CACHE_HOME=/tmp/kuro-theme-check/cache \
  nvim --headless "+lua dofile(vim.fn.stdpath('config') .. '/tests/themes.lua')"
```

Calendar/date arithmetic, journal creation, and the new dashboard actions can be
checked with the following command. This opens Neovim interactively so Lazy's
plugin-manager window is tested too; note writes use a temporary vault.

```sh
KURO_OFFLINE=1 XDG_STATE_HOME=/tmp/kuro-calendar-check/state XDG_CACHE_HOME=/tmp/kuro-calendar-check/cache \
  nvim "+lua dofile(vim.fn.stdpath('config') .. '/tests/calendar.lua')"
```

It exercises real JS/TS/TSX/JSX, Astro, C++ and Lua LSP clients, TypeScript error
reporting and completion, parsers, Prettier output, Oil file creation/renaming, Harpoon jumps,
debug configuration and the bigfile guard. Fixtures are temporary. For complete
test isolation, point XDG_DATA_HOME / XDG_STATE_HOME / XDG_CACHE_HOME at a temporary
tree and symlink its `nvim/lazy`, `nvim/mason`, and `nvim/site` to the installed tools.
Go / Rust and actual debug sessions additionally require their runtimes and a project.

The main shortcuts follow your
[nvim v1](https://github.com/meharwanfr/dotfiles/tree/v1/nvim) and
[nvim_old v1](https://github.com/meharwanfr/dotfiles/tree/v1/nvim_old) references.
Current APIs were checked against upstream
[Neovim LSP](https://github.com/neovim/nvim-lspconfig),
[Treesitter](https://github.com/nvim-treesitter/nvim-treesitter),
[Oil](https://github.com/stevearc/oil.nvim),
[NvimTree](https://github.com/nvim-tree/nvim-tree.lua), and
[Harpoon 2](https://github.com/ThePrimeagen/harpoon/tree/harpoon2).
