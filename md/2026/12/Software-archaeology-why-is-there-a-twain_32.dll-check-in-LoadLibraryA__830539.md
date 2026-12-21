---
title: "Software archaeology: why is there a twain_32.dll check in LoadLibraryA??"
source: http://joxeankoret.com/posts/the-kernel32-twain32-mystery/
source_host: joxeankoret.com
clip_date: 2026-12-21T10:47:34+08:00
trace_id: 6856ef42-ffee-451c-b6ce-860b87f6deaf
content_hash: bf5ddec26e36afec823aeba269ca38906e3912adc94cf670a320111cbad2e8fb
status: synced
tags: []
series: null
feed_source: Joxean Koret·逆向/软件考古
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43d75244-d011-819c-aa47-cd490e0b5c9c
ioc:
  cves: []
  cwes: []
  hashes:
    - 0dd366a7d74b47585979b496ebf918ff143c4df3ca40eb37e2d2d6d36b80cbad
    - 44e5bd8b34bea21306ff540a39b1cc3f9f870c6ab0d087dd8c6aa44bdf2c8e28
    - 4977951a5b3e81859e0287860b339b0e8a1f8af4104d0e5b7d041fb5c36937c1
    - 69356a1f0956769801cb881d20bd44b0aecb9bc01c7bd218412d308471cd85f4
    - affd4d998e8526605713c9d59f505e3b1def6da9bbf036a2e0a11ca69e659e53
    - ed922bb99af6122322747e57aa5add26b7cb2573f851104e5e18e787a4e46ae4
  domains: []
  tools: []
  techniques: []
---

If you have been doing Windows reverse engineering you’ve probably noticed that there is a check in Kernel32.dll, or in KernelBase.dll since Windows 10, at the exported function `LoadLibraryA` that does this:

```cpp
HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
{
  CHAR *Heap; // rax MAPDST
  HMODULE LibraryA; // rsi

  if ( lpLibFileName == nullptr )
    return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);

  // MYSTERIOUS CHECK
  if ( _stricmp(String1: lpLibFileName, String2: "twain_32.dll") != 0 )
    return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);

  Heap = (CHAR *)RtlAllocateHeap(HeapHandle: NtCurrentPeb()->ProcessHeap, Flags: KernelBaseGlobalData, Size: 0x104u);
  if ( Heap == nullptr )
    return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);

  // MYSTERIOUS CHECK CONTINUATION
  if ( GetWindowsDirectoryW_0(lpBuffer: Heap, uSize: 0xF7u) - 1 > 0xF5
    || (strncat_s(Destination: Heap, SizeInBytes: 0x104u, Source: "\\twain_32.dll", MaxCount: 0xDu),
        (LibraryA = LoadLibraryA(lpLibFileName: Heap)) == nullptr) )
  {
    RtlFreeHeap(HeapHandle: NtCurrentPeb()->ProcessHeap, Flags: 0, P: Heap);
    return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);
  }

  RtlFreeHeap(HeapHandle: NtCurrentPeb()->ProcessHeap, Flags: 0, P: Heap);
  return LibraryA;
}
```

The previous decompilation is taken from KernelBase.dll version 10.0.19041.804 (Windows 10) (`affd4d998e8526605713c9d59f505e3b1def6da9bbf036a2e0a11ca69e659e53`). It shows a hard-coded check for the library “twain_32.dll”: if a program calls `LoadLibraryA("twain_32.dll")`, then the path is forced to be `%WINDIR%\twain_32.dll`. Why? It is clear that this is some short of workaround for some problem they had at Microsoft and decided it was better to solve it with a hard-coded check in `LoadLibraryA`.

Now, I have been seeing this check since almost 2 decades ago (this hard-coded thing is older than my 14 years old son) and always wanted to take a brief look to it but never did. I recently started my holidays so, what do? YES, MORE WORK^WRESEARCH! I started searching and downloading multiple old Kernel32.dll and KernelBase.dll DLLs for Windows versions ranging from 95 to 11, first to try to determine when was that workaround added. Let’s start a little software archaeology museum of `LoadLibraryA` with Windows 95 & 98 versions:

## Windows 95

Kernel32.dll, version 4.0.0.950.  
SHA256 `4977951a5b3e81859e0287860b339b0e8a1f8af4104d0e5b7d041fb5c36937c1`.

```nasm
_FREQASM:BFF77433 ; HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
_FREQASM:BFF77433                 public LoadLibraryA
_FREQASM:BFF77433 LoadLibraryA    proc near
_FREQASM:BFF77433
_FREQASM:BFF77433 lpLibFileName   = dword ptr  4
_FREQASM:BFF77433
_FREQASM:BFF77433                 push    edi
_FREQASM:BFF77434                 push    21h ; '!'
_FREQASM:BFF77436                 sub     edx, edx
_FREQASM:BFF77438                 push    offset err_handler_BFF9DF7F
_FREQASM:BFF7743D                 push    dword ptr fs:[edx]
_FREQASM:BFF77440                 mov     fs:[edx], esp
_FREQASM:BFF77443                 mov     edi, [esp+10h+lpLibFileName]
_FREQASM:BFF77447                 sub     eax, eax
_FREQASM:BFF77449                 lea     ecx, [eax-1]
_FREQASM:BFF7744C                 repne scasb
_FREQASM:BFF7744E                 pop     dword ptr fs:[edx]
_FREQASM:BFF77451                 add     esp, 8
_FREQASM:BFF77454                 pop     edi
_FREQASM:BFF77455                 jmp     load_library_internal
_FREQASM:BFF77455 LoadLibraryA    endp
```

The code for Windows 98 didn’t really change, so I will continue with the Windows 98 version instead of showing multiple duplicated functions for both:

## Windows 98

Kernel32.dll, version 4.10.0.2222.  
SHA256 `44e5bd8b34bea21306ff540a39b1cc3f9f870c6ab0d087dd8c6aa44bdf2c8e28`.

```nasm
_FREQASM:BFF776D0 ; HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
_FREQASM:BFF776D0                 public LoadLibraryA
_FREQASM:BFF776D0 LoadLibraryA    proc near               ; DATA XREF: .text:off_BFFC0978↓o
_FREQASM:BFF776D0
_FREQASM:BFF776D0 lpLibFileName   = dword ptr  4
_FREQASM:BFF776D0
_FREQASM:BFF776D0                 push    edi
_FREQASM:BFF776D1                 push    21h ; '!'
_FREQASM:BFF776D3                 sub     edx, edx
_FREQASM:BFF776D5                 push    offset err_handler_BFFA1D67
_FREQASM:BFF776DA                 push    dword ptr fs:[edx]
_FREQASM:BFF776DD                 mov     fs:[edx], esp
_FREQASM:BFF776E0                 mov     edi, [esp+10h+lpLibFileName]
_FREQASM:BFF776E4                 sub     eax, eax
_FREQASM:BFF776E6                 lea     ecx, [eax-1]
_FREQASM:BFF776E9                 repne scasb
_FREQASM:BFF776EB                 pop     dword ptr fs:[edx]
_FREQASM:BFF776EE                 add     esp, 8
_FREQASM:BFF776F1                 pop     edi
_FREQASM:BFF776F2                 jmp     load_library_internal
_FREQASM:BFF776F2 LoadLibraryA    endp
```

After some little changes to the decompilation we got this:

```cpp
HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
{
  unsigned int v2[4]; // [esp-Ch] [ebp-10h] BYREF

  v2[2] = 33;
  v2[1] = (unsigned int)err_handler_BFFA1D67;
  v2[0] = (unsigned int)NtCurrentTeb()->NtTib.ExceptionList;
  __writefsdword(0, (unsigned int)v2);
  __writefsdword(0, v2[0]);
  return load_library_internal(size: ~(strlen(lpLibFileName) + 1), unused: 0, lpLibFileName);
}

HMODULE __fastcall load_library_internal(size_t size, int unused, const LPCSTR lpLibFileName)
{
  return (HMODULE)load_library_internal_ex(lpsz: *(LPCSTR *)dword_BFFC9CE4, unused, lpLibFileName);
}

int __fastcall load_library_internal_ex(LPCSTR lpsz, int unused, const LPCSTR lpLibFileName)
{
  int v3; // edi
  int v4; // ebx
  void *v6; // ecx
  int v7; // esi
  void *v8; // ecx
  int v9; // [esp+Ch] [ebp-8h] BYREF
  LPCSTR v10; // [esp+10h] [ebp-4h] BYREF
  int size; // [esp+20h] [ebp+Ch]

  v3 = *(_DWORD *)off_BFFC9CE0;
  v9 = 2;
  v10 = lpLibFileName;
  v4 = sub_BFF7BA67(a1: 0);
  if ( v4 != 0 )
    v10 = (LPCSTR)sub_BFF9D7B1(lpsz: lpLibFileName, a2: 0);
  if ( v10 != nullptr )
  {
    if ( size == 0 || sub_BFF99270(a1: &v10, a2: &v9, a3: v4) != 0 )
    {
      KERNEL32_97(a1: *(_DWORD *)dword_BFFC9CE4 + 96);
      KERNEL32_97(a1: off_BFFC9D10);
      ++dword_BFFC9504;
      v7 = sub_BFF7E8A3(a1: v10);
      if ( v7 == 0 )
        sub_BFF8D5AF();
      KERNEL32_98(this: v6, a2: (int)off_BFFC9D10);
      if ( v7 != 0 )
      {
        if ( *(_DWORD *)(v3 + 532) != 0 )
        {
          sub_BFF74B0D(a1: hHeap, a2: 0, a3: *(_DWORD *)(v3 + 532));
          *(_DWORD *)(v3 + 532) = 0;
        }
        sub_BFF8539E(a1: v3, a2: 0);
        if ( sub_BFF7E949(a1: v7, a2: 0) != 0 )
        {
          sub_BFF8E085(a1: v7);
          v7 = 0;
          SetLastError(dwErrCode: 0x45Au);
        }
      }
      if ( v4 != 0 )
      {
        sub_BFF9D800(lpsz: v10, a2: 0);
        v8 = *(void **)off_BFFC9CE0;
        *(_BYTE *)(*(_DWORD *)off_BFFC9CE0 + 69) &= 0xF9u;
      }
      else if ( v9 == 0 )
      {
        sub_BFF74B0D(a1: hHeap, a2: 0, a3: v10);
      }
      KERNEL32_98(this: v8, a2: *(_DWORD *)dword_BFFC9CE4 + 96);
      return sub_BFF7DA2B(a1: v7);
    }
    else
    {
      return 0;
    }
  }
  else
  {
    SetLastError(dwErrCode: 0x57u);
    return 0;
  }
}
```

While the decompilation is not 100% correct (I don’t hate myself that much as to deeply reverse engineer Windows 9X), it seems there is no “twain_32.dll” check anywhere. Next.

## Windows NT 3.51

Kernel32.dll, version 3.51.1057.6.  
SHA256 `69356a1f0956769801cb881d20bd44b0aecb9bc01c7bd218412d308471cd85f4`.

```cpp
HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
{
  return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);
}

HMODULE __stdcall LoadLibraryExA(LPCSTR lpLibFileName, HANDLE hFile, DWORD dwFlags)
{
  UNICODE_STRING *p_StaticUnicodeString; // esi
  NTSTATUS err; // eax
  struct _STRING DestinationString; // [esp+4h] [ebp-8h] BYREF

  p_StaticUnicodeString = &NtCurrentTeb()->StaticUnicodeString;
  RtlInitAnsiString(&DestinationString, SourceString: lpLibFileName);
  err = sub_77F2BD0D(
          DestinationString: p_StaticUnicodeString,
          SourceString: &DestinationString,
          AllocateDestinationString: 0);
  if ( err >= 0 )
    return LoadLibraryExW(lpLibFileName: p_StaticUnicodeString->Buffer, hFile, dwFlags);
  if ( err == STATUS_BUFFER_OVERFLOW )
    SetLastError(dwErrCode: ERROR_FILENAME_EXCED_RANGE);
  else
    sub_77F120F0(Status: err);
  return nullptr;
}

HMODULE __stdcall LoadLibraryExW(LPCWSTR lpLibFileName, HANDLE hFile, DWORD dwFlags)
{
  int v3; // eax
  PWSTR v5; // eax
  WCHAR *EnvironmentStringsW; // eax
  int v7; // eax
  struct _UNICODE_STRING v8; // [esp+Ch] [ebp-40h] BYREF
  struct _UNICODE_STRING DestinationString; // [esp+14h] [ebp-38h] BYREF
  ULONG LoadFlags; // [esp+20h] [ebp-2Ch] BYREF
  PVOID v11; // [esp+24h] [ebp-28h]
  PVOID DllHandle; // [esp+28h] [ebp-24h] BYREF
  NTSTATUS Status; // [esp+2Ch] [ebp-20h]
  PVOID P; // [esp+30h] [ebp-1Ch]
  CPPEH_RECORD ms_exc; // [esp+34h] [ebp-18h]

  P = nullptr;
  LoadFlags = 0;
  if ( (dwFlags & 1) != 0 )
    LoadFlags = 2;
  RtlInitUnicodeString(&DestinationString, SourceString: lpLibFileName);
  if ( DestinationString.Length != 0 )
  {
    v3 = DestinationString.Length - 1;
    LOBYTE(v3) = (LOBYTE(DestinationString.Length) - 1) & 0xFE;
    if ( *(PWSTR)((char *)DestinationString.Buffer + v3) == 32 )
    {
      P = RtlAllocateHeap(
            HeapHandle: NtCurrentTeb()->ProcessEnvironmentBlock->ProcessHeap,
            Flags: Flags,
            Size: DestinationString.MaximumLength);
      if ( P == nullptr )
      {
        sub_77F120F0(Status: -1073741801);
        return nullptr;
      }
      qmemcpy(P, DestinationString.Buffer, DestinationString.MaximumLength);
      for ( DestinationString.Buffer = (PWSTR)P; DestinationString.Length != 0; DestinationString.MaximumLength -= 2 )
      {
        v5 = (PWSTR)((char *)DestinationString.Buffer + ((DestinationString.Length - 1) & 0xFFFFFFFE));
        if ( *v5 != 32 )
          break;
        *v5 = 0;
        DestinationString.Length -= 2;
      }
    }
  }
  EnvironmentStringsW = GetEnvironmentStringsW();
  v11 = (PVOID)sub_77F2BA53(a1: (dwFlags & 8) == 0 ? 0 : (unsigned int)lpLibFileName, Environment: EnvironmentStringsW);
  RtlInitUnicodeString(DestinationString: &v8, SourceString: (PCWSTR)v11);
  ms_exc.registration.TryLevel = 0;
  if ( (dwFlags & 2) != 0
    && (Status = LdrGetDllHandle(
                   DllPath: v8.Buffer,
                   DllCharacteristics: nullptr,
                   DllName: &DestinationString,
                   &DllHandle)) < 0 )
  {
    v7 = sub_77F23E11(lpPath: v8.Buffer, a2: (int)&DestinationString, a3: (int)&DllHandle);
  }
  else
  {
    v7 = LdrLoadDll(SearchPath: v8.Buffer, &LoadFlags, Name: &DestinationString, BaseAddress: &DllHandle);
  }
  Status = v7;
  if ( P != nullptr )
  {
    RtlFreeHeap(HeapHandle: NtCurrentTeb()->ProcessEnvironmentBlock->ProcessHeap, Flags: 0, P);
    P = nullptr;
  }
  RtlFreeHeap(HeapHandle: NtCurrentTeb()->ProcessEnvironmentBlock->ProcessHeap, Flags: 0, P: v11);
  ms_exc.registration.TryLevel = 0xFFFFFFFF;
  if ( Status >= 0 )
    return (HMODULE)DllHandle;
  sub_77F120F0(Status);
  return nullptr;
}
```

Nothing here either related to “twain_32.dll”. The only curious thing for me is, it seems, that Microsoft started using `try` / `except` in this specific version, check for `ms_exc.registration.TryLevel` in the decompilation. Next.

## Windows NT 4.0

Kernel32.dll, version 4.0.1380.1.  
SHA256 `ed922bb99af6122322747e57aa5add26b7cb2573f851104e5e18e787a4e46ae4`.

```cpp
HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
{
  return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);
}

HMODULE __stdcall LoadLibraryExA(LPCSTR lpLibFileName, HANDLE hFile, DWORD dwFlags)
{
  UNICODE_STRING *p_StaticUnicodeString; // esi
  NTSTATUS status; // eax
  struct _STRING DestinationString; // [esp+4h] [ebp-8h] BYREF

  p_StaticUnicodeString = &NtCurrentTeb()->StaticUnicodeString;
  RtlInitAnsiString(&DestinationString, SourceString: lpLibFileName);
  status = sub_77F1B864(
             DestinationString: p_StaticUnicodeString,
             SourceString: &DestinationString,
             AllocateDestinationString: 0);
  if ( status >= 0 )
    return LoadLibraryExW(lpLibFileName: p_StaticUnicodeString->Buffer, hFile, dwFlags);
  if ( status == STATUS_BUFFER_OVERFLOW )
    SetLastError(dwErrCode: ERROR_FILENAME_EXCED_RANGE);
  else
    sub_77F01763(Status: status);
  return nullptr;
}
```

As in the case of Windows 95 & 98, the changes from NT 3.51 to 4.0 were minimal or none, so I’m skipping `LoadLibraryExW()`.

## Windows 2000

Kernel32.dll, version 5.0.2195.6688.  
SHA256 `0dd366a7d74b47585979b496ebf918ff143c4df3ca40eb37e2d2d6d36b80cbad`.

```cpp
HMODULE __stdcall LoadLibraryA(LPCSTR lpLibFileName)
{
  CHAR *Heap; // eax
  char *v3; // ebx
  HMODULE LibraryA; // esi

  if ( lpLibFileName != nullptr
    && strcmpi(String1: lpLibFileName, String2: "twain_32.dll") == 0
    && (Heap = (CHAR *)RtlAllocateHeap(
                         HeapHandle: NtCurrentTeb()->ProcessEnvironmentBlock->ProcessHeap,
                         Flags: Flags,
                         Size: 0x104u),
        v3 = Heap,
        Heap != nullptr)
    && (GetWindowsDirectoryA(lpBuffer: Heap, uSize: 0x104u),
        strcat(v3, "\\twain_32.dll"),
        LibraryA = LoadLibraryA(lpLibFileName: v3),
        RtlFreeHeap(HeapHandle: NtCurrentTeb()->ProcessEnvironmentBlock->ProcessHeap, Flags: 0, P: v3),
        LibraryA != nullptr) )
  {
    return LibraryA;
  }
  else
  {
    return LoadLibraryExA(lpLibFileName, hFile: nullptr, dwFlags: 0);
  }
}
```

First match! So, at some point during the development of Windows 2000 is when the mysterious check was added, somewhere around [years 2000 to 2003](https://www.geoffchappell.com/studies/windows/win32/kernel32/history/index.htm) is when that workaround was added. Cool. Now, what was I doing? Oh yes, trying to determine the why. But, unfortunately, disassembly/decompilation only tells what is where, but not why is there. If you try to search for this workaround in the whole internet you will find nothing very exciting: a mention in an MSDN (“a curious check”) post, and some people stumbling upon the check while doing some debugging or reversing in random blog posts. If you ask AI chat-bots you will get what I’m telling you mixed with a lot of very useful (not) information. Waste your time burning the planet at your discretion.

So, how can I continue this ~~waste of time~~ research? Perhaps somebody else in the Open Source community found it already at some point? Let’s check the obvious 2 sources here: [Wine](https://www.winehq.org/) and [ReactOS](https://reactos.org/).

Taking a look to [Wine’s sources for `LoadLibraryA`](https://github.com/wine-mirror/wine/blob/master/dlls/kernelbase/loader.c#L525) we can see they haven’t added that workaround:

```cpp
/***********************************************************************
 *	LoadLibraryA   (kernelbase.@)
 */
HMODULE WINAPI DECLSPEC_HOTPATCH LoadLibraryA( LPCSTR name )
{
    return LoadLibraryExA( name, 0, 0 );
}

/******************************************************************
 *	LoadLibraryExA   (kernelbase.@)
 */
HMODULE WINAPI DECLSPEC_HOTPATCH LoadLibraryExA( LPCSTR name, HANDLE file, DWORD flags )
{
    WCHAR *nameW;
    HMODULE module;

    /* A new allocation is necessary due to TP Shell Service
     * calling LoadLibraryExA from an LdrLoadDll hook */
    if (!(nameW = file_name_AtoW( name, TRUE ))) return 0;

    module = LoadLibraryExW( nameW, file, flags );

    HeapFree( GetProcessHeap(), 0, nameW );
    return module;
}

/***********************************************************************
 *	LoadLibraryExW   (kernelbase.@)
 */
HMODULE WINAPI DECLSPEC_HOTPATCH LoadLibraryExW( LPCWSTR name, HANDLE file, DWORD flags )
{
    UNICODE_STRING str;
    HMODULE module;

    if (!name)
    {
        SetLastError( ERROR_INVALID_PARAMETER );
        return 0;
    }
    RtlInitUnicodeString( &str, name );
    if (str.Length && str.Buffer[str.Length/sizeof(WCHAR) - 1] != ' ') return load_library( &str, flags );

    /* library name has trailing spaces */
    RtlCreateUnicodeString( &str, name );
    while (str.Length > sizeof(WCHAR) && str.Buffer[str.Length/sizeof(WCHAR) - 1] == ' ')
        str.Length -= sizeof(WCHAR);

    str.Buffer[str.Length/sizeof(WCHAR)] = 0;
    module = load_library( &str, flags );
    RtlFreeUnicodeString( &str );
    return module;
}
```

Nothing. Next, ReactOS. In this case, however, yes, they implemented exactly this [feature](https://github.com/reactos/reactos/blob/master/dll/win32/kernel32/client/loader.c#L113):

```cpp
/*
 * @implemented
 */
HINSTANCE
WINAPI
DECLSPEC_HOTPATCH
LoadLibraryA(LPCSTR lpLibFileName)
{
    static const CHAR TwainDllName[] = "twain_32.dll";
    LPSTR PathBuffer;
    UINT Len;
    HINSTANCE Result;

    /* Treat twain_32.dll in a special way (what a surprise...) */
    if (lpLibFileName && !_strcmpi(lpLibFileName, TwainDllName))
    {
        /* Allocate space for the buffer */
        PathBuffer = RtlAllocateHeap(RtlGetProcessHeap(), 0, MAX_PATH + sizeof(ANSI_NULL));
        if (PathBuffer)
        {
            /* Get windows dir in this buffer */
            Len = GetWindowsDirectoryA(PathBuffer, MAX_PATH);
            if ((Len != 0) && (Len < (MAX_PATH - sizeof(TwainDllName) - sizeof('\\'))))
            {
                /* We successfully got windows directory. Concatenate twain_32.dll to it */
                PathBuffer[Len] = '\\';
                strcpy(&PathBuffer[Len + 1], TwainDllName);

                /* And recursively call ourselves with a new string */
                Result = LoadLibraryA(PathBuffer);

                /* If it was successful -  free memory and return result */
                if (Result)
                {
                    RtlFreeHeap(RtlGetProcessHeap(), 0, PathBuffer);
                    return Result;
                }
            }

            /* Free allocated buffer */
            RtlFreeHeap(RtlGetProcessHeap(), 0, PathBuffer);
        }
    }

    /* Call the Ex version of the API */
    return LoadLibraryExA(lpLibFileName, NULL, 0);
}
```

Fortunately, we have `git blame` here so we can check when was this workaround added, at least to ReactOS: [https://github.com/reactos/reactos/commit/672303db6bb5274b4895020d99603a556a3c2ec5](https://github.com/reactos/reactos/commit/672303db6bb5274b4895020d99603a556a3c2ec5)

> -   LoadLibraryA, added a path-hack (present at least up to Windows 2003) for twain_32.dll loading (not that important, but still a compatibility issue).

The ReactOS people noticed it at some point when reversing Windows 2003, I think, and they added this commit the 6th of April of 2011. However, we already know that it was added way before that time, somewhere around 2000 and 2003. A pity, we can get no more information from Open Source, as far as I can tell.

Or… can we?

## All the apps using this dll will blow up

If you search the title of this section in the internet, as of today, 9th of December of 2026, you will find nothing using Google, Duckduckgo, Bing, etc. Unless you search “correctly”. So, I found nothing in legal Open Source code telling me why this workaround was added, but I forgot to check in “illegal open source”. There were multiple Windows source code leaks and Windows 2000, our target, is one of them. Searching in, for example, Github, for LoadLibraryA and twain_32.dll we might eventually get to this:

> Source file: win2k/private/windows/base/client/module.c

```cpp
HMODULE LoadLibraryA(LPCSTR lpLibFileName)
{
    // The specification for twain_32.dll says that this DLL is supposed to be installed in %windir%.
    // Some apps put a twain_32.dll in the system32 directory and all the apps using this dll will blow up.
    if (_strcmpi(lpLibFileName, "twain_32.dll") == 0) {
        LPSTR pszBuffer;

        pszBuffer = RtlAllocateHeap(RtlProcessHeap(), MAKE_TAG( TMP_TAG ), MAX_PATH * sizeof(char));
        if (pszBuffer != NULL) {
            HMODULE hMod;

            GetWindowsDirectoryA(pszBuffer, MAX_PATH);
            strcat(pszBuffer, "\\twain_32.dll");
            hMod = LoadLibraryA(pszBuffer);
            RtlFreeHeap(RtlProcessHeap(), 0, pszBuffer);
            if (hMod != NULL) {
                return hMod;
            }
        }
    }

    return LoadLibraryExA( lpLibFileName, NULL, 0 );
}
```

Mystery solved: some applications put a twain_32.dll in the system32 directory and for some reason it causes conflicts with the version in %windir%. That’s it. Nothing else to see here. Unfortunately, we can’t really know when this workaround was added, as there is no public commit history for that leaked file. We will have to live with this uncertainty.

## Conclusion

All of this “research” could have been a grep on leaked Windows source codes, but the interesting part for me wasn’t finding the actual reason, but the path leading to “the discovery”. It was fun. And hopefully it was fun for whoever reads this some day. Actually, I might probably be doing some more software archaeology in the future.

Agur!
