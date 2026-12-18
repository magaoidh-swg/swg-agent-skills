# Where the 64-bit client comes from

**The fact.** The client this skill builds is
[SWG-Source/client-tools](https://github.com/SWG-Source/client-tools) at commit
`949451032`, plus one patch: Malakai's "SWG 2.0 64-bit client", published in
[edgewoodnm/SWG-2.0-64-bit-Source](https://github.com/edgewoodnm/SWG-2.0-64-bit-Source).
`master` of client-tools, with no patch, is the 32-bit client.

**Source.**

- `README.md` of edgewoodnm/SWG-2.0-64-bit-Source, section "Building the client",
  lines 62-74. The base commit is `949451032`. One path is
  `git am --keep-cr client/0001-SWG-2.0-64-bit-client.patch`. The other is the bundle
  `client/swg-2.0-64bit-client.bundle`, branch `swg2-x64`. The README says `--keep-cr`
  matters because many files use CRLF.
- That commit is `949451032647e45e42c3aaef3f41b132c8af36e3` on
  SWG-Source/client-tools. Seen on the public commit object.
- The public blobs match the tree these notes were checked against:
  `README.md` is blob `44fc3729638155aad1f5bd11adb9eaaff8dd33b6`, the patch is blob
  `98fc187eb0a22872537b9332ca74bafe4ef117a2` (11,327,996 bytes), and the bundle is
  blob `eb353224710d244b754426655132e25c6beb414b`.
- client-tools `README.md`, section "Build Instructions" (lines 4-5): the repository
  is "currently ONLY compatible with Visual Studio 2013", and the solution is
  `src/build/win32/swg.sln`. "all SWG applications are only compatible with win32."
  That README blob on the public default branch is
  `4df8f7dc78e4a852b09e4420a0958ee43914b391`. There is no `swg_x64.proj` on that
  branch: the x64 project is added by the patch (`diff --git a/src/build/win32/swg_x64.proj`,
  patch line 1791).

**What it means.** Clone client-tools, check out `949451032`, and apply the patch
with `--keep-cr`, or fetch the bundle. Building `master` produces the 32-bit client
the Visual Studio 2013 instructions describe.
