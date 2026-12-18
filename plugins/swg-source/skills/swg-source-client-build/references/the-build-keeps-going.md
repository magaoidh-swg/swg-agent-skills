# The build keeps going after a failed project

**The fact.** `msbuild src\build\win32\swg_x64.proj /t:Build` can exit 0 when a
project failed. The files under `src\compile\x64\` are the proof the client linked.
Packaging copies those files into a new folder and rewrites `client.cfg` there. It
leaves the existing client folder unchanged.

**Source.** All of this is the patch
`client/0001-SWG-2.0-64-bit-client.patch` in
[edgewoodnm/SWG-2.0-64-bit-Source](https://github.com/edgewoodnm/SWG-2.0-64-bit-Source),
unless a line says otherwise. Patch line numbers are that file's.

**Toolchain.**

- The 64-bit README, lines 76-81, says to build with Visual Studio 2022 (v143, x64)
  from a Developer Command Prompt:
  `msbuild src\build\win32\swg_x64.proj /t:Build`. The name `vcvars64.bat` is not in
  that README or the patch. It is Visual Studio's script for the x64 prompt. *The
  filename was not read from the client repositories.*
- `FetchD3dx` (patch lines 1882-1893) downloads
  `https://www.nuget.org/api/v2/package/Microsoft.DXSDK.D3DX` when
  `deps_x64\d3dx\lib\d3dx9.lib` is absent. The comment at patch lines 1876-1877 names
  the package `Microsoft.DXSDK.D3DX`.
- `FetchDxc` (patch lines 1899-1901) downloads
  `https://github.com/microsoft/DirectXShaderCompiler/releases/download/v1.8.2505/dxc_2025_05_24.zip`
  when `deps_x64\dxc\bin\x64\dxcompiler.dll` is absent. `Build` depends on both
  targets (patch line 1903). `SwgDepsDir` is `deps_x64\` at the client-tools root
  (patch lines 1878-1880).

**Toolset.** The first `v143` is `Direct3d12.vcxproj`, patch line 2273. The same
element is on the other `Release|x64` configurations, including `SwgClient.vcxproj`
at patch line 296973. The `MSBuild` tasks (patch lines 1905-1907) pass only
`Configuration=Release;Platform=x64;BuildProjectReferences=false`. They do not set
`PlatformToolset`.

`/p:PlatformToolset=v145` was **not tried**. No build was run for this skill.
Whether that property reaches the child projects and overrides `v143`, and whether
toolset v145 then links this tree, is *unverified*.

**Exit 0.** The project comment (patch lines 1798-1801) says every project is built
even if another fails, so one run reports all errors. The three `MSBuild` tasks set
`ContinueOnError="true"` (patch lines 1905-1907).

The `ItemGroup` (patch lines 1805-1874) is 70 `Include` entries: 63 `SwgLib`, 6
`SwgDll`, 1 `SwgExe`. Two `Release|x64` configurations are `Utility`:
`sharedFoundationTypes.vcxproj` (patch line 56973) and `sharedMathArchive.vcxproj`
(patch line 58119). A report that an up-to-date rebuild exits 0 in seconds and
prints one output line for 68 of the 70 projects, and none for the two `Utility`
projects, was not re-run: *unverified*.

**Output paths.** `SwgClient.vcxproj` sets `OutDir` to
`compile\x64\$(ProjectName)\$(Configuration)\` (patch line 296995) and `OutputFile`
to `$(OutDir)$(ProjectName)_r.exe` (patch line 297044), so
`src\compile\x64\SwgClient\Release\SwgClient_r.exe`. The graphics and helper
projects:

| Patch line | What it writes |
|---|---|
| 2286, 2325 | `OutDir` `compile\x64\Direct3d12\Release\`, `OutputFile` `gl12_r.dll` |
| 31713, 31766 | `OutDir` `compile\x64\Direct3d9\Release\`, `OutputFile` `gl05_r.dll` |
| 31844, 31897 | `OutDir` `compile\x64\Direct3d9_ffp\Release\`, `OutputFile` `gl06_r.dll` |
| 31975, 32028 | `OutDir` `compile\x64\Direct3d9_vsps\Release\`, `OutputFile` `gl07_r.dll` |
| 36556, 36605 | `OutDir` `compile\x64\DllExport\Release\`, `OutputFile` `DllExport.dll` |
| 61433, 61481 | `OutDir` `compile\x64\dpvs\Release\`, `OutputFile` `dpvs.dll` |

`package_x64.ps1` looks for `gl12_r.dll` and, when it is missing, prints that native
DirectX 12 falls back to D3D9On12 (patch lines 1504-1508). It throws if
`SwgClient_r.exe`, `gl05_r.dll`, `gl06_r.dll` or `gl07_r.dll` is missing (patch
lines 1492-1501).

**Package.** The `Package` target (patch lines 1913-1921) runs `package_x64.ps1`
with `-CompileDir` `src\compile\x64`, `-DepsDir` `deps_x64`, `-SourceClient`
`$(SwgSourceClient)` and `-TargetDir` `$(SwgTestClient)`. Pass both properties.
Example: `/p:SwgSourceClient=C:\Games\SWG\stock /p:SwgTestClient=C:\Games\SWG\client-x64`.

The script header (patch lines 1461-1470) says the new folder is beside the
existing client, game data is read from the existing folder, and nothing there is
modified. It copies the binaries above, `dxcompiler.dll` and `dxil.dll` from
`deps_x64\dxc\bin\x64\` (patch lines 1509-1512), `dpvs.dll` and `DllExport.dll`
(patch lines 1514-1517), and `d3dx9_43.dll` from `deps_x64\d3dx` (patch lines
1519-1521). It also copies `d3dx9_31.dll` from the Windows 64-bit system directory
when that file is present, because "the newer d3dx9_43 compiler rejects syntax
SWG's shaders rely on" (patch lines 1523-1531).

`Write-FlatConfig` (patch lines 1563-1578) writes the new `client.cfg` in the
target folder. For the main `client.cfg` it sets `TOCTreePath` to the source folder
(patch lines 1568-1570 and 1578). `Expand-Config` (patch lines 1540-1560) turns
each relative `searchTree`, `searchPath` and `searchTOC` value into an absolute
path under the source folder and quotes it. A missing source folder throws (patch
line 1488). No `client.cfg` in the source folder is a warning (patch lines
1578-1579).

**What it means.** Save the build log. The client is built when the seven files
exist, their timestamps are new, and the log has no ` error ` line. Then package
with an existing folder whose `client.cfg` already mounts the data in
[the patch archive](the-patch-archive.md).
