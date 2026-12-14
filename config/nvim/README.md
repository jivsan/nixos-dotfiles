# my neovim keys

leader is space. press space and wait, which-key shows what comes next. `Space f k` searches all keys.

## learn these first

| key | what it does |
|---|---|
| `Space` | wait a moment: shows what you can press next |
| `i → Esc` | type text, then go back to moving around |
| `Space f f` | open a file by typing part of its name |
| `Space f w` | find text in all files |
| `g d → Ctrl-o` | jump to where a thing is defined, then back |
| `K` | what is this? (docs for the word under the cursor) |
| `c i w` | change the word you are on |
| `u / Ctrl-r` | undo / redo |
| `g c c` | turn this line into a comment, and back |
| `] d → F4` | go to the next error, then see the fixes it offers |
| `Space w` | save |
| `Space f k` | forgot a key? search all of them |

## ai suggestions

grey text while you type, when mimir's AI is running

| key | what it does |
|---|---|
| `Tab` | take the whole grey suggestion |
| `Shift-Tab` | take only its first line |
| `Space i` | AI on / off |
| `keep typing` | ignores the suggestion |

## modes

normal = move and command, insert = type, visual = select

| key | what it does |
|---|---|
| `Esc` | back to normal mode (Ctrl-c too) |
| `i / a` | type before / after the cursor |
| `I / A` | type at the start / end of the line |
| `o / O` | new line below / above, and type |
| `v` | select characters |
| `V` | select whole lines |
| `Ctrl-v` | select a block (column) |
| `:q / :q!` | quit / quit without saving |

## move

| key | what it does |
|---|---|
| `h j k l` | left, down, up, right (arrows work too) |
| `w / b` | next / previous word |
| `0 / $` | start / end of the line |
| `5 j` | 5 lines down: the numbers on the left tell you how many |
| `g g / G` | top / bottom of the file |
| `Ctrl-d / Ctrl-u` | half a page down / up |
| `{ / }` | previous / next empty line |
| `%` | jump to the matching bracket |
| `f x` | jump to the next x on this line ( ; repeats ) |
| `Ctrl-o / Ctrl-i` | back / forward through your jumps |

## change text

verb + thing: d = delete, c = change, y = copy

| key | what it does |
|---|---|
| `d d / y y` | delete (cut) / copy the line |
| `p / P` | paste after / before |
| `c i w / d i w` | change / delete the word |
| `c i " / c i (` | change what is inside the quotes / brackets |
| `d a f / y i f` | delete a whole function / copy its inside |
| `C / D` | change / delete to the end of the line |
| `x` | delete one character |
| `.` | do the last change again |
| `> > / < <` | indent more / less |
| `J` | join with the next line |
| `J / K (selected)` | move the selected lines down / up |
| `g c (selected)` | comment the selected lines |
| `Space s` | replace this word on the line |
| `Space d` | delete without touching the clipboard (selected, or + a movement) |
| `Space p (selected)` | paste over it and keep the clipboard |
| `Space q q` | put each argument on its own line |

## files

| key | what it does |
|---|---|
| `Space f f` | find a file |
| `Space f o` | recent files |
| `Space f b` | files that are open now |
| `Space f i` | files of this Neovim config |
| `\` | file tree on the side |
| `Space c d` | plain file list of this folder |
| `Space a` | pin this file (Harpoon) |
| `Ctrl-e` | list of pinned files |
| `Ctrl-n / Ctrl-p` | next / previous pinned file |
| `Space f l` | pinned files with preview |

## in a search list

after Space f …

| key | what it does |
|---|---|
| `type` | filters the list |
| `Ctrl-j / Ctrl-k` | down / up |
| `Enter` | open |
| `Ctrl-v / Ctrl-x` | open beside / below |
| `Ctrl-q` | send everything to the quickfix list |
| `Esc Esc` | close |

## in the file tree

| key | what it does |
|---|---|
| `l / h` | open / close folder |
| `a` | new file (end with / for a folder) |
| `r` | rename |
| `d` | delete |
| `c / m` | copy / move |
| `H` | show hidden files |
| `q` | close the tree |

## find text

| key | what it does |
|---|---|
| `/ text` | find in this file, then n / N for next / previous |
| `*` | find the word under the cursor |
| `Esc` | turn the yellow marks off |
| `Space /` | find in this file, as a list |
| `Space f w` | find in all files, live |
| `Space f g` | find in all files, asks first |
| `Space f s` | find the word under the cursor in all files |
| `Space f c` | find where this file's name is used |
| `Ctrl-j / Ctrl-k` | next / previous result in the quickfix list |
| `Space c o / Space c l` | open / close the quickfix list |

## code (language server)

works in Nix, Lua, Bash, YAML, Python and C

| key | what it does |
|---|---|
| `K` | what is this? |
| `g d` | go to the definition |
| `g r` | where is this used? |
| `g i / g o` | go to the implementation / the type |
| `g D` | go to the declaration |
| `g s` | arguments of this function |
| `g O` | outline of this file |
| `] d / [ d` | next / previous error |
| `g l` | show the whole error |
| `Space f d` | all errors and warnings |
| `F2` | rename it everywhere |
| `F3` | format (Lua also formats when you save) |
| `F4` | fixes for this |
| `Space l i` | is the language server running? |

## completion menu

pops up while you type

| key | what it does |
|---|---|
| `Ctrl-n / Ctrl-p` | down / up in the menu (Tab too, when there is no grey text) |
| `Enter` | take it |
| `Ctrl-Space` | open the menu |
| `Ctrl-e` | close the menu |
| `Ctrl-f / Ctrl-u` | scroll the docs beside it |

## git

coloured marks on the left = changed since the last commit

| key | what it does |
|---|---|
| `] c / [ c` | next / previous change |
| `Space g p` | show what changed here |
| `Space g r` | undo this change |
| `Space g b` | who wrote this line |
| `Space g d` | compare the file with the last commit |
| `Space g g` | Lazygit |

## in lazygit

| key | what it does |
|---|---|
| `a` | stage everything (git add -A) |
| `Space` | stage only this file |
| `Enter` | look inside the file, stage single lines |
| `c` | commit |
| `P` | push |
| `p` | pull |
| `?` | all its keys |
| `q` | quit |

## windows and terminal

| key | what it does |
|---|---|
| `Ctrl-w v / Ctrl-w s` | split beside / below |
| `Ctrl-h / Ctrl-l` | window to the left / right |
| `Ctrl-w j / Ctrl-w k` | window below / above |
| `Ctrl-w q` | close this window |
| `Space f t` | floating terminal (Esc Esc, then the same key, hides it) |
| `Esc Esc` | leave typing mode in the terminal |

## the rest

| key | what it does |
|---|---|
| `Space f k` | search all keys |
| `Space ?` | keys that only work in this file |
| `Space f h` | search Neovim's help |
| `Space u` | undo history as a tree |
| `Space y` | copy to your computer through ssh (selected, or + a movement) |
| `Space x` | make this file executable |
| `Space m m` | run make |
| `Space d g` | write a doc comment |
| `Space c n / Space c p` | quickfix next / previous |
| `Space j / Space k` | previous / next in the location list |
| `Space c c` | format PHP |
| `Space r l` | reload the config |
| `Space Space` | run this file as config |
| `Space o a / Space o c` | org agenda / org capture |

## good to know

- the ai suggestions come from mimir only (`after/plugin/ai.lua`). if mimir doesn't answer they stay off. files with `secret`, `sops`, `.env`, `.key` or `.pem` in the name are never sent
- a language server only starts if it's installed (`modules/home/neovim.nix`). only lua formats on save, f3 formats the rest
- plugins are cloned by `lua/manage.lua` from the list in `lua/plugin-list.lua`
