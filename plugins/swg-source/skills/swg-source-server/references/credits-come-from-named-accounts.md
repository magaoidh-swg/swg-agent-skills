# Credits come from named accounts

**The fact.** The game does not create credits from nothing: a script moves them from a named
money account to a character's bank. `script/library/money.java` lists the accounts
(`customerService`, `groundQuest`, `betaTest`, …), and the game's economy log shows which account
paid. The transfer is answered later by a message, not by the call's return value.

**Source.**

- `script/base_class.java:18042`: `transferBankCreditsFromNamedAccount(String source, obj_id target,
  int amount, String successCallbackFunction, String failCallbackFunction, dictionary callbackData)`.
- `script/library/money.java:128`: `ACCT_BETA_TEST = "betaTest"`, in the list of account names.

**What it means.**

- Pay from the account that fits the use, so the economy log says what the money was for.
- Handle both callbacks: the success and the failure arrive as messages to the scripts on the
  object named in the call.
- A record of who was paid what, and why, is yours to keep: the game's log has only the account.
