---
title: Back Button
source: https://www.rapid7.com/blog/post/ve-cve-2026-113805-cve-2026-113806-cve-2026-113807-cloud-inventory-scanworkx
source_host: www.rapid7.com
clip_date: 2026-12-23T17:29:22+08:00
trace_id: 666a2a99-0894-470e-9918-75e911a4a01c
content_hash: 2495069a30adf236619e7f5c19eb316598b104c0426f955b1240b0fe19944f85
status: synced
tags: []
series: null
feed_source: Rapid7 Blog
ai_summary: null
ai_summary_style: null
images_status:
  total: 10
  succeeded: 10
  failed_urls: []
notion_page_id: 43f75244-d011-8178-bfce-c9e32c14bae4
ioc:
  cves:
    - CVE-2026-113805
    - CVE-2026-113806
    - CVE-2026-113807
  cwes: []
  hashes: []
  domains: []
  tools: []
  techniques: []
---

## Overview

While performing continuous red-teaming exercises through [Vector Command](https://www.rapid7.com/services/continuous-red-team-service), [Rapid7 Intelligence](https://www.rapid7.com/research) discovered three vulnerabilities in the [ScanWorkX](https://scanworkx.com/) software: an unauthenticated deserialization leading to RCE, an unauthenticated arbitrary file write, and an unauthenticated directory read.

![Rapid7](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/10/f89feb53c668b828.svg)

### Product description

ScanWorkX is a barcode-driven warehouse solution to help facilitate production picking operations.

### Impact

The main deserialization vulnerability allows for an unauthenticated attacker to submit a crafted packet to the ScanWorkX service running on port 20001 to trigger code execution in the context of the service account running the ScanWorkX service on the host. Additionally, the file write vulnerability allows an unauthenticated attacker to write any arbitrary file type to the server. The directory read also allows unauthenticated attackers to list directory contents on the server.

### Credit

This vulnerability was discovered by Jared Carpenter, Security Consultant at Rapid7, and is being disclosed in accordance with [Rapid7's vulnerability disclosure policy](https://www.rapid7.com/security/disclosure/).

## Technical analysis

### CVE-2026-113805: Deserialization via ‘GetLabelArchive’ function leading to potential RCE

Root cause: The <LabelArchive> handler deserializes attacker-controlled bytes with BinaryFormatter, an inherently unsafe serializer, with no type restriction and no authentication. The dispatcher routes to it by element name alone, so the sink is pre-authentication.

#### Relevant decompiled code

A crafted XML document structure can be submitted to the ScanWorkX service running on port 20001. A user can include a serialized payload in the XML document’s body targeting the label archive loading functionality. The submitted XML document containing the serialized payload flows through three functions across two assemblies: the network dispatcher in Listener.dll, and the archive loader plus its deserialization helper in AXInterface.dll. Each is shown separately below.

##### 1\. Listener.dll — NetworkListener.Listener.GetLabelArchive(XmlDocument)

```csharp
private XmlDocument GetLabelArchive(XmlDocument requestDoc)
{
    XmlElement xmlElement = requestDoc.GetElementsByTagName("LabelArchive")[0] as XmlElement; // [1]
SerializeLabelData serializeLabelData = LabelArchive.Load(xmlElement.InnerText); // [2]
return requestDoc;
}
```

At \[1\], the handler pulls the attacker-supplied inner text of the <LabelArchive> element straight out of the request. At \[2\], it passes that text into LabelArchive.Load.

##### 2\. AXInterface.dll — AXInterface.LabelArchive.Load(string)

```csharp
public static SerializeLabelData Load(string serializedData) // [3]
{
return (SerializeLabelData)StringToObject(serializedData);                                  
}
```

At \[3\], Load is a thin pass-through. It forwards the attacker string directly to StringToObject and casts the result, adding no validation of its own.

##### 3\. AXInterface.dll — AXInterface.LabelArchive.StringToObject(string)

```csharp
public static object StringToObject(string base64EncodedValue)
{
byte[] array = Convert.FromBase64String(base64EncodedValue); // [4]                             
using MemoryStream memoryStream = new MemoryStream(array, 0, array.Length);
    memoryStream.Write(array, 0, array.Length);
    memoryStream.Position = 0L;
return new BinaryFormatter().Deserialize(memoryStream); // [5] <-- SINK                                
}
```

At \[4\], StringToObject base64-decodes the attacker string into a byte array and wraps it in a MemoryStream. At \[5\], those attacker-controlled bytes are handed to BinaryFormatter().Deserialize with no SerializationBinder or type restriction. The object graph is instantiated from attacker data, triggering a gadget chain and remote code execution as the service account.

Vulnerability flow below:

![image6.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d09924ae20145bec.png)

![image7.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b3d55b776916dc27.png)

![image4.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/fa7587ad3347e34d.png)

### CVE-2026-113806: Arbitrary file write via ‘DropLabelFile’ function

Root cause: The <DropLabel> handler writes a file to a fully attacker-controlled path with fully attacker-controlled contents, with no authentication and no validation or canonicalization of the destination path (no base-directory restriction, no traversal check, no extension enforcement).

#### Relevant decompiled code

```csharp
// NetworkListener.Listener.DropLabelFile(XmlDocument)
string innerText  = (requestDoc.GetElementsByTagName("DropLabel")[0] as XmlElement).InnerText;   // [1]
string[] contents = (requestDoc.GetElementsByTagName("Contents")[0] as XmlElement)
                        .InnerText.Split('\n'); // [2]                                                
File.WriteAllLines(innerText, contents); // [3]
bool created = File.Exists(innerText); // [4]                                                           
// response reflects "Label drop file created" / "Error in label drop file creation"
```

At \[1\], the handler reads the destination path verbatim from the <DropLabel> element, the full path and filename are attacker-controlled, with no directory prefix or extension forced by the server. At \[2\], it reads the <Contents> element and splits it on \\n to form the file body. At \[3\], File.WriteAllLines writes that body to the attacker-supplied path (the sink) with no path validation. At \[4\], the handler calls File.Exists on the same path and reflects the result back to the client ("Label drop file created" / "Error in label drop file creation"), giving the attacker direct success/failure feedback.

Content-fidelity note: the Split(\\n\\) at \[2\] combined with File.WriteAllLines at \[3\] re-joins lines with CRLF and appends a trailing newline, and the XML/UTF-8 transport cannot carry raw binary; this is therefore a reliable arbitrary text-file write, not a byte-exact binary write.

Vulnerability flow below:

### CVE-2026-113807 - Directory Listing via ‘GetIconFiles’ Function

Root cause: The <GetIconFiles> handler lists a fully attacker-controlled directory and returns the file names to an unauthenticated client, with no authentication and no restriction on which directory may be listed.

#### Relevant decompiled code

```csharp
private XmlDocument GetIconFiles(XmlDocument requestDoc)
{
    XmlElement xmlElement = requestDoc.GetElementsByTagName("GetIconFiles")[0] as XmlElement;
string innerText = xmlElement.FirstChild.InnerText; // [1] attacker path
if (!string.IsNullOrEmpty(innerText) && Directory.Exists(innerText)) // [2] existence oracle
{
string[] files = Directory.GetFiles(innerText); // [3] enumerates files
string innerText2 = string.Join(";", list); // [4] names joined into response
xmlElement.InnerText = innerText2;
    }
return requestDoc;
}
```

At \[1\], the handler reads the attacker-supplied directory path from the first child of the <GetIconFiles> element. At \[2\] it guards the listing on Directory.Exists, and because the element's inner text is only rewritten when that check is true, this branch doubles as an existence oracle for arbitrary paths. At \[3\], Directory.GetFiles enumerates the top-level files of the attacker-chosen directory. At \[4\], each entry is reduced to its filename and the names are joined with; into the response, disclosing the directory listing to an unauthenticated client.

Vulnerability flow below:

## Exploitation

### Deserialization exploitation

-   **Exploitation technique:** Unauthenticated.NET BinaryFormatter deserialization using a public gadget chain (for example, ysoserial.net TypeConfuseDelegate) delivered base64-encoded in the <LabelArchive> element.
    
-   **Leveraged or bypassed mitigations:** No type filtering (SerializationBinder), no authentication, and no exception handling on the path; the sink is reached directly. Reliability note: many gadgets throw after the side effect fires, so a dropped connection is expected and not a failure; confirm out-of-band.
    
-   **Proof-of-Concept:** [deserialization.py](https://github.com/jcarpenter-r7/ScanWorkX-PoCs/blob/387329d039fe7f12ff821bd3350da24308ca0a0e/deserialization.py)
    

First, a ysoserial serialized payload is crafted to perform a nslookup command to a Collaborator URL.

![image3.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/8006a4ec79321fd3.png)

Using the crafted exploit with the serialized payload targets the vulnerable functionality:

![image8.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/015f4e5a3d196fc8.png)

And as a result, the nslookup command successfully executes.

![image5.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/09e4ec4834c43fd6.png)

### FileWrite exploitation

-   **Exploitation technique:** Single unauthenticated request supplying an absolute destination path (<DropLabel>) and text body (<Contents>); the service writes the file. Useful for planting a webshell in a web root, dropping a script into a startup or scheduled-task location, or overwriting an existing file. To obtain a native binary on disk, upload base64 text and decode server-side (for example via the deserialization RCE running certutil -decode).
    
-   **Leveraged or bypassed mitigations:** No authentication, no path canonicalization, no base-directory restriction, no traversal checks, and no extension checks. Constraint: text-only.
    
-   **Proof-of-Concept:** [file_write.py](https://github.com/jcarpenter-r7/ScanWorkX-PoCs/blob/387329d039fe7f12ff821bd3350da24308ca0a0e/file_write.py)
    

Using the developed exploit, the crafted XML body targets the DropLabel functionality to write content to a new file on the ScanWorkX host:

![image2.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/15b0cad835a59c00.png)

And upon execution, the file is successfully dropped on the targeted ScanWorkX host:

![image1.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/14fcacadf9d27bc7.png)

### DirRead exploitation

-   **Exploitation technique:** Single unauthenticated request supplying a target directory (<GetIconFiles><Dir>); the service returns file names. Used for pre-auth reconnaissance and as a path-existence oracle (and as an out-of-band confirmation channel for the file-write and RCE findings).
    
-   **Leveraged or bypassed mitigations:** No authentication and no restriction on the directory listed. Constraint: returns top-level file names only (no subdirectories, no recursion, no file contents).
    
-   **Proof-of-Concept:** [dir_list.py](https://github.com/jcarpenter-r7/ScanWorkX-PoCs/blob/387329d039fe7f12ff821bd3350da24308ca0a0e/dir_list.py)
    

Using the developed exploit the crafted XML body targets the GetIconFiles functionality to list the files in a targeted directory on the ScanWorkX host.

![image\_(11).png](https://www.rapid7.com/cdn/images/blt5726a11507f9aa87/6b2abe7dcf1af854cd2c8ad3/image_\(11\).png)

## Remediation

Apply the patch released by ScanWorkX in coordination with this disclosure.

## Disclosure timeline

-   **July 2026:** Issue discovered by Rapid7
    
-   **August 31, 2026:** Initial disclosure to Cloud Inventory
    
-   **August 31, 2026:**Details provided to Cloud Inventory
    
-   **October 23, 2026:**Cloud Inventory confirmed they could reproduce issue(s)
    
-   **December 22, 2026:**Public disclosure via publication of this blog post
