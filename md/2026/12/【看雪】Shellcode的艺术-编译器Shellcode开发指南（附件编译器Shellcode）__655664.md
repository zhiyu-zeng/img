---
title: 【看雪】Shellcode的艺术-编译器Shellcode开发指南（附件编译器Shellcode）
source: https://bbs.kanxue.com/thread-294032.htm
source_host: bbs.kanxue.com
clip_date: 2026-12-26T20:33:55+08:00
trace_id: d6e3a675-4834-44aa-aaf3-c7fafa49e884
content_hash: 38bbec3dbe5d87d0b5841060d0e750a96b82f6037a0b956b434f786fe3db5186
status: synced
tags:
  - 看雪
series: null
feed_source: 看雪·逆向工程
ai_summary: null
ai_summary_style: null
images_status:
  total: 5
  succeeded: 5
  failed_urls: []
notion_page_id: 44275244-d011-8125-a1e4-fa3ef1048f4a
ioc: null
---

### 0x00 序言

大家好，我是 TeddyBe4r 很久没发文章了最近在忙毕业论文，今天给大家带来一期Shellcode的艺术，我把TinyCC 编译器改造成了 Shellcode 即可以通过形如下的形式调用(形式不止一种 Shellcode能跑的地方他都能加载跑)

```python
#pragma comment(linker, "/SECTION:.rdata,RWE")
unsigned char szComplie[] = {
    0x90, 0x90, 0xC3
}; // 这里是编译器的字节码
int (*pComplie)(const char*, const char*, int) = (int (*)(const char*, const char*, int))szComplie;
    
int nRet = pComplie(szSrc, pszOutput, nStage);
```

这样的形式直接在内存里调用TinyCC进行C文件编译，目前我开发了 两个版本公开的这个版本是常规的TinyCC编译器 即只是单纯将TinyCC改造为Shellcode ，还有一个是版本是将TinyCC的编译产物也改成了shellcode然后本身的编译器也是Shellcode 并且支持 TCC的简化IR编译和完整的C源码编译。我这篇文章将会给出第一版也就是普通版的开发方案以及TCC的改造流程。

### 0x01 LLVM Shellcode Pass

首先你需要一个ShellcodePass 这个我就不多说了 我的前几期文章里面有这个东西，可以自己去翻翻,链接在PS里面！！

### 0x02 TCC改造

在我的 Shellcode 编译 Pass 的语法规则里，为了能够正确构建函数调用链，我们需要摘除一切"调用链上不可静态枚举"的写法。  
Pass 的链收集是从入口函数出发、沿直接调用做 DFS 的：间接调用（函数指针）对收集器不可见，链上函数的地址一旦逃逸（被取  
地址、被存进表/结构体），克隆加参后的新函数就会和旧签名错位，整个模型就破了。而 TinyCC 作为一个工业级的真实编译器，  
这类写法到处都是，所以改造的第一刀就是把这些"链不友好"的代码逐一摘掉。

1.  改造函数指针传参 expr_type 回调

tccgen 的表达式类型解析用回调复用逻辑：

```c
  static void expr_type(CType *type, void (*expr_fn)(void))
  {
      nocode_wanted++;
      expr_fn();   /* 间接调用: Pass 的链收集看不见 */
      ...
  }
  /* 三处调用点: expr_type(type, gexpr) / (…, unary) / (…, expr_eq) */
```

gexpr/unary/expr_eq 都在调用链上，地址被当参数传递即构成逃逸。改为选择子 + 直接调用，语义完全等价：

```c
  #define EXPR_FN_GEXPR   0
  #define EXPR_FN_UNARY   1
  #define EXPR_FN_EXPR_EQ 2
  static void expr_type(CType *type, int expr_fn)
  {
      nocode_wanted++;
      switch (expr_fn) {
      case EXPR_FN_UNARY:   unary();   break;
      case EXPR_FN_EXPR_EQ: expr_eq(); break;
      default:              gexpr();   break;
      }
      ...
  }
```

2.  改造 qsort 回调里的链上引用 —— case_cmp_qs 拆分

switch 语句的 case 排序用到了 qsort，比较器却调用了链上函数 case_cmp 并读写链上全局 cur_switch：

```c
  static int case_cmp_qs(const void *pa, const void *pb)
  {
      return case_cmp(...);   /* case_cmp 在链上, cur_switch 会被搬进 ctx */
  }
```

问题在于：比较器被 qsort 间接回调，永远在链外；而它碰的 cur_switch 已被 Pass 搬进栈上 ctx 结构体,链外回调读到的只剩  
一个被删除后替换成的 undef。解法是把符号性判断提到调用点，比较器拆成两个只依赖入参的纯函数：

```c
  qsort(sw->p, sw->n, sizeof *sw->p,
        (sw->sv.type.t & VT_UNSIGNED) ? case_cmp_qs_u : case_cmp_qs_s);
```

3.  改造可替换分配器 reallocator 函数指针全局

libtcc 允许用户通过 tcc_set_realloc 替换内存分配器，其实现是一个函数指针全局变量这正是 Pass 明令禁止的类型（函数指  
针全局没法搬进 ctx，搬到哪都是绝对地址）。shellcode 场景下没人需要换分配器，直接摘掉，tcc_set_realloc 空操作化：

```c
  /* 原: static void *(*reallocator)(void*, unsigned long) = default_reallocator; */
  PUB_FUNC void *tcc_malloc(unsigned long size)
  {
      return default_reallocator(0, size);   /* 直调, 不再经过指针 */
  }
```

4.  改造宿主 CRT 的 setjmp/longjmp

tcc 用 setjmp/longjmp 做编译错误的非局部跳转。但在 Win64 上，msvcrt/ucrt 的 longjmp 会走 RtlUnwindEx 做 SEH 展开，展  
开需要.pdata 运行时函数表，而 shellcode 是从.text 里硬抠出来的裸机器码，根本没有函数表，一跳就是  
STATUS_BAD_FUNCTION_TABLE。这里没法绕过，只能自己写一对纯上下文保存/恢复的最小实现（保存  
rbx/rbp/rdi/rsi/r12到r15/rsp/rip + xmm6到15，共 240 字节，jmp_buf 256 字节刚好放下），然后把 tcc_compile 和错误处理里  
的两处调用换掉。

5.  配置层面的改造

手写 config.h 替代./configure，然后需要干掉这三处运行时的编译选项否则会有冲突：

```c
  #define CONFIG_TCC_BACKTRACE 0   /* 摘掉栈回溯: 它会注册 SEH 异常处理器,
                                      还把 rt_exit 挂进符号表造成逃逸 */
  #define CONFIG_TCC_BCHECK    0   /* 摘掉边界检查运行时 */
  #define CONFIG_TCC_PREDEFS   1   /* tccdefs.h 内嵌为字符串, 摘掉磁盘头文件依赖 */
```

摘完之后，整个编译器在 Pass 眼里就是一棵干净的、从 sc_compile 入口可达的直接调用树——剩下的全局变量搬 ctx、外部调用哈  
希化，交给 Pass 机械处理就行了。

### 0x03 加载器实现

编译器本体是一段 465KB 的纯 PIC 字节码，所以加载器唯一的职责就是三件事：把字节码搬进可执行内存、按偏  
移算出入口地址、用函数指针调进去。加载方式不挑——文件读取、内嵌数组、网络下发都可以，这里演示最直观的 磁盘 bin 文件 +  
VirtualAlloc(RWE)。

```c
  #include <stdio.h>
  #include <windows.h>

  /* sc_compile 在 bin 中的偏移, 由构建流水线产出 (entry_off.h) */
  #define SC_ENTRY_OFF  0x240

  /* 编译器入口的函数指针类型 */
  typedef int (*PFN_ScCompile)(const char* szSrc,
                               const char* szOutPath,
                               int        nStage);

  /* 把整个文件读进内存 */
  static BYTE* ReadWholeFile(const char* szPath, DWORD* pdwSize)
  {
      HANDLE hFile = CreateFileA(szPath, GENERIC_READ, FILE_SHARE_READ,
                                 NULL, OPEN_EXISTING, 0, NULL);
      if (hFile == INVALID_HANDLE_VALUE)
          return NULL;

      DWORD dwSize = GetFileSize(hFile, NULL);
      BYTE* pbyBuf = (BYTE*)HeapAlloc(GetProcessHeap(), 0, dwSize + 1);
      DWORD dwRead = 0;
      if (pbyBuf)
          ReadFile(hFile, pbyBuf, dwSize, &dwRead, NULL);
      CloseHandle(hFile);

      if (!pbyBuf || dwRead != dwSize)
          return NULL;
      pbyBuf[dwSize] = 0;               /* 源码字符串需要 \0 结尾 */
      *pdwSize = dwSize;
      return pbyBuf;
  }

  int main(int argc, char** argv)
  {
     char* szBinPath = argc > 1 ? argv[1] : "tcc_pic.bin";
     char* szSrcPath = argc > 2 ? argv[2] : "test.c";
     char* szOutPath = argc > 3 ? argv[3] : "guest.exe";

      /* 1. 读入编译器字节码 */
      DWORD dwBinSize = 0;
      BYTE* pbyBin = ReadWholeFile(szBinPath, &dwBinSize);
      if (!pbyBin)
          return printf("[loader] read %s failed\n", szBinPath), 1;

      /* 2. 申请 RWE 内存并拷入 (PIC, 无所谓加载基址) */
      BYTE* pbyExec = (BYTE*)VirtualAlloc(NULL, dwBinSize,
                                          MEM_COMMIT | MEM_RESERVE,
                                          PAGE_EXECUTE_READWRITE);
      if (!pbyExec)
          return printf("[loader] VirtualAlloc failed\n"), 2;
      memcpy(pbyExec, pbyBin, dwBinSize);
      HeapFree(GetProcessHeap(), 0, pbyBin);

      /* 3. 基址 + 偏移 = 入口函数指针 */
      PFN_ScCompile fnCompile = (PFN_ScCompile)(pbyExec + SC_ENTRY_OFF);

      /* 4. 读入待编译的源码, 调进编译器 */
      DWORD dwSrcSize = 0;
      BYTE* pbySrc = ReadWholeFile(szSrcPath, &dwSrcSize);
      if (!pbySrc)
          return printf("[loader] read %s failed\n", szSrcPath), 3;

      printf("[loader] shellcode %lu bytes, entry +0x%x, compiling %s ...\n",
             dwBinSize, SC_ENTRY_OFF, szSrcPath);

      int nRet = fnCompile((const char*)pbySrc, szOutPath, 0);
      HeapFree(GetProcessHeap(), 0, pbySrc);

      if (nRet != 0)
          return printf("[loader] compile failed, rc=%d\n", nRet), 4;

      /* 5. 运行产出的 guest.exe, 回收退出码 */
      STARTUPINFOA        si = { sizeof(si) };
      PROCESS_INFORMATION pi = { 0 };
      CreateProcessA(szOutPath, NULL, NULL, NULL, FALSE, 0,
                     NULL, NULL, &si, &pi);
      WaitForSingleObject(pi.hProcess, INFINITE);

      DWORD dwExitCode = 0;
      GetExitCodeProcess(pi.hProcess, &dwExitCode);
      CloseHandle(pi.hProcess);
      CloseHandle(pi.hThread);

      printf("[loader] guest exit code = %lu\n", dwExitCode);
      return (int)dwExitCode;
  }
```

不过还有简单点的实现,但是.rdata rwe有点明显了 哈哈虽然上面的也不是很好，不过例子嘛能用就行

```python
#pragma comment(linker, "/SECTION:.rdata,RWE")
unsigned char szComplie[] = {
  0x90, 0x90, 0xC3
}; // 这里是编译器的字节码
int (*pComplie)(const char*, const char*, int) = (int (*)(const char*, const char*, int))szComplie;
  
int nRet = pComplie(szSrc, pszOutput, nStage);
```

### 0x04 效果展示

test1 递归 算术测试

```python
/* test1: 递归 数学 斐波那契 fib(15) = 610

 */
int  MessageBoxA(void* hwnd, const char* text, const char* title, unsigned int type);
int  sprintf(char* buf, const char* fmt, ...);
void ExitProcess(unsigned int);

static int fib(int n)
{
    if (n <= 1) return n;
    return fib(n - 1) + fib(n - 2);
}

void _start(void)
{
    int r = fib(15);
    char msg[64];
    sprintf(msg, "fib(15) = %d", r);
    MessageBoxA(0, msg, "test1 (recursion)", 0x40);
    ExitProcess(r);   /* 610 */
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/6eae36e18b6234c6.webp)  
test2 冒泡排序测试

```python
/* test2: 控制台输出  冒泡排序  数组
 */
void* GetStdHandle(unsigned long nStdHandle);
int   WriteFile(void* h, const void* buf, unsigned long n, unsigned long* written, void* lp);
int   MessageBoxA(void* hwnd, const char* text, const char* title, unsigned int type);
int   sprintf(char* buf, const char* fmt, ...);
void  ExitProcess(unsigned int code);

static void print(const char* s)
{
    unsigned long n = 0, w = 0;
    while (s[n]) n++;
    WriteFile(GetStdHandle((unsigned long)-11), s, n, &w, 0);  /* STD_OUTPUT_HANDLE */
}

void _start(void)
{
    int a[8] = { 42, 7, 93, 15, 3, 68, 21, 50 };
    int i, j, sum = 0;
    char msg[128];

    print("[test2] before: ");
    for (i = 0; i < 8; i++) {
        char n[16];
        sprintf(n, "%d ", a[i]);
        print(n);
    }

    for (i = 0; i < 7; i++)
        for (j = 0; j < 7 - i; j++)
            if (a[j] > a[j + 1]) {
                int t = a[j]; a[j] = a[j + 1]; a[j + 1] = t;
            }

    print("\r\n[test2] after:  ");
    for (i = 0; i < 8; i++) {
        char n[16];
        sprintf(n, "%d ", a[i]);
        print(n);
        sum += a[i];
    }
    print("\r\n");

    sprintf(msg, "sorted: %d %d %d %d %d %d %d %d\r\nsum = %d",
            a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], sum);
    MessageBoxA(0, msg, "test2 (bubble sort)", 0x40);

    ExitProcess(sum);   /* 299 */
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9beb6e33379d854a.webp)

  
test3 malloc/free + sprintf（msvcrt 变参） 测试

```python
/* test3: 堆内存 + msvcrt 变参函数
 */
void* malloc(unsigned long long size);
void  free(void* p);
int   sprintf(char* buf, const char* fmt, ...);
int   MessageBoxA(void* hwnd, const char* text, const char* title, unsigned int type);
void  ExitProcess(unsigned int code);

static int str_eq(const char* a, const char* b)
{
    while (*a && *a == *b) { a++; b++; }
    return *a == *b;
}

void _start(void)
{
    char* buf = (char*)malloc(256);
    int n, ok;
    unsigned int rc;

    if (!buf)
        ExitProcess(1);

    n = sprintf(buf, "x=%d s=%s c=%c", 42, "abc", 'Z');
    ok = str_eq(buf, "x=42 s=abc c=Z");

    MessageBoxA(0, buf, ok ? "test3 (heap+sprintf) OK" : "test3 MISMATCH",
                ok ? 0x40 : 0x10);

    rc = (unsigned int)n + (ok ? 100 : 0);
    free(buf);
    ExitProcess(rc);   /* 预期 114 */
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/c85c04428c45b2d3.webp)

  
test4 文件写读往返比对

```python
/* test4: 文件读写往返
 */
void* CreateFileA(const char* path, unsigned long access, unsigned long share,
                  void* sa, unsigned long disposition, unsigned long flags, void* templ);
int   WriteFile(void* h, const void* buf, unsigned long n, unsigned long* written, void* lp);
int   ReadFile(void* h, void* buf, unsigned long n, unsigned long* got, void* lp);
int   CloseHandle(void* h);
int   MessageBoxA(void* hwnd, const char* text, const char* title, unsigned int type);
void  ExitProcess(unsigned int code);

#define GENERIC_WRITE 0x40000000
#define GENERIC_READ  0x80000000
#define CREATE_ALWAYS 2
#define OPEN_EXISTING 3

void _start(void)
{
    const char* path = "guest_rw_test.txt";
    const char* msg = "mempic file io roundtrip";
    char buf[64];
    unsigned long w = 0, r = 0;
    void* h;
    int i;

    h = CreateFileA(path, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, 0, 0);
    if (h == (void*)-1) ExitProcess(2);
    if (!WriteFile(h, msg, 24, &w, 0)) { CloseHandle(h); ExitProcess(3); }
    CloseHandle(h);
    if (w != 24) ExitProcess(4);

    h = CreateFileA(path, GENERIC_READ, 0, 0, OPEN_EXISTING, 0, 0);
    if (h == (void*)-1) ExitProcess(5);
    if (!ReadFile(h, buf, 64, &r, 0)) { CloseHandle(h); ExitProcess(6); }
    CloseHandle(h);
    if (r != 24) ExitProcess(7);

    for (i = 0; i < 24; i++)
        if (buf[i] != msg[i]) ExitProcess(8);

    MessageBoxA(0, "write 24B -> read back -> bytes identical",
                "test4 (file io) OK", 0x40);
    ExitProcess(77);
}
```

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/88116f2362e50d5c.webp)

为了防止被人轻易利用所以我在编译完成后加个弹框不过分吧  

![图片描述](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/aa8ba8aa819dcafc.webp)

### 0x05 结语

还是挺有意思的这个东西可以改成JIT而且是编译型的JIT也可以拿来放到内核里面去编译换套调用链就行了不过我还不知道他有什么实质性的用处，权当好玩罢了，如果读者对改造Shellcode版TCC 有兴趣可以自己研究一下也不难 并且可以通过剥离编译前端让IR传输过来之后直接被链接，这样就性能更高一些了，emm怎么不算是一种JIT呢

### PS：

这里公开的版本我偷懒没有吧Shellcode完全提取出来不过完全不用担心 用例子的偏移把 Shellcode提出来就行，防止你们找不到 https://bbs.kanxue.com/thread-290935.htm 这个是shellcodepass的开发思路，然后 *编译器的shellcode我放在了附件里面需要的可以下载下来，不能拿去做坏事奥*

## 附件

- [tcc_pic.bin](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/attach/2026/12/6fe93902239319d1.bin) （461.64kb，0次下载）
