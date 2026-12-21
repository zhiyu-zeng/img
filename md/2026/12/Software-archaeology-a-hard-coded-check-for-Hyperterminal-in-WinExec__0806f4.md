---
title: "Software archaeology: a hard-coded check for Hyperterminal in WinExec??"
source: http://joxeankoret.com/posts/the-winexec-hyperterminal-mystery/
source_host: joxeankoret.com
clip_date: 2026-12-21T10:47:50+08:00
trace_id: 370d153a-ed21-44e2-a21a-e49094fcc6c2
content_hash: 45543963cc02055f3249f3e4ca626c1e07e98e0f3fbb913acf68ef45f3c31f15
status: synced
tags: []
series: null
feed_source: Joxean Koret·逆向/软件考古
ai_summary: null
ai_summary_style: null
images_status:
  total: 9
  succeeded: 9
  failed_urls: []
notion_page_id: 43d75244-d011-818a-8495-eaef243b5753
ioc: null
---

Following my previous blog entry about [a twain_32.dll check in LoadLibraryA](http://joxeankoret.com/posts/the-kernel32-twain32-mystery) I remembered yet another one that I found at some point like 20 years ago in the Windows API kernel32.dll’s `WinExec()` up to Windows Vista. Take a look to this:

```cpp
UINT __stdcall WinExec(LPCSTR lpCmdLine, UINT uCmdShow)
{
  // [COLLAPSED LOCAL DECLARATIONS. PRESS NUMPAD "+" TO EXPAND]

  err = 0;
  if ( (uCmdShow & 0x80000000) == 0 )
  {
    dwCreationFlags = 0;
RETRY:
    while ( 1 )
    {
      memset(dest: &si, c: 0, count: sizeof(si));
      si.dwFlags = 1;
      si.wShowWindow = uCmdShow;
      si.cb = 4 * (dwCreationFlags != 0) + 68;
      if ( CreateProcessInternalA(
             token: nullptr,
             app_name: nullptr,
             cmd_line: (char *)lpCmdLine,
             process_attr: nullptr,
             thread_attr: nullptr,
             inherit: false,
             flags: dwCreationFlags,
             env: nullptr,
             cur_dir: nullptr,
             startup_info: &si,
             info: &Handle,
             new_token: nullptr) )
      {
        break;
      }
      if ( CompareStringA(
             Locale: 0x7Fu,
             dwCmpFlags: 1u,
             lpString1: lpCmdLine,
             cchCount1: -1,
             lpString2: "hypertrm.exe\"",
             cchCount2: -1) != 2 )
      {
        ErrorCode = GetLastError() - ERROR_FILE_NOT_FOUND;
        if ( ErrorCode != 0 )
        {
          if ( --ErrorCode != 0 )
          {
            if ( ErrorCode == 190 )
              err = ERROR_BAD_FORMAT;
          }
          else
          {
            err = ERROR_PATH_NOT_FOUND;
          }
        }
        else
        {
          err = ERROR_FILE_NOT_FOUND;
        }
        goto EXIT_LABEL;
      }
      lpCmdLine = "hypertrm.exe";
    }
    if ( UserWaitForInputIdleRoutine != nullptr )
      UserWaitForInputIdleRoutine(a1: Handle.hProcess, a2: 30000u);
    NtClose(Handle: Handle.hProcess);
    NtClose(Handle: Handle.hThread);
    err = ERROR_LOCK_VIOLATION;
  }
  else
  {
    Size = 32;
    result = InitializeProcThreadAttributeList(&lpAttributeList, dwAttributeCount: 1u, dwFlags: 0, lpSize: &Size);
    if ( result == 0 )
      return result;
    dwCreationFlags = EXTENDED_STARTUPINFO_PRESENT;
    Value = 1;
    if ( UpdateProcThreadAttribute(
           &lpAttributeList,
           dwFlags: 0,
           Attribute: PROC_THREAD_ATTRIBUTE_EXTENDED_FLAGS,
           lpValue: &Value,
           cbSize: 4u,
           lpPreviousValue: nullptr,
           lpReturnSize: nullptr) )
    {
      p_lpAttributeList = &lpAttributeList;
      goto RETRY;
    }
  }
EXIT_LABEL:
  if ( (dwCreationFlags & EXTENDED_STARTUPINFO_PRESENT) != 0 )
    UTUnRegister(hModule: (HMODULE)&lpAttributeList);
  return err;
}
```

In this function there is at least one very obvious workaround: the check for `hypertrm.exe\"` that, if matched, changes the command to just `hypertrm.exe`. There is one more non obvious workaround that I found along the process, but I will get back to it later. For now, let’s take a look to see when and maybe also get the why of this workaround:

```sql
$ LANG=C grep hypertrm.exe -r win*
grep: win2k-5.0.2195.6688/kernel32.dll: binary file matches
grep: winvista-6.0.6001.18631/kernel32/kernel32.dll: binary file matches
grep: winxp-5.1.2600.0/kernel32.dll: binary file matches
```

From my corpus of old Kernel32 and KernelBase DLLs, it seems that the workaround existed for a time between Windows 2000, Windows XP, up to Windows Vista. The Wikipedia entry says that [Hyperterminal](https://en.wikipedia.org/wiki/HyperACCESS) was not distributed anymore starting with Windows Vista, but they forgot to remove the workaround related to that bug until the next major OS release. Anyway, why that workaround? Binaries cannot tell the why, but one can check Windows source code leaks and, if lucky, can get some comment explaining it, like in this case:

```cpp
UINT WINAPI WinExec(LPCSTR lpCmdLine, UINT uCmdShow)
/*++
(...stripped out...)
--*/
{
    STARTUPINFOA StartupInfo;
    PROCESS_INFORMATION ProcessInformation;
    BOOL CreateProcessStatus;
    DWORD ErrorCode;

retry:
    RtlZeroMemory(&StartupInfo,sizeof(StartupInfo));
    StartupInfo.cb = sizeof(StartupInfo);
    StartupInfo.dwFlags = STARTF_USESHOWWINDOW;
    StartupInfo.wShowWindow = (WORD)uCmdShow;
    CreateProcessStatus = CreateProcess(NULL, (LPSTR)lpCmdLine, NULL, NULL, FALSE, 0, NULL, NULL, &StartupInfo, &ProcessInformation);
    if ( CreateProcessStatus ) {
        // Wait for the started process to go idle. If it doesn't go idle in 10 seconds, return anyway.
        if (UserWaitForInputIdleRoutine != NULL)
            (*UserWaitForInputIdleRoutine)(ProcessInformation.hProcess, DEFAULT_WAIT_FOR_INPUT_IDLE_TIMEOUT);
        NtClose(ProcessInformation.hProcess);
        NtClose(ProcessInformation.hThread);
        return 33;
    } else {// If CreateProcess failed, then look at GetLastError to determine appropriate return code.
        // Take a closer look at CreateProcess errors. For instance, Claris Works 5.0 launches hyperterm.exe as hyperterm.exe"<null> the trailing " is causing problems so nuke it and then retry.
        if ( !lstrcmpiA(lpCmdLine,"hypertrm.exe\"") ) {
            lpCmdLine = "hypertrm.exe";
            goto retry;
        }

        ErrorCode = GetLastError();
        switch ( ErrorCode )
        {
        case ERROR_FILE_NOT_FOUND:
            return 2;
        case ERROR_PATH_NOT_FOUND:
            return 3;
        case ERROR_BAD_EXE_FORMAT:
            return 11;
        default:
            return 0;
        }
    }
}
```

So, it was a workaround for Claris Works 5.0 launching `hyperterm.exe\"` instead of `hypertrm.exe`. Cool, end of the history? Nein, time to find the original bug in Claris Works 5.0. But first, a bit of history…

## Claris Works… And Apple Works or Microsoft Works

The history of these software is a bit complex. If you aren’t interested in the history of this tool and other office suites, skip until the next section. Now, Claris Works was an office suite with word processor, spreadsheet, database, graphics editor, and presentations tool, that was sold until 1998. Then, in that year after version 5.0.2, Claris Works was purchased by Apple and re-branded as “Apple Works”, but it wasn’t related to the Apple II Apple Works product, which is actually a different software, and Apple simply re-used the name to gain brand recognition. Actually, some of the developers of Apple II Apple Works developed a Mac office product that was bought by Microsoft and would later on became Microsoft Works, to compete with Lotus Jazz. Also, Microsoft Works has nothing to do with Microsoft Office, and during some time they even competed against each other somehow. Easy.

Claris Works, which became Apple Works, as well as Microsoft works were all of them discontinued in 2007.

![Claris Works 5.0](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/466f83974d283d98.png)  
Claris Works 5.0

![Apple Works 2.0](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/ae9a7f73993439ee.png)  
Apple Works 2.0

![Microsoft Works for Windows 95 Version 4.0](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fbb1a77588df709b.png)  
Microsoft Works for Windows 95 Version 4.0

## The Claris Works “Bug”

According to the comment found in WinExec from some Windows source code leak:

```cpp
} else {// If CreateProcess failed, then look at GetLastError to determine appropriate return code.
    // Take a closer look at CreateProcess errors. For instance, Claris Works 5.0 launches hyperterm.exe as hyperterm.exe"<null> the trailing " is causing problems so nuke it and then retry.
    if ( !lstrcmpiA(lpCmdLine,"hypertrm.exe\"") ) {
        lpCmdLine = "hypertrm.exe";
        goto retry;
    }
```

…supposedly, Claris Works 5.0 launched wrongly Hyperterminal by appending a single ‘"’ character at the end. Well, time to download a copy of Claris Works 5.0 and reverse engineer it to find the bug. Fortunately, there are various copies available out there, like in [WinWorld](https://winworldpc.com/product/clarisworks/5x) and in [Web Archive](https://archive.org/details/claris-works-5.0-v-1-for-windows-us-english-1997-32bit).

After downloading “ClarisWorks 5.0v1 for Mac (Aug 1997) \[US English\] (SIT).7z” from WinWorld, I just unpacked it but then there were various.cab files. These files were not regular [Microsoft Cabinet](https://en.wikipedia.org/wiki/Cabinet_%28file_format%29) files but, rather, Install Shield compressed installer files:

```
$ file CWOffice/data1.cab 
CWOffice/data1.cab: InstallShield setup header, version 0x1005100, descriptor size 0x3063
```

I simply used [unshield](https://github.com/twogood/unshield) to unpack the CAB files and started grepping for “hypertrm.exe”:

```haskell
$ grep hypertrm.exe -r *
$ grep -a "h.y.p.e.r.t.r.m...e.x.e." -r * # little trick to search for unicode stuff
CWOffice/cabs/Program_Executable_Files/ClarisWorks.exe:CLHYPH.DLL
                                                                 CLRSCT32.DLLWMF.F32CHXUser Directory
                                                                                                     PrintBanding1No Assistants available in this type of document.	Untitled 9The file selected is not a ClarisWorks database document.&\Program Files\Windows NT\hypertrm.exe3Mail connection failed or was canceled by the user.Press F1 for help.LibPath5\Program Files\Accessories\HyperTerminal\Hypertrm.exe!\Program Files\Claris Corp\ClariModifiedRECPLAYClarisWorks 5 DocumentClarisWorks.Document.5ClarisWorks 5 StationeryClarisWorks.Stationery.5rThe communications program could not be found or started.  Make sure it is correct in Preferences - Communication.	StartTimecwcColor Files (*.cwc)cwpPattern Files (*.cwp)cwtTexture Files (*.cwt)cwgGradient Files (*.cwg)stlStyle Files (*.stl)cwlLibrary Files (*.cwl)cwkClarisWorks Files (*.cwk)exeProgram Files (*.exe)8bfAdobe Plug-Ins (*.8bf)movQuickTime Movies (*.mov)ClarisWorks OLE Error%This OLE link is no longer available.0V0s0�0�0�1�1
```

It turns out the string is in the binary in UTF-16 format. Fine, let’s open it in IDA to find the data references to that string and how is it launched… For this case we will have to check “Load Resources” in the loading dialogue, as the interesting strings are in the `.rsrc` section which isn’t loaded by default in IDA.

![IDA load a new file dialogue with “Load resources” checked](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b4bd6b43f36aa336.png)

Unfortunately, IDA doesn’t automatically parse resource sections, so we won’t be able to find data references to the strings:

![The UTF-16 strings found inside the binary](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/1087b02e1d3b5123.png) List of matching UTF-16 strings

```nasm
.rsrc:006F0C3E                 dw 26h
.rsrc:006F0C40 aProgramFilesWi:
.rsrc:006F0C40                 text "UTF-16LE", '\Program Files\Windows NT\hypertrm.exe'
.rsrc:006F0C8C                 dw 33h
.rsrc:006F0C8E aMailConnection:
.rsrc:006F0C8E                 text "UTF-16LE", 'Mail connection failed or was canceled by the user.'
.rsrc:006F0CF4                 dw 12h
.rsrc:006F0CF6 aPressF1ForHelp:
.rsrc:006F0CF6                 text "UTF-16LE", 'Press F1 for help.'
.rsrc:006F0D1A                 dw 7
.rsrc:006F0D1C aLibpath:
.rsrc:006F0D1C                 text "UTF-16LE", 'LibPath'
.rsrc:006F0D2A                 dw 35h
.rsrc:006F0D2C aProgramFilesAc:
.rsrc:006F0D2C                 text "UTF-16LE", '\Program Files\Accessories\HyperTerminal\Hypertrm.e'
.rsrc:006F0D92                 text "UTF-16LE", 'xe'
.rsrc:006F0D96                 dw 21h
.rsrc:006F0D98 aProgramFilesCl:
.rsrc:006F0D98                 text "UTF-16LE", '\Program Files\Claris Corp\Claris'
.rsrc:006F0DDA                 dw 8
(...)
```

After fixing a bit here and there the strings manually, as we can see, they are there but we cannot know where are them used. Resource strings in MSVC binaries are loaded with `LoadStringA` / `LoadStringW` functions and I know for a fact that I should be looking at some function somewhere calling `WinExec()`, as this is what I finally wanted: find the bug doing `WinExec("hypertrm.exe\"")`. So, let’s see code references to this API:

![Xrefs to WinExec](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/075f53d371f82d56.png)

There are only 2 of them so I can quickly check them. Candidate one:

```cpp
UINT __usercall sub_474440@<eax>(int a1@<ebp>)
{
  UINT result; // eax
  int v2; // eax
  HWND v3; // eax
  HWND ActiveWindow; // eax
  char v5[256]; // [esp-410h] [ebp-410h] BYREF
  CHAR v6[256]; // [esp-310h] [ebp-310h] BYREF
  int v7; // [esp-210h] [ebp-210h]
  int v8; // [esp-20Ch] [ebp-20Ch]
  CHAR v9[256]; // [esp-208h] [ebp-208h] BYREF
  _DWORD v10[66]; // [esp-108h] [ebp-108h] BYREF

  unknown_libname_23();
  v10[65] = a1;
  v7 = sub_618BE0(nBufferLength: 0xFFu, lpBuffer: v9);
  sub_6225A0(lpString2: &byte_692FB0, Drive: v6, Dir: v5, lpString1: (LPSTR)v10, a5: nullptr);
  lstrcatA(lpString1: v6, lpString2: v5);
  v8 = sub_618C20(lpPathName: v6);
  if ( (unsigned __int8)sub_617B90() != 0 )
    result = sub_61D310(a1: v10, a2: 5);
  else
    result = WinExec(lpCmdLine: (LPCSTR)v10, uCmdShow: 5u);
  v10[64] = result;
  if ( result >= 0x20 )
  {
    if ( v7 != 0 )
      return sub_618C20(lpPathName: v9);
  }
  else
  {
    v2 = sub_61F070();
    v3 = (HWND)ASI_GethWnd(a1: v2);
    InvalidateRect(hWnd: v3, lpRect: nullptr, bErase: false);
    LoadStringA(hInstance: hInstance, uID: 0x104Eu, lpBuffer: (LPSTR)v10, cchBufferMax: 255);
    LoadStringA(hInstance: hInstance, uID: 0x1057u, lpBuffer: v5, cchBufferMax: 255);
    sub_4D1C80(a1: 0);
    ActiveWindow = GetActiveWindow();
    MessageBoxA(hWnd: ActiveWindow, lpText: (LPCSTR)v10, lpCaption: v5, uType: 0x10u);
    return sub_4D1D20();
  }
  return result;
}
```

And candidate two:

```cpp
bool __stdcall sub_54BEA0(void *a1, int a2)
{
  UINT v3; // [esp-8h] [ebp-8h]

  unknown_libname_23();
  sub_6132A0(a1);
  if ( (unsigned __int8)sub_617B90() != 0 )
    v3 = sub_61D310(a1, a2: 5);
  else
    v3 = WinExec(lpCmdLine: (LPCSTR)a1, uCmdShow: 5u);
  c2pstr(lpString: (LPCSTR)a1);
  return v3 != 0;
}
```

In `sub_54BEA0` there isn’t any call to `LoadStringA`, so my educated guess is that `sub_474440` is the correct target here: it has both `WinExec` and `LoadStringA`. But there is no `LoadStringA` call before `WinExec`?? Perhaps in some sub_XXX previous function, like `sub_6225A0` which receives an `LPSTR` argument that is actually the lpCmdLine for `WinExec`? After some checking it turns out that more information is needed, like, knowing exactly where these 2 specific strings are `LoadStringA` -ed. While vanilla IDA doesn’t parse string resources in the `.rsrc` section of a MSVC compiled binary we can still get that information, for example, using [LIEF](https://lief.re/). I will run the following trivial IDA Python script that will simply print out the ID and the string:

```python
import lief

def main():
    pe_path = get_input_file_path()
    binary = lief.PE.parse(pe_path)
    if binary is None:
        print(f"Error parsing PE file: {pe_path}")
        return

    manager = binary.resources_manager
    if manager is None or not manager.has_string_table:
        print("No RT_STRING resources found.")
        return

    for entry in manager.string_table:
        if entry.string.lower().find("hypertrm") > -1:
            print(hex(entry.id), entry.string)

if __name__ == "__main__":
    main()
```

After running this script in IDA we will get the following RT_STRINGs:

```
0x1041 \Program Files\Windows NT\hypertrm.exe
0x1045 \Program Files\Accessories\HyperTerminal\Hypertrm.exe
```

Cool, so let’s search for where these are passed to `LoadStringA`:

![Occurrences of push 1041h and 1045h RT\_STRING](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/4be5cdb20d45825e.png) Occurrences of `push 1041h` and `push 1045h`

Only 2 functions, easy to manually check, and after some quick checks I noticed the following code patterns:

```cpp
int __usercall sub_523530@<eax>(int a1@<ebp>)
{
// (...stripped code for brevity...)
  if ( str_windows_directory[0] == 0 )
  {
    if ( (unsigned __int8)sub_617BC0() != 0 )
    {
      if ( (unsigned __int8)sub_617BE0() != 0 )
      {
        // Is this probably using GetWindowsDirectoryA() to... get the drive?
        // Like "C:\windows\" then replacing with "C:\hyperterm_path"?
        GetWindowsDirectoryA(lpBuffer: str_windows_directory, uSize: 0xFFu);
        LoadStringA(hInstance: hInstance, uID: 0x1045u, lpBuffer: &str_windows_directory[2], cchBufferMax: 253);
      }
      else
      {
        GetWindowsDirectoryA(lpBuffer: str_windows_directory, uSize: 0xFFu);
        LoadStringA(hInstance: hInstance, uID: 0x1041u, lpBuffer: &str_windows_directory[2], cchBufferMax: 253);
      }
    }
    else
    {
      LoadStringA(hInstance: hInstance, uID: 0x1021u, lpBuffer: str_windows_directory, cchBufferMax: 255);
    }
    sub_41DC00(a1: v5, a2: v3, a3: str_windows_directory, a4: hInstance);
  }
  LoadStringA(hInstance: hInstance, uID: 0x1052u, lpBuffer: v3, cchBufferMax: 127);

// (...more stripped code...)
```

First, it fills a global variable in `.data` with the Windows directory, and then it does `LoadStringA(OUR_RT_STRING)` for both possible resources. It looks like an odd way of getting the drive and then appending the Hyperterminal path, but I am doing software archaeology of a bug that I guess was so ugly that forced Microsoft to hard-code a patch in the Operating System… In any case, now that I have the proper global variable used with the type (CHAR) and size changed to what I saw in the call to `GetWindowsDirectoryA()` (0xFF) I can get back to where `WinExec()` is called and… voilà!

```cpp
UINT __usercall sub_474440@<eax>(int a1@<ebp>)
{
// ...stripped for brevity...
  unknown_libname_23();
  *(_DWORD *)&lpCmdLine[260] = a1;
  v7 = sub_618BE0(nBufferLength: 0xFFu, lpBuffer: v9);
  sub_6225A0(lpString2: str_windows_directory, Drive: v6, Dir: v5, lpString1: lpCmdLine, a5: nullptr);
  lstrcatA(lpString1: v6, lpString2: v5);
  v8 = sub_618C20(lpPathName: v6);
  if ( sub_617B90() != 0 )
    result = sub_61D310(a1: lpCmdLine, a2: 5);
  else
    result = WinExec(lpCmdLine, uCmdShow: SW_SHOW);
  *(_DWORD *)&lpCmdLine[256] = result;
// ...stripped for brevity...
  return result;
}
```

My global variable `str_windows_directory`, somehow, is used to build `lpCmdLine` which eventually is used to `WinExec()` it. And after some checking here and there cleaning things, I got to this:

```cpp
UINT __usercall launch_hyperterminal@<eax>(int a1@<ebp>)
{
  // ...stripped for brevity...
  *(_DWORD *)&lpCmdLine[260] = a1;
  current_directory = cw_get_current_directory(nBufferLength: 0xFFu, lpBuffer: current_dir);
  build_cmdline(
    lpHyperTermPath: str_hypertrm_exe_with_drive,
    Drive: drive,
    Dir: dir,
    lpString1: lpCmdLine,
    out_string: nullptr);
  lstrcatA(lpString1: drive, lpString2: dir);
  v8 = sub_618C20(lpPathName: drive);
  if ( sub_617B90() != 0 )
    result = sub_61D310(a1: lpCmdLine, a2: 5);
  else
    result = WinExec(lpCmdLine, uCmdShow: SW_SHOW);

  // ...stripped for brevity...
  return result;
}
```

And to this:

```cpp
void __stdcall build_cmdline(LPCSTR lpHyperTermPath, LPSTR Drive, char *Dir, LPSTR file_name, LPSTR out_string)
{
  __int16 v5; // [esp+Ch] [ebp-318h]
  int v6; // [esp+10h] [ebp-314h]
  CHAR v7[260]; // [esp+14h] [ebp-310h] BYREF
  CHAR FullPath[260]; // [esp+118h] [ebp-20Ch] BYREF
  __int16 v9; // [esp+21Ch] [ebp-108h]
  CHAR file_ext[260]; // [esp+220h] [ebp-104h] BYREF

  v6 = 0;
  lstrcpyA(lpString1: FullPath, lpString2: lpHyperTermPath);
  v9 = sub_6224C0(lpString: FullPath);
  if ( v9 != 0 )
  {
    v6 = 1;
    lstrcpyA(lpString1: v7, lpString2: FullPath);
    v7[v9] = 0;
    v5 = lstrlenA(lpString: FullPath);
    memcpy_0(a1: FullPath, Src: &FullPath[v9], Size: v5 - v9);
    FullPath[v5 - v9] = 0;
  }
  _splitpath(FullPath, Drive, Dir, Filename: file_name, Ext: file_ext);
  if ( file_name != nullptr )
    lstrcatA(lpString1: file_name, lpString2: file_ext);
  if ( out_string != nullptr )
    lstrcpyA(lpString1: out_string, lpString2: file_ext);
  if ( v6 != 0 && Drive != nullptr )
    lstrcpyA(lpString1: Drive, lpString2: v7);
}
```

This is the function responsible of building the path that is later on passed to `WinExec` and… this is the culprit: passing a path like `"c:\path\hypertrm.exe"` to MSVC CRT’s `_splitpath()` function will return `.exe"` for the file extension. At long last! I have just discovered the reason for a bug in Claris Works 5.0 that is like 29 years old and, I guess, was so nasty that Microsoft had to patch it at Operating System level! But one question remains: in the RT_STRING values in the binary no entry ends with a `"` character? It turns out that before the call to `WinExec()` it reads a registry key to determine if a non default value is configured:

```cpp
// ...
  LoadStringA(hInstance: hInstance, uID: 0x1020u, lpBuffer: v3, cchBufferMax: 127);
  cw_read_registry_key(a1: v5, a2: v3, a3: byte_69379C, a4: str_hypertrm_exe_with_drive, a5: 0xFFu, a6: (int)hInstance);
  if ( str_hypertrm_exe_with_drive[0] == 0 )
  {
// ...
```

Changing the previous [script](https://pastebin.com/BsnpvRvp) to also show the RT_STRING 0x1020 we get the following string: `Terminal`. And after an exercise of digital necromancy installing Claris Works 5.0v1 with [Wine](https://www.winehq.org/), it turns out that the value for:

`HKEY_CURRENT_USER\Software\Claris Corp.\ClarisWorks for Windows\ClarisWorks 5.0\Terminal`

is… `"TERMINAL.EXE"`, with double quotes. My educated guess is that, at some point, the software auto-configured itself or detected where Hyperterminal’s EXE was in a real Windows 9X OS and auto-configured it putting the path between quotes, and due to the nature of `_splitpath()` and the fact that the program is `strcat` ing the wrong file extension… we get the culprit of that old & dead bug.

## Open questions

I still have some remaining questions. Alas, I know I won’t get an answer for any of them ever:

1.  How did the Hyperterminal.EXE path got to the registry.
2.  Why nobody decided to change the registry key’s values, however it was configured.
3.  Why Microsoft considered it so nasty that actually added a horrible hard-coded workaround in Kernel32.dll.

## Bonus

![King’s Quest](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/0a424d40509f063b.png) ![BodyWorks 5.0](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/cf0e23fb97c3a24c.png)

At the beginning of this blog post I mentioned that in `WinExec` there was 1 non obvious workaround. Now, which one is it? A call to `UTUnregister`, an API from Windows 9X that was dropped in Windows NT 3.51 & 4.0, and re-exported again, but doing nothing, in at least Windows 2000:

```nasm
.text:7C516D77 ; void __stdcall UTUnRegister(HMODULE)
.text:7C516D77                 public UTUnRegister
.text:7C516D77 UTUnRegister    proc near               ; DATA XREF: .text:7C507524↑o
.text:7C516D77                                         ; .text:off_7C537598↓o
.text:7C516D77                 retn    4
.text:7C516D77 UTUnRegister    endp
```

Taking a look to `UTUnregister` in old Windows source code leaks we get can get this information:

```cpp
VOID UTUnRegister(HMODULE hInst32)
{
    // Stub this function for King's Quest and Bodyworks 5.0 and other random Win 95 apps.
}
```

Now, do you want to reverse engineer King’s Quest or Bodyworks 5.0 to continue this unnecessary and pointless quest for software archaeology akin to doing crosswords for hackers? Or maybe do you prefer to go for a different challenge and reverse engineer Elmo’s Preschool Deluxe to see where this bug was?

```cpp
INT_PTR ReturnMem16Data(DWORD dwReserved1, DWORD dwReserved2, DWORD dwReserved3)
{
// Since there's _currently_ no other app we know that this will be useful for, we can always return "our" value.

    // Elmo's Preschool Deluxe is looking for free physical or virtual mem.  Give it a
    // Number it will be happy with.
    // Incoming params from Elmo's (in case they're needed one day):
    // dwReserved1 will be 0
    // dwReserved2 will be 1 or 2 (physical/virtual)
    // dwReserved3 will be 0
    return 0x2000;
}
```
