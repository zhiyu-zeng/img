---
title: Getting code execution on a Garmin nüvi 1340
source: https://noh.am/en/posts/garmin/
source_host: noh.am
clip_date: 2026-12-28T06:23:01+08:00
trace_id: dc3451b9-1286-416d-9f1e-12d660519867
content_hash: d47acb860a1e7d572cb1a9e4d8074520af264bd1baad514492436ae95926c960
status: synced
tags: []
series: null
feed_source: Noham·iOS逆向
ai_summary: null
ai_summary_style: null
images_status:
  total: 11
  succeeded: 11
  failed_urls: []
notion_page_id: 44375244-d011-81d2-ac4e-cd7fb6e88962
ioc: null
---

My grandpa had an old [Garmin nüvi 1340](https://support.garmin.com/fr-FR/?productID=63461&tab=topics) GPS. He couldn’t update the maps anymore, so he handed it over for me to tinker with:p

![garmin.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/bee2064b3cf02bcb.jpg)

![garmin.jpeg](https://noh.am/en/posts/garmin/garmin_hu_c13f1da8c71b4785.webp "The Garmin nüvi 1340")

The Garmin nüvi 1340

I wanted to make it play [Bad Apple](https://rule86.neocities.org/) and then run [Doom](https://fr.wikipedia.org/wiki/Doom). Before either of those was possible, however, I needed a way to run my own code on it. This post covers that first step: unpacking the firmware and reversing the `Ldr.bin` loader that lets the device execute code straight off an SD card.

The device is an `ARM926EJ-S` -based navigator with 64 MiB of `SDRAM` and a `480x272` `RGB565` display. As it still mounts as a normal USB storage device, the obvious approach is to examine the firmware. Download a `.gcd` package to see what’s inside and work out how the boot chain uses it. Let’s jump down the rabbit hole.

## The target

The first thing I did was plug it into my Mac and let USB and the filesystem tell me what I was dealing with:

```bash
% system_profiler SPUSBDataType 2>/dev/null
...
        Composite Device:
          Product ID: 0x23cc
          Vendor ID: 0x091e  (Garmin International)
          Version: 5.09
          Serial Number: 0000e12ea9f0
          Speed: Up to 12 Mb/s
          ...
            Media:
              nuvi Flash:
                Capacity: 3,9 GB (3 904 372 736 bytes)
                Removable Media: Yes
```

```bash
% diskutil info /dev/disk12
   Device Identifier:         disk12
   Device / Media Name:       nuvi Flash

   Volume Name:               GARMIN
   Mounted:                   Yes
   Mount Point:               /Volumes/GARMIN

   Content (IOContent):       None
   File System Personality:   MS-DOS FAT32
   Type (Bundle):             msdos
   Name (User Visible):       MS-DOS (FAT32)

   Disk Size:                 3.9 GB (3904372736 Bytes) (exactly 7625728 512-Byte-Units)
```

```bash
% tree /Volumes/GARMIN
/Volumes/GARMIN
├── autorun.inf
├── Garmin
│   └── GarminDevice.xml
├── GPX
│   ├── Archive
│   │   ├── .gpx files
│   └── Current.gpx
├── help
│   ├── Country
│   │   ├── .gml files
├── JPEG
│   ├── Garmin_Asia.jpg
│   ├── Garmin_Europe.jpg
│   ├── Garmin_USA.jpg
│   ├── Image 1.jpg
│   ├── Image 2.jpg
│   ├── Image 3.jpg
│   ├── Image 4.jpg
│   ├── Image 5.jpg
│   ├── Image 6.jpg
│   ├── Image 7.jpg
│   ├── Image 8.jpg
│   └── Image 9.jpg
├── Keyboards
│   ├── .kbd files
├── nuvi_drive.ico
├── Poi
│   ├── .gpi files
├── Reports
│   ├── mileage.csv
│   └── scores.bin
├── System Volume Information
│   └── IndexerVolumeGuid
├── Text
│   ├── .glx files
├── Vehicle
│   ├── .srf files
└── Voice
    ├── ...
    ├── Francais_European_.sum
    ├── Francais_European_.vpm
    ├── ...

48 directories, 3820 files
```

Inside `/Volumes/GARMIN/Garmin/GarminDevice.xml` I got the real identity of the unit:

Click to view the XML content

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Device
    xmlns="http://www.garmin.com/xmlschemas/GarminDevice/v2"
    xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.garmin.com/xmlschemas/GarminDevice/v2 http://www.garmin.com/xmlschemas/GarminDevicev2.xsd">
    <Model>
        <PartNumber>006-B0972-00</PartNumber>
        <SoftwareVersion>630</SoftwareVersion>
        <Description>nüvi 1340</Description>
    </Model>
    <Id>3777931760</Id>
    <RegistrationCode>KTLIKTK</RegistrationCode>
    <Unlock>
        <Code>KQDA37MEPMBHU82YWYUGTYEGS</Code>
    </Unlock>
    <Unlock>
        <Code>E9FH2JDZ9XBF95M2RSNKPVZKZ</Code>
    </Unlock>
    <Unlock>
        <Code>6KMB4CN7Y59TGVVCX9ZPF9UP4</Code>
    </Unlock>
    <Unlock>
        <Code>NVSQHE73X8BJHCNEK5S3AT522</Code>
    </Unlock>
    <Unlock>
        <Code>4HV5ZLTJG5LWKKFLALKJSL388</Code>
    </Unlock>
    <Unlock>
        <Code>WZL9MYNPCL45XVSZV3YPC38TG</Code>
    </Unlock>
    <Unlock>
        <Code>7PQCJ6ZEPZKCP98K22JS3MDSL</Code>
    </Unlock>
    <Unlock>
        <Code>36RNC88QS8XPKA4UGPYQDWXUJ</Code>
    </Unlock>
    <MassStorageMode>
        <DataType>
            <Name>GPSData</Name>
            <File>
                <Specification>
                    <Identifier>http://www.topografix.com/GPX/1/1</Identifier>
                    <Documentation>http://www.topografix.com/GPX/1/1/gpx.xsd</Documentation>
                </Specification>
                <Location>
                    <Path>GPX</Path>
                    <FileExtension>gpx</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
            <File>
                <Specification>
                    <Identifier>http://www.topografix.com/GPX/1/1</Identifier>
                    <Documentation>http://www.topografix.com/GPX/1/1/gpx.xsd</Documentation>
                </Specification>
                <Location>
                    <Path>GPX</Path>
                    <BaseName>Current</BaseName>
                    <FileExtension>gpx</FileExtension>
                </Location>
                <TransferDirection>OutputFromUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>LastKnownPosition</Name>
            <File>
                <Specification>
                    <Identifier>http://www.topografix.com/GPX/1/1</Identifier>
                    <Documentation>http://www.topografix.com/GPX/1/1/gpx.xsd</Documentation>
                </Specification>
                <Location>
                    <Path>GPX</Path>
                    <BaseName>Position</BaseName>
                    <FileExtension>gpx</FileExtension>
                </Location>
                <TransferDirection>OutputFromUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>BaseMaps</Name>
            <File>
                <Specification>
                    <Identifier>IMG</Identifier>
                </Specification>
                <Location>
                    <Path>.System</Path>
                    <BaseName>gmapbmap</BaseName>
                    <FileExtension>img</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>PreProgrammedMaps</Name>
            <File>
                <Specification>
                    <Identifier>IMG</Identifier>
                </Specification>
                <Location>
                    <Path>.System</Path>
                    <BaseName>gmapprom</BaseName>
                    <FileExtension>img</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>SupplementalMaps</Name>
            <File>
                <Specification>
                    <Identifier>IMG</Identifier>
                </Specification>
                <Location>
                    <Path>Map</Path>
                    <BaseName>gmapsupp</BaseName>
                    <FileExtension>img</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>NMaps</Name>
            <File>
                <Specification>
                    <Identifier>IMG</Identifier>
                </Specification>
                <Location>
                    <Path>Map</Path>
                    <FileExtension>img</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>cityXplorer</Name>
            <File>
                <Specification>
                    <Identifier>MMR</Identifier>
                </Specification>
                <Location>
                    <Path>Map</Path>
                    <FileExtension>mmr</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>TimeZoneMaps</Name>
            <File>
                <Specification>
                    <Identifier>IMG</Identifier>
                </Specification>
                <Location>
                    <Path>.System</Path>
                    <BaseName>gmaptz</BaseName>
                    <FileExtension>img</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>Loc8</Name>
            <File>
                <Specification>
                    <Identifier>LOC8</Identifier>
                </Specification>
                <Location>
                    <Path>.System</Path>
                    <BaseName>LOC8</BaseName>
                    <FileExtension>unl</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>Voices</Name>
            <File>
                <Specification>
                    <Identifier>VPM</Identifier>
                </Specification>
                <Location>
                    <Path>Voice</Path>
                    <FileExtension>vpm</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>VCTVoices</Name>
            <File>
                <Specification>
                    <Identifier>VCT</Identifier>
                </Specification>
                <Location>
                    <Path>Voice</Path>
                    <FileExtension>vpm</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>FTLImageVersion</Name>
            <File>
                <Specification>
                    <Identifier>VER</Identifier>
                </Specification>
                <Location>
                    <Path>.System</Path>
                    <BaseName>fs_image</BaseName>
                    <FileExtension>ver</FileExtension>
                </Location>
                <TransferDirection>InputOutput</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>CustomPOI</Name>
            <File>
                <Specification>
                    <Identifier>GPI0.0</Identifier>
                </Specification>
                <Location>
                    <Path>Poi</Path>
                    <FileExtension>gpi</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>Safety_Cameras_PROM_Provider_1</Name>
            <File>
                <Specification>
                    <Identifier>GPI</Identifier>
                </Specification>
                <Location>
                    <Path>Poi</Path>
                    <FileExtension>gpi</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>Scenic_Routes_Provider_1</Name>
            <File>
                <Specification>
                    <Identifier>GPI</Identifier>
                </Specification>
                <Location>
                    <Path>Poi</Path>
                    <FileExtension>gpi</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>Vehicle</Name>
            <File>
                <Specification>
                    <Identifier>SRF</Identifier>
                </Specification>
                <Location>
                    <Path>Vehicle</Path>
                    <FileExtension>srf</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>POIFeedback</Name>
            <File>
                <Specification>
                    <Identifier>FDBK</Identifier>
                </Specification>
                <Location>
                    <Path>.System/sqlite</Path>
                    <BaseName>local_poi</BaseName>
                    <FileExtension>db</FileExtension>
                </Location>
                <TransferDirection>OutputFromUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>StarRatings</Name>
            <File>
                <Specification>
                    <Identifier>STAR</Identifier>
                </Specification>
                <Location>
                    <Path>.System/sqlite</Path>
                    <FileExtension>db</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>UIStats</Name>
            <File>
                <Specification>
                    <Identifier>STTS</Identifier>
                </Specification>
                <Location>
                    <Path>.System/Logs</Path>
                    <BaseName>UIStats</BaseName>
                    <FileExtension>log</FileExtension>
                </Location>
                <TransferDirection>OutputFromUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>LanguageGuide</Name>
            <File>
                <Specification>
                    <Identifier>LEX</Identifier>
                </Specification>
                <Location>
                    <Path>Garmin/LEX_PKG</Path>
                    <FileExtension>ver</FileExtension>
                </Location>
                <TransferDirection>InputToUnit</TransferDirection>
            </File>
        </DataType>
        <DataType>
            <Name>ErrorShutdownReports</Name>
            <File>
                <Specification>
                    <Identifier>ERR_RPT</Identifier>
                </Specification>
                <Location>
                    <Path>.System/Diag/Shutdowns</Path>
                    <BaseName>shutdown</BaseName>
                    <FileExtension>log</FileExtension>
                </Location>
                <TransferDirection>OutputFromUnit</TransferDirection>
            </File>
        </DataType>
        <UpdateFile>
            <PartNumber>006-D0397-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_American_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0400-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Deutsch__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0401-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>20</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_European_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0399-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Italiano__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0402-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Espanol_European_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0405-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Svenska__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0404-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Dansk__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0408-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Portugues_European_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0406-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Nederlands__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0407-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Norsk__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0403-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Suomi__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0585-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Polski__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0582-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Cesky__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0584-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Magyar__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0398-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_British_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0409-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>20</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_Canadian_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0588-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Portugues_Brazilian_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0583-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Ellinika__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0580-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Flemish__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0863-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Chinese_Simplified_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0865-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Japanese__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0581-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Hrvatski__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0587-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Slovenscina__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0633-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Eesti__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0632-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Lietuviu__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0635-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Romana__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0586-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Russkiy__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0631-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Slovencina__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0636-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Turkce__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0634-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Bulgarian__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0637-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Srpski__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0860-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Chinese_Traditional_.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0870-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Korean__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0864-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Thai__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0861-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Taiwanese__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0862-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Cantonese__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0872-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Arabic__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0866-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Letzebuergesch__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0867-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Catala__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0869-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Afrikaans__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0871-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Hakka__.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0527-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Polish__Agata.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0378-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Nederlands__Claire.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0525-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_British_Daniel.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1273-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>20</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Nederlands_Belgie_Ellen.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0377-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>30</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_British_Emily.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0528-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>90</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_Canadien_Felix.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0524-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Svenska__Ingrid.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0382-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Espanol_European_Isabel.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0529-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Espanol_Americas_Javier.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0275-02</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>60</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_American_Jill.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0521-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>70</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_Canadien_Julie.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0376-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_Australian_Karen.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1312-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Pycckuu__Katerina.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0519-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>70</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_Australian_Lee.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0384-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Portuguese_European_Madalena.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D2473-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Arabic__Maged.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0523-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>40</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Dansk__Nanna.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0522-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Norsk__Nora.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0383-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Espanol_Americas_Paulina.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0385-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Portuguese_Brazilian_Raquel.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0530-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>50</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_European_Sebastian.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0381-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Italiano__Silvia.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0380-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Deutsch__Steffi.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D2474-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Greek__Tasos.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0526-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>English_American_Jack.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0379-00</PartNumber>
            <Version>
                <Major>1</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Francais_European_Virginie.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0531-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>20</Minor>
            </Version>
            <Path>Voice</Path>
            <FileName>Deutsch__Yannick.vpm</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0697-00</PartNumber>
            <Version>
                <Major>51</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>FranceCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0698-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>UKCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0699-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>NetherlandsCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0700-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>BeluxCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0759-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>PortugalSpainCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0760-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>ItalySloveniaCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0913-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Poi</Path>
            <FileName>NordicsCyclopsSample.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-F0057-01</PartNumber>
            <Version>
                <Major>4</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>gmapbmap.img</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D2838-32</PartNumber>
            <Version>
                <Major>20</Major>
                <Minor>25</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>gmapprom.img</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1074-00</PartNumber>
            <Version>
                <Major>37</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>gmaptz.img</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-B0482-01</PartNumber>
            <Version>
                <Major>5</Major>
                <Minor>50</Minor>
            </Version>
            <Path>.System/RemoteSW</Path>
            <FileName>006B048201.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-B0901-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>10</Minor>
            </Version>
            <Path>.System/RemoteSW</Path>
            <FileName>006B090100.GCD</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-B1257-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System/RemoteSW</Path>
            <FileName>006B125700.GCD</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1545-00</PartNumber>
            <Version>
                <Major>5</Major>
                <Minor>10</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>TrafficProvider.xml</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-B0630-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>30</Minor>
            </Version>
            <Path>.System/RemoteSW</Path>
            <FileName>006B063000.GCD</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1359-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>006D135900.gpi</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-B0972-00</PartNumber>
            <Version>
                <Major>6</Major>
                <Minor>30</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>GUPDATE.GCD</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0578-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>50</Minor>
            </Version>
            <Path>Vehicle</Path>
            <FileName>car_blue.srf</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0578-01</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>40</Minor>
            </Version>
            <Path>Vehicle</Path>
            <FileName>truck_blue.srf</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0578-02</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>40</Minor>
            </Version>
            <Path>Vehicle</Path>
            <FileName>euro_blue.srf</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0578-03</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>40</Minor>
            </Version>
            <Path>Vehicle</Path>
            <FileName>triangle_blue.srf</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-01</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-01.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-02</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-02.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-03</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-03.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-04</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-04.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-05</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>30</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-05.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-06</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>30</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-06.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-07</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>10</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-07.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0952-08</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>10</Minor>
            </Version>
            <Path>.System/ExtData</Path>
            <FileName>006-D0952-08.bin</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1622-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>20</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D162200.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-H0054-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>H005400.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1434-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>40</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D143400.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1660-00</PartNumber>
            <Version>
                <Major>5</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D166000.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1659-00</PartNumber>
            <Version>
                <Major>3</Major>
                <Minor>80</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D165900.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D2351-00</PartNumber>
            <Version>
                <Major>2</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D235100.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D0468-00</PartNumber>
            <Version>
                <Major>0</Major>
                <Minor>0</Minor>
            </Version>
            <Path>Garmin</Path>
            <FileName>D046800.zip</FileName>
        </UpdateFile>
        <UpdateFile>
            <PartNumber>006-D1122-00</PartNumber>
            <Version>
                <Major>5</Major>
                <Minor>60</Minor>
            </Version>
            <Path>.System</Path>
            <FileName>Locales.xml</FileName>
        </UpdateFile>
    </MassStorageMode>
    <Extensions>
        <DeviceExtension
            xmlns="http://www.garmin.com/xmlschemas/GarminDeviceExtensions/v2" xsi:schemaLocation="http://www.garmin.com/xmlschemas/GarminDeviceExtensions/v2 http://www.garmin.com/xmlschemas/GarminDeviceExtensionv2.xsd">
            <Ifix>646414265</Ifix>
            <ActiveItem>
                <Name>Voice</Name>
                <Location>
                    <Path>/Voice</Path>
                    <BaseName>Francais_European_Virginie</BaseName>
                    <FileExtension>vpm</FileExtension>
                </Location>
            </ActiveItem>
            <ActiveItem>
                <Name>Vehicle</Name>
                <Location>
                    <Path>Vehicle</Path>
                    <BaseName>car_blue</BaseName>
                    <FileExtension>srf</FileExtension>
                </Location>
            </ActiveItem>
            <ActiveItem>
                <Name>Keyboard</Name>
                <Location>
                    <Path>Keyboards</Path>
                    <BaseName>fr_FR</BaseName>
                    <FileExtension>kbd</FileExtension>
                </Location>
            </ActiveItem>
        </DeviceExtension>
        <Eulas
            xmlns="http://www.garmin.com/xmlschemas/Eula/v1" xsi:schemaLocation="http://www.garmin.com/xmlschemas/Eula/v1 http://www.garmin.com/xmlschemas/Eulav1.xsd">
            <Eula>
                <PartNumber>006-h0061-00</PartNumber>
                <Version>
                    <Major>2</Major>
                    <Minor>60</Minor>
                </Version>
                <Acknowledged>true</Acknowledged>
            </Eula>
            <Eula>
                <PartNumber>006-H0061-05</PartNumber>
                <Version>
                    <Major>2</Major>
                    <Minor>40</Minor>
                </Version>
                <Acknowledged>true</Acknowledged>
            </Eula>
        </Eulas>
        <LanguageExtension
            xmlns="http://www.garmin.com/xmlschemas/Language/v1" xsi:schemaLocation="http://www.garmin.com/xmlschemas/Language/v1 http://www.garmin.com/xmlschemas/Languagev1.xsd">
            <Language>fr_FR</Language>
        </LanguageExtension>
    </Extensions>
</Device>
```

| Item | Value |
| --- | --- |
| Model | nüvi 1340 |
| `SKU` | `006-B0972-00` |
| `HWID` | `0972` (`0x03CC`) |
| Software | `6.30` (`0x0276`) |
| Unit ID | `3777931760` (`0xE12EA9F0`) |

Those values match the About page in the settings:

![IMG\_2831.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/95f4b45171dfd0b0.png)

![IMG\_2831.png](https://noh.am/en/posts/garmin/IMG_2831_hu_333e7320a60db659.webp "About page in the nüvi 1340 settings")

![IMG\_2832.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d268b3f2ebaf2ac1.png)

About page in the nüvi 1340 settings

![IMG\_2832.png](https://noh.am/en/posts/garmin/IMG_2832_hu_2826ef52dec175a.webp "Software version in the nüvi 1340 settings")

Software version in the nüvi 1340 settings

Garmin provides an [official updating tool](https://www8.garmin.com/support/download_details.jsp?id=591) for downloading the matching firmware, but I didn’t bother using it since the files are backed up by the [gmaptool.eu](https://www.gmaptool.eu/en/content/nuvi) community. The website lists `nuvi13xxand14xxseries_GCDFile__630.gcd`, which is the matching firmware installed on my device.

```text
https://download.garmin.com/software/nuvi13xxand14xxseries_GCDFile__630.gcd
```

Funny enough, the device already had the same firmware sitting in `.System/GUPDATE.GCD` (same `sha256` hash). I only found out about the `.System` folder after I started digging into the `GCD` format..

Here is what that hidden folder actually contains:

```bash
% tree /Volumes/GARMIN/.System
/Volumes/GARMIN/.System
├── 006D135900.gpi
├── Diag
│   ├── 3777931760.csv
│   ├── EventLogs
│   │   ├── 000002C9.txt
            ...
│   ├── FT.bin
│   ├── GarminError.xml
│   ├── Shutdowns
│   │   ├── 20190428_152046_Data Abort.html
            ...
│   │   └── shutdown.log
│   └── sys_log1.bin
├── EULA
│   ├── ...
│   ├── French
│   │   ├── navteq.htm
│   │   └── Traffic_Service.htm
│   └── ...
├── ExtData
│   ├── 006-D0952-05.bin
│   ├── 006-D0952-06.bin
│   ├── 006-D0952-07.bin
│   └── 006-D0952-08.bin
├── fs_image.ver
├── gmapbmap.img
├── gmapbmap.sum
├── gmapprom.gma
├── gmapprom.img
├── gmapprom.sum
├── gmapprom.unl
├── gmaptz.img
├── gmaptz.sum
├── GUPDATE.GCD
├── Locales.xml
├── Logs
│   ├── bin
│   ├── dbg
│   ├── gpx
│   ├── nme
│   ├── per
│   └── snr
├── prodkey.bin
├── prodkeyEU.bin
├── RemoteSW
│   ├── 006B048201.BIN
│   ├── 006B063000.GCD
│   └── 006B090100.GCD
├── sqlite
│   ├── local_poi.db
│   ├── mlg_history.db
│   ├── system.db
│   └── temp
└── TrafficProvider.xml

50 directories, 115 files
```

I then backed up the whole volume to a local folder before touching anything, at 521KB/s, it took quite a while:(

## What’s actually inside

Before getting lost in the firmware, I wanted a rough idea of the hardware I was targeting. I didn’t even have to open my own unit first (even though I did open mine, I didn’t remove the shields): the FCC filing for FCC ID `IPH01554` is public and includes internal photos of the board, over at [fccid.io/IPH01554](https://fccid.io/IPH01554/) (dated May 7, 2009, I was 3 years old at the time).

![IMG\_2548.jpeg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b6bfde1abab7cc42.jpg)

![IMG\_2548.jpeg](https://noh.am/en/posts/garmin/IMG_2548_hu_92e7843b3b3f1f59.webp "My nüvi 1340, opened up")

My nüvi 1340, opened up

The main compute board holds the Garmin/ST system-on-chip, the `SDRAM` and the flash:

![fcc-teardown-main.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/42720641d1ef1a58.jpg)

![fcc-teardown-main.jpg](https://noh.am/en/posts/garmin/fcc-teardown-main_hu_a7dd18817476ef25.webp "FCC internal photo of the main board: Garmin/ST 590-00045-01 SoC, Hynix HY5MS786BL SDRAM and Samsung KMAG6000M-B998 moviNAND")

FCC internal photo of the main board: Garmin/ST 590-00045-01 SoC, Hynix HY5MS786BL SDRAM and Samsung KMAG6000M-B998 moviNAND

The SoC is marked `Garmin / STMicroelectronics 590-00045-01`, with `ARM` printed under it, and sits next to a Hynix `HY5MS786BL` `SDRAM` and a Samsung `KMAG6000M-B998` `moviNAND` flash. The GPS receiver is on the other side of the board, inside the RF shield: an STMicroelectronics `STA5620C`.

![fcc-teardown-rf.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/11eefa643af0b172.jpg)

![fcc-teardown-rf.jpg](https://noh.am/en/posts/garmin/fcc-teardown-rf_hu_c4d56b33b3acc3aa.webp "FCC internal photo of the RF side with the STMicroelectronics STA5620C GPS receiver")

FCC internal photo of the RF side with the STMicroelectronics STA5620C GPS receiver

The battery is a Garmin `361-00019-12` Li-ion pack rated 3.7 V, 1.25 Ah, 4.63 Wh, and there is an internal speaker next to it:

![fcc-teardown-battery.jpg](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/2edfffc29e2c97ea.jpg)

![fcc-teardown-battery.jpg](https://noh.am/en/posts/garmin/fcc-teardown-battery_hu_559c9103616aa8c1.webp "FCC internal photo showing the Garmin 361-00019-12 battery and the internal speaker")

FCC internal photo showing the Garmin 361-00019-12 battery and the internal speaker

Putting the FCC photos together with the software side gave me this list:

| Part | What it is |
| --- | --- |
| SoC | Garmin / STMicroelectronics `590-00045-01` |
| CPU core | `ARM926EJ-S` |
| RAM | Hynix `HY5MS786BL`, 64 MiB mobile `SDRAM` |
| Flash | Samsung `KMAG6000M-B998` `moviNAND` |
| GPS | STMicroelectronics `STA5620C` |
| Display | 4.3" `480x272` RGB565 TFT, resistive touch (`WD-F4827V0`) |
| Touch | PMIC ADC/touch controller on I2C0 at address `0x48` |
| Audio | MSP0 I2S to I2C codec at `0x46` to internal speaker amplifier |
| Battery | Garmin `361-00019-12`, 3.7 V, 1.25 Ah, 4.63 Wh |
| Speaker | internal mono speaker |

The SoC package only says `ARM`; the exact CPU core came from the `GCD` code. Disassembling the firmware showed `ARMv5TE` instructions and `CP15` system-register accesses, and the CPU setup in the stock code matches an `ARM926EJ-S`, that is how I (helped by a LLM) identified the CPU as an `ARM926EJ-S`.

## Inside the GCD

A `.gcd` is a flat [tag/length/value](https://en.wikipedia.org/wiki/Type%E2%80%93length%E2%80%93value) (`TLV`) stream with no global header and no alignment between records:

![gcd\_tlv.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/d963b1fdc2214426.png)

![gcd\_tlv.png](https://noh.am/en/posts/garmin/gcd_tlv_hu_48fb055167a19b2a.webp "GCD TLV structure")

GCD TLV structure

I used [gcd-parser](https://git.mbirth.uk/python/gcd-parser), a tool created by the [gpspassion](http://www.gpspassion.com/) community, to parse it. The parser output is a list of `TLV` records, each with a tag, offset, length and description. The tags are:

| Tag | Meaning |
| --- | --- |
| `0x0001` | Checksum rectifier (one byte) |
| `0x0002` | Padding |
| `0x0003` | Part-number blob |
| `0x0005` | Copyright string |
| `0x0006` | Block-type-7 format definition |
| `0x0007` | Binary descriptor |
| payload type | Binary payload; the `GCD` component type |
| `0xFFFF` | End of file |

The binary descriptors use fields such as `0x100A` for the component type, `0x2015` for the length, `0x1009` for the device `HWID` and `0x100D` for the firmware version. Here is the parser output for the `nuvi13xxand14xxseries_GCDFile__630.gcd` firmware:

```bash
gcd-parser % ./gcdstruct.py ../nuvi13xxand14xxseries_GCDFile__630.gcd
Opening ../nuvi13xxand14xxseries_GCDFile__630.gcd
#000: TLV Type 0001 at 0x8, 1 Byte - Checksum rectifier
#001: TLV Type 0002 at 0xd, 21 Bytes - Padding
#002: TLV Type 0003 at 0x26, 9 Bytes - Part number?
#003: TLV Type 0005 at 0x33, 55 Bytes - Copyright notice
#004: TLV Type 0001 at 0x6e, 1 Byte - Checksum rectifier
#005: TLV Type 0002 at 0x73, 3977 Bytes - Padding
#006: TLV Type 0001 at 0x1000, 1 Byte - Checksum rectifier
#007: TLV Type 0006 at 0x1005, 10 Bytes - Block Type 7 format definition
  - Field list: 100a 2015 1009 100d 5003
#008: TLV Type 0007 at 0x1013, 10 Bytes - Binary descriptor
  - Field 1 (100a):           Block type: 0x0008 / 8
  - Field 2 (2015):        Binary length: 421692 Bytes
  - Field 3 (1009):         Device hw_id: 0x03cc / 972 (nuvi 13xx/14xx)
  - Field 4 (100d):     Firmware version: 0x0276 / 630
#009: TLV Type 0008 at 0x1021, 65280 Bytes - Binary Region 0C (boot.bin)
 + 6 more (421692 Bytes total payload)
#016: TLV Type 0006 at 0x67f79, 14 Bytes - Block Type 7 format definition
  - Field list: 000b 000a 100a 2015 1009 100d 5003
#017: TLV Type 0007 at 0x67f8b, 12 Bytes - Binary descriptor
  - Field 1 (000b): Reset/Downgrade flag: 0x0000 / 0
  - Field 2 (000a):       XOR flag/value: 0x0000 / 0
  - Field 3 (100a):           Block type: 0x02bd / 701
  - Field 4 (2015):        Binary length: 9340160 Bytes
  - Field 5 (1009):         Device hw_id: 0x03cc / 972 (nuvi 13xx/14xx)
  - Field 6 (100d):     Firmware version: 0x0276 / 630
#018: TLV Type 02bd at 0x67f9b, 65280 Bytes - Binary Region 0E (fw_all.bin)
 + 143 more (9340160 Bytes total payload)
#162: TLV Type 0001 at 0x9506db, 1 Byte - Checksum rectifier
#163: TLV Type 0006 at 0x9506e0, 14 Bytes - Block Type 7 format definition
  - Field list: 000b 000a 100a 2015 1009 100d 5003
#164: TLV Type 0007 at 0x9506f2, 12 Bytes - Binary descriptor
  - Field 1 (000b): Reset/Downgrade flag: 0x0000 / 0
  - Field 2 (000a):       XOR flag/value: 0x0000 / 0
  - Field 3 (100a):           Block type: 0x057f / 1407
  - Field 4 (2015):        Binary length: 6781744 Bytes
  - Field 5 (1009):         Device hw_id: 0x03cc / 972 (nuvi 13xx/14xx)
  - Field 6 (100d):     Firmware version: 0x0276 / 630
#165: TLV Type 057f at 0x950702, 65280 Bytes - Binary Region 7f (resources)
 + 103 more (6781744 Bytes total payload)
#269: TLV Type 0001 at 0xfc83d2, 1 Byte - Checksum rectifier
#270: TLV Type ffff at 0xfc83d7 - EOF marker

Checksum validation:
TLV0001 at 0x8: dc (expected: dc) = OK
TLV0001 at 0x6e: 4b (expected: 4b) = OK
TLV0001 at 0x1000: 64 (expected: 64) = OK
TLV0001 at 0x9506db: b7 (expected: b7) = OK
TLV0001 at 0xfc83d2: 11 (expected: 11) = OK
☑ ALL CHECKSUMS VALID.
```

![gcd\_file.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/9e8babdd1315b9f7.png)

![gcd\_file.png](https://noh.am/en/posts/garmin/gcd_file_hu_a0727cfd282cbbc8.webp "GCD file structure")

GCD file structure

Extracting the payloads is just as painless:

```bash
gcd-parser % ./gcddump.py ../nuvi13xxand14xxseries_GCDFile__630.gcd output
Opening ../nuvi13xxand14xxseries_GCDFile__630.gcd
Dumping to output
0x100a
0x2015
0x1009
0x100d
0x000b
0x000a
0x100a
0x2015
0x1009
0x100d
0x000b
0x000a
0x100a
0x2015
0x1009
0x100d

gcd-parser % ls | grep output
output_0008_1021.bin
output_02bd_67f9b.bin
output_057f_950702.bin
output.rcp
```

Three files were extracted from the `GCD`: `boot.bin` (the X-Loader and boot block), `fw_all.bin` (the main application) and `resources` (fonts, images, sounds).

| `GCD` record | Type | Extracted file | Role |
| --- | --- | --- | --- |
| `#9` | `0x0008` | `output_0008_1021.bin` | `boot.bin` / X-Loader + boot block |
| `#18` | `0x02BD` | `output_02bd_67f9b.bin` | `fw_all.bin` main application |
| `#165` | `0x057F` | `output_057f_950702.bin` | resources |

### boot.bin is two images glued together

At first glance, `boot.bin` looks like a single binary payload. The `GCD` firmware container treats it as one too, labelling it `#9`. But looking at its contents reveals something more interesting: it is actually two independently linked programs placed one after the other. The first part, covering the first `0x28000` bytes, is the X-Loader. It contains the entry point, the `update.txt` parser (which I’ll cover later), the command handlers, and the strings and tables used by the SD card updater. Immediately after it, at offset `0x28000`, begins a second program: the resident boot block, which contains the code responsible for loading the firmware during startup, along with its own message table.

```text
file offset   runtime address   content
0x00000       0x00060000        X-Loader (entry at +0x10)
0x28000       0x00088000        resident boot block
0x66F3C       0x000C6F3C        end of the payload
```

In other words, the two programs occupy consecutive regions of memory. The X-Loader starts at `0x60000`, and the resident boot block starts immediately after it, at `0x28000 + 0x60000 = 0x88000`.

I didn’t find an explicit marker separating the two. Instead, the clue came from the resident boot block itself. Its first few words form a small header containing absolute memory addresses. In particular, the words at file offsets `0x2800C` and `0x28010` contain `0x00088010` and `0x000C64E8`. These addresses are useful because they reveal where the second program expects to live in memory. Subtracting its presumed base address, `0x88000`, gives offsets `0x10` and `0x3E4E8` within the second image. Both pointers therefore make sense if the resident boot block starts at `0x88000`.

That also explains the boundary between the two images: `0x60000 + 0x28000 = 0x88000`. The two programs were linked for consecutive memory regions and can therefore be loaded together as a single binary.

There is also a small header at the very beginning of the combined image. Unlike the resident boot block’s header, this one belongs to the entire `boot.bin` payload:

```css
0000000002 00 00 EAB #0x10          ; skip the header and jump to the entry point
0000000436 6F 0C 00.word 0x000C6F36 ; trailer address
00000008AC 76 08 00.word 0x000876AC ; HWID address
0000000CAE 76 08 00.word 0x000876AE ; version address
000000100C 80 A0 E1MOV r8, r12      ; entry point of the X-Loader
```

![boot\_header.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/5c531a7083a4d378.png)

![boot\_header.png](https://noh.am/en/posts/garmin/boot_header_hu_11bfb383cfb2658f.webp "boot.bin header")

boot.bin header

The first word is the entry branch: `B #0x10` skips the 12-byte header and lands on `MOV R8, R12` at file offset `0x10`. The other three words are absolute addresses and only make sense with the image based at `0x60000`:

-   `0x000C6F36` is `0x60000 + 0x66F3C - 6`, the runtime address of the six-byte trailer (`5A A5 FF FF FF FF`) at the end of the full file.
-   `0x000876AC` and `0x000876AE` point to the 16-bit little-endian `HWID` (`0x03CC`) and version (`0x0276`) in the X-Loader’s tail. Their file offsets are `0x276AC` and `0x276AE`, just below the `0x28000` boundary.

Here is the final layout of `boot.bin`:

![boot\_layout.png](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/b5c9e4a0fc98ebc9.png)

![boot\_layout.png](https://noh.am/en/posts/garmin/boot_layout_hu_ff7ebba589a18f88.webp "boot.bin layout")

boot.bin layout

### fw_all.bin is the main application

The `0x02BD` main application (`fw_all.bin`) is the full Garmin app that runs on the device once it boots: GUI, navigation, GPS, SQLite metadata, fonts and media. I only went deep enough into it to find the SD loader path.

## The SD-card loader

Here’s the part I genuinely did not expect: I did not have to invent the code execution path from scratch. There is a long [GPSPower thread](https://www.gpspower.net/garmin-receivers-firmwares/236873-running-programs-sd-nuvi.html) spanning 2011 to 2022 about “Running programs from SD on nuvi”. The short version is that Garmin’s `boot.bin` /ramloader can be renamed `Ldr.bin`, placed on an SD card alongside an `update.txt` script, and picked up by the device during boot. It is a service mechanism built into the firmware, most likely intended for factory servicing and firmware updates.

The card layout is:

```text
SD/
└── Garmin/
    └── Updater/
        └── 0972/
            ├── Ldr.bin
            ├── update.txt
            ├── last_id.bin
            └── update.log
```

`0972` is the four-digit representation of the device’s `HWID` I found earlier. The firmware does not use a hard-coded directory: the X-Loader obtains the drive number and hardware ID at runtime, then formats the updater path using:

```c
sprintf(dir, "%u:%s%04u/", drive, "/Garmin/Updater/", hwid);
```

On the nüvi 1340, the SD card is drive `1:` and internal storage is `0:`. The boot-time loader and the X-Loader updater both use this device-specific directory to locate their files.

I wanted to verify the forum claims in the binary so I loaded the X-Loader into IDA and traced the boot path. The resident boot block checks for the presence of `Ldr.bin` on the SD card, loads it into memory, and jumps to its entry point. The X-Loader then looks for `update.txt`, parses it, and executes the commands in order.

### The update-script runner

The X-Loader contains the script interpreter at `0x800197A4` in my IDA database, with the X-Loader image loaded at `0x80000000` (the runtime base is `0x60000`). It constructs the updater directory from the drive number and `HWID`, opens `update.txt`, and creates `update.log`.

The runner processes the script one line at a time. Each line is read into memory, converted to the representation used by the command parser, and split in place on commas.

The main loop is essentially:

```c
dir = format("%u:/Garmin/Updater/%04u/", drive, hwid);

if (!open(dir + "update.txt", &script))
    return;

log = create(dir + "update.log");
write_log_header(log, unit_id, hwid);

while ((line = read_line(script)) != NULL) {
    argc = split_command_line(line, argv, 6);

    if (argc <= 0) {
        log_error(log, "Invalid line");
        continue;
    }

    if (is_deferred_command(argv, argc)) {
        queue_command(line, argc, argv);
        continue;
    }

    result = update_cmd_dispatch(log, drive, argc, argv);
    log_result(log, result);       // "Success" or "Error"
    sleep_ms(500);
}

close(script);
write_last_id_file_if_enabled(dir);
close(log);

for (node = deferred_commands; node; node = node->next) {
    update_cmd_dispatch(log, drive, node->argc, node->argv);
    free(node);
}
```

The runner also writes useful diagnostics to `update.log`: a header containing the software version and device identifiers, a `Parsing "..."` entry for each line, and a `Success`, `Error`, or `Error: Invalid line` result. The script keeps processing the next line even if there are ordinary command failures, which makes iterating on payloads a lot less painful than I expected.

### The command dispatcher

The dispatcher implements the following command set (they were first documented in the GPSPower thread):

| Command | Arguments | What it does |
| --- | --- | --- |
| `rrgn` | `<region>,<path>` | Read a flash region to a file on the card |
| `xrgn` | `<region>,<path>` | Write a card file to a flash region |
| `ergn` | `<region>` | Erase a flash region |
| `copy` | `<src>,<dst>` | Copy one file |
| `copydir` | `<src>,<dst>` | Copy a directory recursively |
| `del` | `<path>` | Delete a file, directory or wildcard |
| `fftl` | `0,<path>` | Write the FTL/filesystem region through a special path |
| `chksum` | `<file>` or `<folder>,<pattern>` | Write a `.sum` checksum file |
| `refresh` | `factory\|start\|stop` | Perform the factory refresh operation, or invoke the corresponding start/stop handlers |
| `write_last_id` | `0` or `1` | Enable or disable the `last_id.bin` marker |
| `reboot` | —   | Reboot the device |
| `copy_image` | `<source>` | Transfer a firmware image; erases regions `0x0E` and `0x10` first |

> Note: `xrgn` explicitly refuses to write to regions `5`, `0xC`, `0xD`, `0x2B` and `0x30`. The region `16` is allowed, which is the region that holds the boot logo. Writing to the filesystem or protected boot regions requires the separate `fftl` path or a patched bootloader.

### The last_id.bin rerun guard

The file `last_id.bin` is written to the SD card to prevent the same loader from being executed repeatedly. It is a four-byte file containing the unit ID (`F0 A9 2E E1` on this device).

The X-Loader can be configured with `write_last_id,1` to write this marker. The script runner also attempts to write it at the end of script processing when the marker is enabled. The boot block has a separate `boot_check_and_load_ldr` routine at `0x000B18E8`, which compares the contents of `last_id.bin` against the value returned by `boot_get_unit_id` at `0x000B06C6`.

In simplified form, the boot-time check is:

```c
unit_id = boot_get_unit_id();

if (read_last_id_file(card, last_id) &&
    last_id == unit_id) {
    skip_loading_ldr();
} else {
    load_and_execute_ldr();
}
```

If the marker matches the current unit ID, the boot block skips `Ldr.bin`. This explains why the guides recommend deleting `last_id.bin` before reusing the card: otherwise, a previous run can prevent the loader from being started again.

Taken together, the two pieces of code explain the whole mechanism: the boot block decides whether to load `Ldr.bin`, while the X-Loader’s script runner interprets `update.txt` and dispatches the requested operations.

### How the boot chain reaches Ldr.bin

There are two implementations of the SD-loader mechanism in the firmware: one in the boot block and another in the main application. Both eventually use the same execution interface, but their entry points and surrounding control flow differ.

#### The boot-block path

The boot block’s main state machine is `sub_B12A6`. It continuously polls the boot status and checks several event flags. When bit `0x800` is set, it invokes the SD-loader check:

```
ROM:000B1380|MOVS R0, #1
ROM:000B1382|BL boot_check_and_load_ldr
ROM:000B1386|CMP R0, #0
ROM:000B1388|BEQ loc_B132A
ROM:000B138A|MOVS R0, #1
ROM:000B138C|BL boot_exec_ldr
ROM:000B1390|B loc_B132A
```

The argument `1` selects the SD-card drive. The first function, `boot_check_and_load_ldr` (`0x000B18E8`), determines whether `Ldr.bin` should run. Its return value controls whether `boot_exec_ldr` is called.

The check performs several operations:

1.  It builds the device-specific updater directory using the drive number and the hardware ID stored at `0x45978`.
2.  It checks that the SD-card drive is available through `boot_check_drive`.
3.  It verifies that `ldr.bin` exists in the updater directory.
4.  It attempts to open `last_id.bin`. If the file exists, it reads four bytes and compares them against the value returned by `boot_get_unit_id`.
5.  If the stored ID matches the device’s unit ID, it suppresses execution.

In simplified C:

```c
int boot_check_and_load_ldr(int drive)
{
    char *dir = format("%u:/Garmin/Updater/%04u/",
                       drive, HWID);

    if (!boot_check_drive(drive))
        return 0;

    if (!file_exists(dir + "ldr.bin"))
        return 0;

    if (file_exists(dir + "last_id.bin")) {
        uint32_t last_id = read_u32(dir + "last_id.bin");

        if (last_id == boot_get_unit_id())
            return 0;
    }

    return 1;
}
```

The second function, `boot_exec_ldr` (`0x000B1A30`), performs the actual loading. It constructs the full path:

```c
"%u:%s%04u/%s"
```

with `/Garmin/Updater/` and `ldr.bin` as the directory and filename. It opens the file, obtains its size, allocates a buffer, reads the image into memory, and checks that the number of bytes read matches the expected file size.

The final handoff is particularly interesting:

```
ROM:000B1AEA|MOVS R2, R4     ; image size
ROM:000B1AEC|MOVS R1, R6     ; image buffer
ROM:000B1AEE|MOVS R0, #0xC   ; boot mode
ROM:000B1AF0|MOVS R3, #0
ROM:000B1AF2|BL boot_exec_image
```

In other words, the boot block calls:

```c
boot_exec_image(0xC, buffer, size, 0);
```

Mode `0xC` identifies the SD-update execution path.

#### The main-application path

The main application contains its own implementation of the same mechanism. Its state machine, `sub_12C1CE`, checks the boot status at `0x0012D162`. When bit `0x800` is set, it calls `check_ldr(1)` at `0x001B3F94`, followed by `launch_ldr(1)` at `0x001B40DC` if the check succeeds.

This is conceptually equivalent to the boot-block sequence:

```c
if (boot_status & 0x800) {
    if (check_ldr(1))
        launch_ldr(1);
}
```

The important distinction is that the boot block can start the updater independently of the main application. The application-side implementation provides another opportunity to launch it during normal startup.

#### The final execution handoff

The last step is handled by `boot_exec_image` at `0x000A9E06`. This function first saves its four arguments and prepares the execution environment by calling `sub_A9EDC`, then forwards the original arguments to `sub_BB2F4`:

```css
ROM:000A9E06 boot_exec_image|PUSH {R3-R7,LR}
ROM:000A9E08|MOVS R4, R0          ; save mode
ROM:000A9E0A|MOVS R5, R1          ; save image buffer
ROM:000A9E0C|MOVS R6, R2          ; save image size
ROM:000A9E0E|MOVS R7, R3          ; save additional argument
ROM:000A9E10|BL sub_A9EDC         ; prepare execution environment
ROM:000A9E14|MOVS R3, R7
ROM:000A9E16|MOVS R2, R6
ROM:000A9E18|MOVS R1, R5
ROM:000A9E1A|MOVS R0, R4
ROM:000A9E1C|BLX sub_BB2F4        ; transfer execution
ROM:000A9E20|POP {R3-R7,PC}
```

This is where the actual handoff occurs:

```css
ROM:000BB2F4|MOV R4, #0xDF
ROM:000BB2F8|MSR CPSR_c, R4
ROM:000BB2FC|MOV R12, R0          ; mode
ROM:000BB300|MOV R11, R1          ; image buffer
ROM:000BB304|MOV R10, R2          ; image size
ROM:000BB308|MOV R9, R3           ; additional argument
ROM:000BB30C|MOV R0, #0x20000
ROM:000BB310|BX R0
```

The routine first switches the processor into Supervisor mode and disables both [`IRQ`](https://en.wikipedia.org/wiki/Interrupt_request) and [`FIQ`](https://en.wikipedia.org/wiki/Fast_interrupt_request) by writing `0xDF` to the control field of the `CPSR`. It then moves the four arguments into `R12` through `R9`, establishing the calling convention expected by the resident boot code.

Finally, it branches to `0x20000`. This is an important distinction: the processor does not jump directly to `Ldr.bin` at `0x60000`. Instead, control is handed to a routine already present in the device’s memory. That routine receives the image buffer, its size and the requested boot mode in registers, and is responsible for completing the transfer.

The resident code at `0x20000` uses the same 16-byte header layout as `Ldr.bin`. Its first instruction branches over the header to offset `0x10`, where the incoming mode from `R12` is saved in `R8`:

```
0002000002 00 00 EAB #0x20010
000200100C 80 A0 E1MOV r8, r12
```

After some low-level initialization the image handoff logic begins at `0x2012C`. At this point, `R8` still contains the requested mode, `R11` points to the buffer holding `Ldr.bin`, and `R10` contains its size:

```r
0002012C0C 00 58 E3CMP r8, #0xC
000201301D 00 00 1ABNE #0x201AC
0002013401 07 A0 E3MOV r0, #0x40000
000201380B 00 50 E1CMP r0, r11
0002013C16 00 00 CABGT #0x2019C
0002014000 00 5A E3CMP r10, #0
0002014414 00 00 0ABEQ #0x2019C
0002014801 03 A0 E3MOV r0, #0x04000000
0002014C0B 10 8A E0ADD r1, r10, r11
0002015001 00 50 E1CMP r0, r1
0002015410 00 00 BABLT #0x2019C
0002015806 08 A0 E3MOV r0, #0x60000
0002015C01 10 DB E4LDRB r1, [r11], #1
0002016001 10 C0 E4STRB r1, [r0], #1
0002016401 A0 5A E2SUBS r10, r10, #1
00020168FB FF FF CABGT #0x2015C
0002016C06 08 A0 E3MOV r0, #0x60000
0002017004 00 80 E2ADD r0, r0, #4
0002017400 00 90 E5LDR r0, [r0]
00020178B0 00 D0 E1LDRH r0, [r0]
0002017C14 21 9F E5LDR r1, [PC, #0x214]
0002018001 00 50 E1CMP r0, r1
0002018404 00 00 1ABNE #0x2019C
000201880C 00 A0 E3MOV r0, #0xC
0002018C00 10 A0 E3MOV r1, #0
0002019000 20 A0 E3MOV r2, #0
0002019400 30 A0 E3MOV r3, #0
00020198B7 85 00 EBBL #0x4187C
```

The routine first checks the requested mode. Only mode `0xC` is accepted on this path. It then validates the source buffer: `R11` must be at least `0x40000`, `R10` must be non-zero, and the end of the buffer (`R11 + R10`) must not exceed `0x04000000`. Any failed check branches to `0x2019C`, the failure path, which clears `R8`, `R11`, `R10` and `R9` and skips the handoff.

Once the checks pass, the image is copied to `0x60000` using a simple byte-by-byte `LDRB` / `STRB` loop.

After the copy, it validates the image trailer. It reads the second word of the copied header at `0x60004`, which contains the absolute address of the trailer. For a valid container, this address is `BASE + size - 6`. The code dereferences that pointer with `LDRH` and compares the resulting halfword against the constant at `0x20398`, `0xA55A`.

If the magic does not match, execution branches to the same failure path at `0x2019C`. This explains an issue I encountered with my first hand-built payloads: the header was valid, but I had not included the expected trailer magic, so the resident code rejected the image before transferring control to it..

If validation succeeds, the routine prepares the final call: it sets `R0` to `0xC`, clears `R1` through `R3`, and calls the transfer helper at `0x4187C`:

```
0004187CDF 40 A0 E3MOV r4, #0xDF
0004188004 F0 21 E1MSR CPSR_c, r4
0004188400 C0 A0 E1MOV r12, r0
0004188801 B0 A0 E1MOV r11, r1
0004188C02 A0 A0 E1MOV r10, r2
0004189003 90 A0 E1MOV r9, r3
0004189406 08 A0 E3MOV r0, #0x60000
0004189810 FF 2F E1BX r0
```

This helper switches the processor back into Supervisor mode with both `IRQ` and `FIQ` masked, then restores the four-register interface from `R0` - `R3` into `R12` – `R9`. It loads `0x60000` into `R0` and branches to it with `BX R0`.

The final branch therefore targets `0x60000`, not `0x60010`. The first instruction at `0x60000` is the copied image’s own header branch, which skips the 16-byte header and lands at the actual entry point at offset `0x10`.

And with that, the full chain is mapped. All that’s left is to build a container that satisfies it.

## Conclusion

The nüvi 1340 did not need an exploit to run my code: the firmware ships with a working SD-card loader. If the right files are on the card, it reads `Ldr.bin`, copies it to `0x60000`, checks the trailer and jumps to the payload.

The chain in one pass:

1.  `boot_check_and_load_ldr(1)` checks that the SD card is available, that `1:/Garmin/Updater/0972/Ldr.bin` exists, and that `last_id.bin` does not match this unit’s ID (`F0 A9 2E E1`).
2.  `boot_exec_ldr(1)` reads the file into a RAM buffer and records its size.
3.  `boot_exec_image(0xC, buffer, size, 0)` forwards the arguments to `sub_BB2F4`, loads `R12` – `R9` and branches to `0x20000`.
4.  The code at `0x20000` checks the mode and buffer bounds, copies the file byte by byte to `0x60000`, and verifies the `0xA55A` trailer.
5.  It finally branches to `0x60000`. The payload’s first instruction, `B #0x10`, skips the 16-byte header and lands at the real entry point, `0x60010`.

So a custom `Ldr.bin` only needs a valid container:

```
0x0002 00 00 EAB #0x10 ; skip header and jump to entry point
0x040x60000 + size - 6; absolute address of the trailer
0x08—; 8 unused header bytes
0x10—; ARM code entry point
...size-65A A5; trailer magic (0xA55A)
size-4FF FF FF FF; unvalidated bytes
```

Only two values are checked: the word at `0x04` must point to `0x60000 + size - 6`, and the halfword at that address must be `0xA55A` (`5A A5` little-endian). The rest of the header and the final four bytes are ignored.

The file must be placed at `/Garmin/Updater/0972/Ldr.bin` on the card, and `last_id.bin` needs to be deleted before booting.

That was enough to run my own code on the GPS. In [part 2](https://noh.am/en/posts/garmin-2/), I dump the flash, replace the boot logo and run my first custom ARM payload. Bad Apple and Doom follow in parts 3 and 4:p
