# The patch archive the client has to mount

**The fact.** Stock NGE data is not enough. SWG Source's `swgsource_3.0.tre` has to
be on the search list at a higher priority than the stock TOCs. The client does not
stop in a non-debug build when that file is missing. The 64-bit patch writes a
`NOT FOUND` line instead.

**Source.**

- [SWG-Source/client-assets](https://github.com/SWG-Source/client-assets) `client.cfg`
  line 6, in the `[SharedFile]` section: `searchTree_00_8=swgsource_3.0.tre`. The
  public blob of that file is `8996744a76a03d7a9bd9f98705e8d531acc868f8`.
- The same repository's `swgsource_3.0.tre` is git blob
  `00a72751e5e09d8b2cccd51a539d0dfa6fb56649`, **35,058,020 bytes** (the public
  contents API reports that size). SHA-256 of that blob's bytes:
  `ed168043d2cfa32f350c1e03b8bc2caad731f72cf3dd2df0b0035d667473e2ce`. Hashed for
  this skill; the git blob matches the public file, so the hash is the public
  file's.
- The stock TOC names are in the patch, in a comment and a loop over
  `sku0_client.toc`, `sku1_client.toc`, `sku2_client.toc`, `sku3_client.toc`: "the
  stock files, highest TOC wins (sku3 over sku0, as the client's searchTOC
  priorities)" (patch lines 2097-2099 of
  `client/0001-SWG-2.0-64-bit-client.patch` in
  [edgewoodnm/SWG-2.0-64-bit-Source](https://github.com/edgewoodnm/SWG-2.0-64-bit-Source)).
  The files themselves come from the reader's own legal copy of the game. The
  64-bit README, lines 90-91, says the same about the game files.
- Priority order is
  [SWG-Source/client-tools](https://github.com/SWG-Source/client-tools)
  `src/engine/shared/library/sharedFile/src/shared/TreeFile.cpp` at commit
  `949451032` (blob `09acf38429ae6db9394399ca129ed9905e0a0fb4`; the file is unchanged
  on the default branch after that commit). `TreeFile::install` reads
  `maxSearchPriority` with default 20 (line 102) and loops `priority` from 0
  through that maximum (line 118). For each priority it reads `searchPath`,
  `searchTree` and `searchTOC`, with a sku infix when sku bits are set (lines
  132-147): `sprintf(buffer, "searchTree%s%d", skuText, priority)` and the same
  shape for `searchTOC`. `skuText` is `_%02d_` when `skuBits` is non-zero (lines
  137-140), so sku 0 priority 8 is the key `searchTree_00_8`.
- `TreeFile::searchNodePriorityOrder` (line 285) returns
  `a->getPriority() > b->getPriority()`. `TreeFile::addSearchNode` (lines 291-304)
  says "The node list is prioritized from highest to lowest priority" and inserts
  with that order (line 304). A higher number is searched first.
- `SwgClient` sets the sku bits in `ClientMain.cpp` (lines 224-235 at the same
  commit; the patch does not touch this file). `ClientGameFeature::Base` sets
  `skuBits |= BINARY1(0001)`. `BINARY1(0001)` is `0x1`
  (`src/engine/shared/library/sharedFoundation/src/shared/Binary.h`, lines 18 and
  38-40). With that bit set, the `_00_` keys are the ones read. With every sku bit
  clear, `skuText` stays empty and the keys are `searchTree8` and `searchTOC0`.
- The patch inserts lines above these functions, so in the patched file the same
  statements sit later: `maxSearchPriority` at line 127, `searchNodePriorityOrder`
  at line 320, `addSearchNode` at line 334, `addSearchTree` at line 398. Those
  numbers follow from the hunks (22 lines added at the includes, 3 at
  `TreeFile::install`, 10 after the search-cache setup, 3 in `addSearchPath`) and
  were read back in a tree this patch had been applied to.
- A missing tree, patched `TreeFile::addSearchTree` (the hunk at patch lines
  54960-54979): when `FileStreamer::exists` is false, the x64 build writes
  `searchTree %2d NOT FOUND  %s` through `TreeFileX64Log::write` to
  `SwgClient_x64_files.log` (the log is opened next to the process, patch lines
  54898-54915). It then does not add the node. In a non-debug build `DEBUG_FATAL`
  is empty (`src/engine/shared/library/sharedFoundation/src/shared/Fatal.h`, lines
  37-40, at the same client-tools commit) and the `#else` calls `WARNING`, which
  calls `Warning` and does not call `Fatal` (Fatal.h line 43). The same shape is
  used for a missing TOC (patch lines 54981-54999).
- Hoth is optional. The 64-bit README, lines 91-95:
  `content/client/hoth_planet.tre` with `searchTree_00_20=hoth_planet.tre`. Priority
  20 is the default maximum, so the key is inside the loop. Use it only on a server
  that has the matching server modules. The README presents it as content for that
  package's server features.

**What it means.**

- Copy `swgsource_3.0.tre` from SWG-Source/client-assets. Check the size and the
  SHA-256 before you point a config at it.
- Put a `searchTree_00_8` line (priority 8) above the stock `searchTOC` lines
  (priorities 3, 2, 1 and 0) in the source folder's `client.cfg` before packaging,
  or in the packaged `client.cfg` after it. Packaging rewrites relative paths to
  absolute paths; it does not invent this line. See
  [the build keeps going](the-build-keeps-going.md).
- A config whose sku bits are all clear will not see `searchTree_00_8`. Use the
  legacy names only in that case.
- Do not treat a client that starts as proof the archive is mounted. Check the
  file and the `searchTree` line first. If a client is started anyway, the line to
  read is `searchTree <priority> NOT FOUND` in `SwgClient_x64_files.log`.
- A login that still succeeds without the archive, and NPCs that play their run
  animation the whole time, are reports of a missing archive. They were not
  re-checked for this skill: *unverified*.
