# Calling a script from the console

**The fact.** `game any runScript <script> <method> <text>` on the cluster's console calls
`public String <method>(String)` of the script class on a game server and prints what it returns.
Three things about it are easy to get wrong.

1. **The method gets the text after the first occurrence of the method name in the line**, not
   after the fourth word. A method whose name also occurs earlier in the line (in the script's
   name, say) gets the wrong text, and a call with nothing after the method name throws. Always
   send some text, and keep it on one line.
2. **There is no object behind the call**: [a console handler has no self](console-handler-has-no-self.md).
3. **A method the class does not have answers nothing.** Seen in game: calling a method that the
   running scripts did not have yet printed no reply at all. Silence cannot be told from a slow
   game server, a console that timed out, or a process that has just gone.

**Source.**

- 1: `src:engine/server/library/serverGame/src/shared/console/CentralCommandParserGame.cpp:61`:
  `originalMessage.substr(originalMessage.find(argv[4]) + argv[4].length() + 1)`, then line 64
  calls `GameScriptObject::callScriptConsoleHandler`.
- 3: seen in game, as above.

**What it means.**

- Encode what you send (URL-encode it, for example) so it has no line break and no surprise
  occurrence of the method name.
- Keep the reply short and on one line; read long results in pages.
- Give your console scripts a method that says what they are (a version and the list of methods,
  read from the class with reflection) and ask it first, instead of guessing from silence.
