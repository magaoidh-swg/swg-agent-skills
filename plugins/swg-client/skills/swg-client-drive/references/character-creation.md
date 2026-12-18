# Auto-login, and reaching character creation safely

The SWG client can log in and enter the world by itself. The keys are in the `[ClientGame]`
section of the client's settings (a `.cfg` file the client loads, such as `user.cfg` or the one
your launcher writes): `loginClientID` and `loginClientPassword` (the account),
`autoConnectToLoginServer`, `autoConnectToCentralServer`, `centralServerName` (the galaxy),
`autoConnectToGameServer`, and `avatarName` (the character).

The client's source is not in a public repository (SWG-Source/src holds the servers and shared
libraries, not the game client), so the client function names below cannot be checked by a
reader: they are *unverified* in code. What each bullet says the client does was seen in game.

## The trap: a new character with a random name

When the account reaches **character creation** while `autoConnectToGameServer` and
`autoConnectToCentralServer` are on, the creation page does not wait for a person: it finishes
creation at once (reported to be `SwgCuiAvatarCreation::autoConnectOk` and the automatic path of
`SwgCuiAvatarCreationHelper`, *unverified*). The name it uses is `avatarName`; if `avatarName` is empty, it
asks the server for a **random name** and creates a human male with it.

So:

- **Removing `avatarName` while auto-connect stays on does not stop at character selection.**
  It creates a new character with a random name on the account. Seen with a 64-bit 2.0 client
  on an SWG-Source server.
- An `avatarName` that names no character on the account creates a character with that name.
- With no character on the account and auto-connect on, the same happens on the first start.

What to do instead:

- **To stop at character selection** (to see the list, or reach creation by hand): set
  `autoConnectToGameServer=false`. Leave `avatarName` as it is.
- **To reach character creation safely:** turn `autoConnectToGameServer` off first, start the
  client, then press the create button and drive the screens with clicks and screenshots. Put
  the setting back afterwards.
- A character made by mistake: delete it from character selection, or ask the server's team to.

## Other client settings that bite

- **The login server address is read at its first occurrence.** The 2.0 client's login screen
  reads `loginServerAddress0` with index 0 of `ConfigFile::getKeyString` (*unverified* in code),
  so the first value in the loaded files wins, unlike most keys where the last one wins. The
  shared `ConfigFile` it uses is public: without an index `getKeyString` returns the last value
  (SWG-Source/src `engine/shared/library/sharedFoundation/src/shared/ConfigFile.cpp:936`), with
  index 0 the first (`ConfigFile::Key::getAsString`, lines 1207-1218). Change it where it
  first appears; a later include does not override it. Seen: a client that kept dialling an old
  address.
- **A client that reaches the login screen logs in again** when auto-connect is on. That is why
  `swg-logout.ps1` closes the client the moment the server records the logout.
