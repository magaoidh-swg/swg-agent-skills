# The game's tables have Windows line endings

**The fact.** Most of the game's datatables (`.tab`) and scripts (`.java`) end their lines with
CRLF. A few have LF, and one or two mix both. A `.tab` file is tab-separated: the first line holds
the column names, the second each column's type and default (`s[required]`, `i[0]`,
`e(NORMAL=0,ELITE=1)[NORMAL]`), and the rows follow. The build compiles each `.tab` to an `.iff`
that the server loads; the server never reads the `.tab`.

**Source.**

- `git ls-files --eol` in [SWG-Source/dsrc](https://github.com/SWG-Source/dsrc): of the `.tab`
  files, about 15,600 are CRLF in the index and about 300 LF; of the `.java` files, about 5,500
  and 200.
- Seen in tools: a search that split lines on `\n` returned every match from a CRLF file with a
  trailing `\r`, and comparisons on the last column failed.
- The build: `compile_tab` in `build.xml` of
  [SWG-Source/swg-main](https://github.com/SWG-Source/swg-main) (line 425) runs `DataTableTool`
  on every `.tab` (line 436).

**What it means.**

- Code that reads a table splits lines on `\r?\n` and trims the last column. Test it with a CRLF
  fixture.
- A change to a table or a script keeps the file's line endings. Set `core.autocrlf=false` in
  the clone, and look at the diff: a whole-file diff means the endings changed.
- A changed `.tab` needs `compile_tab` (and a new image, if the game runs in one) before the game
  sees it.
