# Third-party notices

Graphite Calc is a native Windows application built with Blood. These notices apply to the listed third-party components. They are **not a license grant for the original Graphite Calc source, name, logo or other project-owned material**.

## Blood 0.0.30 and its packages

Blood and its runtime/standard library are Copyright (c) 2026 Anomaly, under the MIT License.  
Source: [anomalyco/blood, v0.0.30](https://github.com/anomalyco/blood/tree/v0.0.30), commit `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`.

The native package's currently reviewed lockfile resolves its rational arithmetic, math.tex typesetting, UI, native app, motion and transitive first-party packages to that same commit. Blood's own full notice collection is reproduced conservatively rather than assuming the native linker excludes every listed work:

- [MIT license](third-party/blood-0.0.30/LICENSE)
- [Blood upstream third-party notices](third-party/blood-0.0.30/THIRD-PARTY-NOTICES.md), including math, Unicode, formatting and UI-related notices.
- [Unicode License V3](third-party/blood-0.0.30/UNICODE-LICENSE.txt).

These three files are exact text from the pinned release, also cross-checked against the official compiler archive. Inclusion of Blood's complete notices does not mean that every component (e.g. Linux Wayland or test-only corpora) is present in the Windows executable. Blood math.tex explicitly bundles no font binaries; see its [pinned README](https://github.com/anomalyco/blood/blob/v0.0.30/pkg/math/tex/README.md). The final linked binary and package lock must be reviewed before distribution; new or changed dependencies require a corresponding notice update.

## Inno Setup 6.7.4

The custom Windows installer is created using [Inno Setup](https://jrsoftware.org/) by Jordan Russell and Martijn Laan. It retains the upstream copyright and website information. [Inno Setup license](third-party/inno-setup-6.7.4/LICENSE.txt); pinned source [is-6_7_4](https://github.com/jrsoftware/issrc/tree/is-6_7_4).

The installer scripting engine uses **RemObjects Pascal Script**, available from [RemObjects](https://www.remobjects.com/ps/) and the [upstream Pascal Script repository](https://github.com/remobjects/pascalscript). See the [exact notice in Inno Setup's pinned source](third-party/inno-setup-6.7.4/PASCAL-SCRIPT-LICENSE.md). The installer uses the LZMA SDK by Igor Pavlov, whose decoder is placed in the public domain according to the [upstream source notice](https://github.com/jrsoftware/issrc/blob/is-6_7_4/Components/Lzma2/LzmaDec.c). It does not redistribute the Inno Setup development compiler.

## Inter

Graphite Calc's original branding contains outlined Inter lettering. Copyright 2020 The Inter Project Authors, [rsms/inter](https://github.com/rsms/inter). The original branding kit's [SIL Open Font License 1.1 text](third-party/inter/OFL.txt) is retained. This does not claim that the native executable redistributes an Inter font binary.

## LLVM, Windows SDK, Microsoft runtime

LLVM is used as build tooling; the compiler itself is not included in the installer. To preserve notices if LLVM compiler-rt code is linked, the conservative [compiler-rt license](third-party/llvm/COMPILER-RT-LICENSE.txt) and [credits](third-party/llvm/COMPILER-RT-CREDITS.txt) are included from LLVM 20.1.8, the compiler version documented for the reviewed Windows runner. The actual build's LLVM version and linked libraries must be checked; update notices if necessary.

The Blood Windows linker uses the Windows SDK and dynamic Microsoft C/C++ runtime import libraries. These are not open-source redistributables under Blood's MIT license. This installer does not currently ship any Microsoft Visual C++ runtime DLL or redistributable package. The actual Windows candidate PE import audit confirms VCRUNTIME140.dll. The separately installed Microsoft Visual C++ v14 Redistributable (x64; modern 2017/2019/2022-compatible runtime line) is therefore required; use the latest supported version at or above the build toolset version. Setup checks its presence but does not install it, download it, or request elevation on the user’s behalf. Distribution of Microsoft runtime binaries is subject to Microsoft's applicable licensing and verified REDIST entitlements; don't copy system DLLs or arbitrary developer-machine files.

The official prerequisite download is available from [Microsoft’s supported Visual C++ Redistributable page](https://learn.microsoft.com/en-us/cpp/windows/latest-supported-vc-redist/) ([direct x64 download](https://aka.ms/vc14/vc_redist.x64.exe)). See [Microsoft redistribution requirements](https://learn.microsoft.com/en-us/cpp/windows/redistributing-visual-cpp-files) and [determining which DLLs to redistribute](https://learn.microsoft.com/en-us/cpp/windows/determining-which-dlls-to-redistribute). A future installer that bundles an authorized Microsoft redistributable must document its exact version, source, checksum, licensing and update mechanism.

## Historical reference application

The previous HTML-based Graphite Calc reference is not part of this native Windows installer. If separately distributed, its original embedded Decimal.js, KaTeX and Inter licenses must remain intact.
