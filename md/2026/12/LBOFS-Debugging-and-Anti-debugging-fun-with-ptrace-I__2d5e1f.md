---
title: "LBOFS: Debugging and Anti-debugging fun with ptrace I"
source: https://0x00sec.org/lbofs-debugging-and-anti-debugging-fun-with-ptrace-i/
source_host: 0x00sec.org
clip_date: 2026-12-17T11:00:33+08:00
trace_id: 189e3f54-cd47-4384-a293-507192e8efff
content_hash: 440a8e728498c34926e7ae736d48960d736108ce66b9793fe6545b66ef0cc85d
status: synced
tags: []
series: null
feed_source: 0x00sec·逆向/二进制利用
ai_summary: null
ai_summary_style: null
images_status:
  total: 2
  succeeded: 2
  failed_urls: []
notion_page_id: 43975244-d011-8152-a86c-f16640a5465e
ioc: null
---

![LBOFS: Debugging and Anti-debugging fun with ptrace I](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/76edaf584595cc36.jpg)

This is the first installment of what I’ve called **The Lost Book of the Forbidden Syscalls**. A mysterious name for just a compendium of basic low-level offensive and defensive techniques commonly used by malware, anti-malware and other protected SW.

You won’t fine novel or secret techniques in the text. Just the very basics to get started and hopefully to learn enough to be able to understand any new technique to appear or develop your own. So this is really intended to beginners/intermediates. Don’t expect 1337 content here. You’ve been warned.

Any comment, feedback, correction or any though you want to share is welcomed as usual. Drop them on the comments or DM me if you prefer. You can get all the code from my github

![LBOFS: Debugging and Anti-debugging fun with ptrace I](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/01553b640664ff5a.svg)

[github.com](https://github.com/0x00pf/lbofs/tree/master?ref=0x00sec.org)

### GitHub - 0x00pf/lbofs: Lost Book of the Forbidden Syscalls

[master](https://github.com/0x00pf/lbofs/tree/master?ref=0x00sec.org)

Lost Book of the Forbidden Syscalls. Contribute to 0x00pf/lbofs development by creating an account on GitHub.

Without further ado, let’s start with part 1 of the first chapter that will cover the `ptrace` system call.

## Chapter 1. Debugging and Anti-debugging Fun with ptrace

Let’s start with one of the most powerful system calls provided by the Linux kernel: `ptrace`. In this chapter, you’ll learn how to use this system call to gain full control of any process in your system. You’ll also learn how some malware use it to avoid being debugged, modify program flow, or inject code into any process in the system. Yes, you can do a lot with this single system call.

We’ll learn about the traditional anti-debugging techniques used by legitimate and not-so-legitimate programs and find out how many of them are closely related to the `ptrace` system call. Then, we’ll learn how to control registers and memory of any process. These are classical debugger tasks, but as we’ll see, they can be used for purposes beyond finding and fixing bugs—in other words, we’ll learn how to use a debugger as an offensive tool.The chapter will end with a final project where we’ll implement our own version of *nanomites*, an old but effective anti-debugging technique that makes extensive use of `ptrace`. We’ll implement a simpler version, so we’ll call them *picomites*, but at the end, you’ll have a pretty good understanding of how this technique works. So, let’s get ready—it’s going to be an intense and hopefully interesting chapter.

Before going into the details, let me warn you that we’ll come back to `ptrace` in later chapters. `ptrace` is one of those system calls that, when combined with others, can be used to implement very advanced techniques, so we’ll keep coming back to it as we introduce more system calls in next chapters.

## Meet ptrace

Initially intended for writing debuggers (still its main purpose), `ptrace` can be abused in many different ways to implement elaborate techniques for code injection, data extraction, implement anti-debugging techniques, or run malicious code from inside trusted applications in the system. In general, `ptrace` allows a program, with the right permissions, to take over any other process in the system, look into its memory, manipulate its registers, and even rewrite parts of it. Said that, you can imagine why this is something interesting for many malware writers or people who write protection and anti-copy systems, and we’ll see how to do all that in this chapter. But first, let’s learn a little bit about this system call.

`ptrace` is one of those system calls that accepts commands (like `ioctl` or `fcntl`) and, therefore, expects to receive different types of arguments, depending on the command you want to use. Its prototype is shown below:

```c
#include <sys/ptrace.h>

long ptrace(enum __ptrace_request op, pid_t pid,
            void *addr, void *data);
```

The first parameter the system call takes is the command you want to run. There are quite a few, and we’ll go through the main ones in this chapter. We’ll see some more in other chapters, and for those, feel free to check the man page (`man ptrace`). There’s really a lot of information in this man page, and it’s worth reading it all. Then it follows the `PID` or process identifier (if you prefer) to whom you want to run the command against. Finally, there are two generic parameters representing a memory address and a value. Depending on the first parameter, the `ptrace` command we want to run, one or the other (or both) will make sense. In general, if a command is intended to interact with a memory address, the `addr` parameter should be set, and if the command expects to receive or write any value, the `data` parameter will be used. As I said before, you can find all the details in the `ptrace` man page for the different commands.

Whenever any of the parameters are not required, they can be set to 0. Later `libC` versions define the `ptrace` prototype as a variadic function, so you can just omit null parameters at the end and call the wrapper just with the parameters you need, but I prefer to always pass the four parameters to each call. That’s up to you.

## Tracing Programs and Anti-debugging

The main purpose of `ptrace` is to trace/debug programs, and because of that, it’s closely related to many anti-debugging techniques. In order to understand those anti-debugging techniques, we first need to know how to use `ptrace` for debugging, and the first step is to know how to start debugging a process. We can do that in two different ways: creating a child process and make it ask to be traced, or attaching/seizing a running process (either our own child or not). We’ll see how to do both, but let’s start with the first case, tracing our own children, because that’s conceptually simpler and will directly introduce one of the most classical anti-debugging techniques.

The typical code to start tracing a process is shown below. We’ll see this code again towards the end of the chapter while working in our final project:

```c
pid_t pid;
if ((pid = fork ()) < 0) exit (1); // ERROR
else if (pid == 0) { //Child Process
        ptrace (PTRACE_TRACEME, 0, 0, 0);
        execl ("Some program", NULL);
} else { // Parent Process
        int status;
        wait (&status);
}
```

Once the main program (the tracer) is forked, the child process will immediately call `PTRACE_TRACEME` before `execing` the new program, which is usually the one we really want to trace (the `exec` ed program, not the child itself). This is what `gdb` does when you pass a program to it as a parameter and press `r` to start running it.

Calling `ptrace` with the command `PTRACE_TRACEME` will tell the kernel that this process wants to be traced, but it returns immediately without any further effect. After the call to `exec`, the child process (because it indicated that it wanted to be traced) will stop and send a `SIGTRAP` signal to the parent process, which is usually waiting for the child in a `wait` system call. The `wait` system call is the way `ptrace` uses to communicate the tracer/debugger with the tracee/target process. We’ll see this a hundred times along this chapter, and it’ll become second nature to you by the end of it.

At that point, after the parent returns from the `wait`, the parent process (usually a debugger) takes control of the child process and can do further `ptrace` operations on it, like read its memory or run parts of the program. We’ll see this in detail along the chapter, but many operations require the child to be in the stopped state. This may be a bit confusing at first, but it’ll make perfect sense as we progress. For example, if you want to read the registers of a process, you want that process to be stopped in a steady state; otherwise, we could get wrong values in registers, or half of the registers with the values of the previous instruction and half with the current instruction. I hope you see the point. We need to stop the target process before manipulating it. Even if you ignore all those good reasons and go ahead, the kernel will just stop you with a, sometimes, cryptic error whenever the `ptrace` operation requires the process to be stopped and it isn’t.

Alternatively, the parent process can just attach to the just-created child process using the `PTRACE_ATTACH` command, which we’ll discuss later in this chapter. Both approaches produce the same result: the child process being traced and in the stopped state, ready to be manipulated by further `ptrace` calls. This last operation is equivalent to running `gdb` with the `--pid` flag indicating the PID of the process we want the debugger to attach to. We’ll see how this works later in the chapter.

Coincidentally, using `PTRACE_TRACEME` happens to be one of the simplest and oldest anti-debugging techniques, just **because any process in the system can only be traced by one process at a time**. In other words, you cannot trace a process that is already being traced. This fact was abused by programs trying to prevent being debugged by just calling `ptrace` with the `PTRACE_TRACEME` operation, which will fail if the process is already being traced. Then, the program can decide to refuse to work when it’s loaded in a debugger, which is the usual case. This is maybe the easiest way to detect if a program is being executed inside a debugger or not. The following code shows an example of how to use this technique.

```c
#include <stdio.h>
#include <sys/ptrace.h>

int main () {
  if (ptrace (PTRACE_TRACEME,0,0,0) < 0) {
    printf ("Debugger detected. Aborting\n");
    return -1;
  }
  printf ("Program runs normally\n");
  return 0;
	    
}
```

> **TECHNIQUE**: Debugger detection with `PTRACE_TRACEME`  
>   
> *Anti-debug/Debugger Detection*  
>   
> Call `ptrace` with command `PTRACE_TRACEME` to determine if a debugger is already tracing us

You can compile the program and run it:

```powershell
$ make test1
$ ./test1
Program runs normally
$ gdb -q ./test1
Reading symbols from ./test1...
(gdb) r
Starting program: /opt/syscalls/ptrace/test1
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib/x86_64-linux-gnu/libthread_db.so.1".
Press a Key

Debugger detected. Aborting
[Inferior 1 (process 3084535) exited with code 0377]
(gdb)
```

When running with `gdb`, the program will detect the debugger and just abort the execution. Unfortunately, this naive way of using `PTRACE_TRACEME` is very easy to break just by writing a small shared library that intercepts the calls to `ptrace`.

### Using LD_PRELOAD to Disable Anti-debug Functions

Actually, this is a general technique that can be used to disable or, in general, modify the behavior of any function provided by a dynamic library.

`LD_PRELOAD` can be used to instrument your code for purposes like debugging, auditing, profiling, or adding functionality like, for example, support for connection through a proxy, just to mention some of the traditional uses. It’s also the main technique used to implement user-space rootkits because it allows you to easily inject code in monitoring tools to hide other programs, connections, or files. `LD_PRELOAD` is just an environmental variable used by the dynamic linker.

When a dynamically linked program is executed, the associated dynamic linker—the one indicated in the `interp` section of the file—is in charge of loading the program itself and any required library. The dynamic linker keeps a list of the required libraries and, whenever a symbol needs to be resolved, will go and look for it through all those libraries (well, when `LAZY_BINDING` is used, which is the default behavior). The `LD_PRELOAD` environmental variable allows us to put some libraries first in line for resolving symbols, telling the dynamic linker: *Hey guy, look! Whenever you need to resolve a symbol, look first in this libraries*. This way, we can inject code in any dynamic process and make sure it gets executed before any other.

> **ROOTKITS**  
>   
> A rootkit is a program or set of programs intended to hide something in the system. The first rootkits consisted of modified versions of the main monitoring tools like `ps`, `netstat`, `ls`, etc. Those programs were modified so they wouldn’t show processes, network connections, or files selected by the attacker, making malware invisible in the system. As mentioned, originally, a rootkit was composed of quite a few programs, and its main goal was to keep something hidden, usually some program to keep root access to the machine, and that’s where its name comes from.  
>   
> Rootkits evolved quickly and soon they moved into the kernel as sophisticated kernel modules able to hide elements at the kernel level, so there’s no need to modify a whole bunch of tools. Changing some system calls will hide something to all user-space tools in one go. For example, if the rootkit wants to hide some file (the original malware, for example), it could patch the `getdents` system call so that file is never reported to any tool scanning folders to enumerate files, effectively making that file invisible. Usually, a rootkit had to modify a few system calls to keep processes, files, and network connections hidden.  
>   
> Kernel rootkits have the additional advantage that it doesn’t matter which user-space tools are used. The original rootkit worked fine in older systems where monitoring was performed using the standard tools available in the system. As new tools started to be developed, then, a given system may use one tool and another a different one, and keeping your *kit* up to date started to be an issue as it should include a lot patched tools to ensure it’ll work on any system.  
>   
> The original rootkits we’ve been talking about worked in user-space. But because of this last problem I mentioned (having multiple tools for monitoring), user-space rootkits evolved towards patching the system libraries instead of the tools themselves. Patching the libC `opendir/scandir` functions will likely affect most tools listing files. And this is when the dynamic linker hacks came into play. `LD_PRELOAD` is one of the simplest ways to get code injected in any program using a given function. Changing the `/etc/ld.so.conf` file will also alter the way and list of libraries to be used, and the most advanced user-space rootkits provided modified versions of the dynamic linker, which give you full control on how the program is loaded and external symbols resolved.

For our current anti-debug solution using `ptrace`, the following code will disable the `PTRACE_TRACEME` operation on the libC `ptrace` wrapper.

```c
#define _GNU_SOURCE
#include <stdio.h>
#include <stdarg.h>
#include <sys/ptrace.h>
#include <dlfcn.h>
#include <sys/types.h>

long (*orig_ptrace)(enum __ptrace_request, pid_t, void *, void *) = NULL;

// Match the exact variadic signature of the system's ptrace
long ptrace(enum __ptrace_request request, ...) {
    va_list ap;
    va_start(ap, request);
    
    // Extract the standard arguments from the argument pool
    pid_t pid = va_arg(ap, pid_t);
    void *addr = va_arg(ap, void *);
    void *data = va_arg(ap, void *);
    
    va_end(ap);
    if (request == PTRACE_TRACEME) {
        fprintf(stderr, "[LD_PRELOAD] Intercepted ptrace(PTRACE_TRACEME). Returning 0.\n");
        return 0; 
    }

    if (!orig_ptrace) orig_ptrace = dlsym(RTLD_NEXT, "ptrace");
    
    return orig_ptrace(request, pid, addr, data);
}
```

> **TECHNIQUE**: Function injection with `LD_PRELOAD`  
>   
> *Function Hijacking/Code Injection*  
>   
> Use `LD_PRELOAD` to substitute an existing version with your own version. Only works on dynamic binaries

We need to define a function with exactly the same name and prototype as the function we want to hijack, so the variadic version of the libC wrapper. Then, within that function, we can use `dlsym(RTL_NEXT, "function")` to obtain the pointer to the next (`RTL_NEXT`) function implementation available. This tells the dynamic linker: *Look for this function in the rest of the libraries in your list*. Note that this will return just the next one, but the same function can be overwritten many times. Then, in our interception function, we just do whatever we want, like ignoring some parameters, returning certain values depending on the function parameters, or just calling the normal function to actually perform the task the function was intended to do.

In this example, we just check if the first parameter is `PTRACE_TRACEME` and return 0 to the calling function no matter what, so the program will believe it’s not being traced even when it really is. For any other `ptrace` call, we just call the original `ptrace` function normally. We can compile this into a library with the following command:

```bash
$ gcc --shared -fpic -o libbypass_ptrace.so bypass_ptrace.c
```

And then set the `LD_PRELOAD` environment variable to force the pre-loading of our library before/while running the program with `strace` and see how the anti-debug check is ignored.

```bash
$ strace env LD_PRELOAD=./libbypass_ptrace.so ./anti_debug
```

Or we can do the same in gdb:

```bash
$ gdb -ex "set environment LD_PRELOAD=./libbypass_ptrace.so" ./anti_debug
```

Note the fancy syntax. This is required to set the `LD_PRELOAD` variable only for the program they are going to trace and not for themselves (`strace` or `gdb`) which may prevent them to work properly.

This is a pretty straightforward way to disable this anti-debug technique, however, it’s also very easy to circumvent. The program just needs to call the syscall directly, instead of using the libC wrapper. In that case, there is no function involved, so nobody can hook any library on it using `LD_PRELOAD`.

In those cases, the researcher needs to find the part of the program where the debugger is detected and either remove it (for instance, writing `nop` s where the check is done) or skip it during debug (forcing the program counter to the instruction after the check, for example), either manually or using a debugger script, which is very useful in these kinds of situations.

This is a version of the previous program calling the `ptrace(PTRACE_TRACEME)` syscall directly from ASM using inline ASM.

```c
#include <stdio.h>

int main () {
  int r = 0;
  
  __asm__ volatile (
		    "movq $101, %%rax;"  // Load the ptrace syscall number
		    "movq $0, %%rdi;"    // Request: PTRACE_TRACEME (0)
		    "movq $0, %%rsi;"    // PID: 0
		    "movq $0, %%rdx;"    // Addr: 0
		    "movq $0, %%r10;"    // Data: 0
		    "syscall;"           // Syscall
		    : "=a" (r)           // Output: value of rax goes into the C variable 'r'
		    :                    // No input variables mapped inside the asm template
		    : "rcx", "r11", "rdi", "rsi", "rdx", "r10", "memory" // Clobber list
		    );
  
  if (r) {
    printf ("Debugger detected. Aborting\n");
    return -1;
  }
  printf ("Programs run normally\n");
  return 0;	    
}
```

> **TECHNIQUE:** Direct system call invocation (`PTRACE_TRACEME`)  
>   
> *Antidebug*  
>   
> Use direct system call invocation to avoid function hijacking using `LD_PRELOAD` technique

In those cases, the researcher needs to find the part of the program where the debugger is detected and either remove it (for instance, writing `nop` s where the check is done) or skip it during debug (forcing the program counter to the instruction after the check, for example), either manually or using a debugger script, which is very useful in these kinds of situations.

This is a regular syscall in inline asm. `rax` will contain the system call, which, for `ptrace`, is 101. Then, `rdi`, the first parameter, shall contain the operation, `PTRACE_TRACEME`, whose value is zero. All other parameters shall be set to zero. Actually, `rdx` and `r10` are ignored by the syscall when `PTRACE_TRACEME` is used, so we could just avoid the initialization, but let’s write the code for the complete `ptrace` syscall so you can reuse it with commands that require all four parameters.

> **gcc inline asm**  
>   
> `gcc` allows us to inject ASM code directly into our C program using `__asm__`, which has a somewhat unintuitive syntax. Basically, you write the ASM as a string that will be passed to the assembler directly, including the assembly code you want to generate. Then follows three colons. The first one allows us to map registers to output variables for the ASM code. In the example above, `"=a" (r)` means map register `RAX` (that’s the `=a`) to the C variable `r`. Then, after the second colon, we can define any parameter we want to feed into the ASM in a similar way. In this case, there is no input parameter, so we leave that part empty. Finally, the last colon allows us to indicate which registers are clobbered by the code.  
>   
> What’s that clobbering about? Well, what happens is that the ASM code will be passed directly to the assembler so the compiler has no clue of what it does. For example, which registers it modifies. This last part of the command allows us to tell the compiler: Hey look!, this code here will change all those registers, please take this into account for the code you’re going to generate around this ASM block or any optimization you’re planning to do. If you’re curious on how to use `__asm__`, there are pretty good online resources explaining the syntax. It takes a while to get used to it, but it’s indeed a very useful skill to have under your sleeve.  
>   
> Note that you can call a syscall directly using the libC `syscall` wrapper, but in that case, you’re calling a function, and therefore the `LD_PRELOAD` trick can be used on the `syscall` wrapper itself.

If you now try to use the `LD_PRELOAD` trick, it won’t work. The solution to disable the anti-debug check is now to find a suitable point in the binary code to patch the program so the check never happens. In other words, the researcher has to disable the check or remove the checking code, whatever terminology you prefer. This can be done in many different ways.

\[END OF PART I of CHAPTER 1\]

* * *

*Original post by* [*pico*](https://forum.0x00sec.org/u/pico?ref=0x00sec.org)*, from the* [*0x00sec forum*](https://forum.0x00sec.org/t/lbofs-debugging-and-anti-debugging-fun-with-ptrace-i/907?ref=0x00sec.org)*.*
