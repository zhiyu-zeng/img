---
title: "God Mode at the Border: Compromising Global Passport, Visa, and Immigration Systems"
source: https://eaton-works.com/2026/12/10/god-mode-at-the-border/
source_host: eaton-works.com
clip_date: 2026-12-10T16:27:40+08:00
trace_id: b287b020-c78d-4f22-ad7a-0aeed2932fad
content_hash: 3989911784409a8438b500e2365e558bb3bd0818d04cb610e6e31bcee7c85086
status: synced
tags:
  - 漏洞分析
  - 网络工具
series: null
feed_source: Eaton Works·漏洞研究
ai_summary: 一名研究者通过未授权的API接口以及绕过客户端鉴权，控制了六个国家的护照、签证与边检系统，可以审批或拉取数百万份申请。
ai_summary_style: key-points
images_status:
  total: 205
  succeeded: 0
  failed_urls:
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0e3684cf-8875-470e-b739-c5356af2bf00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/854b2327-5781-48b6-bafe-85f209965d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5c345f8c-7881-455f-3bd8-4bb4875f5000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a0eca8f0-7672-4e8d-67a7-0561f5b01e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ddcdb0b1-b0da-4e61-2c7a-dc1369f9a300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0cc71e14-d07f-4a87-47ae-df93e3676700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e093f6c7-a5ef-4d63-69e4-fd0882a9a200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b1b1b5bb-8e29-454c-2793-2d46947c3000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cd6af098-f7db-4371-fccd-082a3d6b6400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a7dcccc1-dbfd-45b0-ee56-5d8fd92f3200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/76702947-f5d9-455f-fe84-b16bbefa0300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9e84d1ea-e869-4aad-6a9d-329bdc201100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/07c84707-e79e-4b43-61ae-d0306feba200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1703b0f6-070f-45c6-0255-ff98a9132300/full
    - https://imagedelivery.net/VwwCqBIYNXeyNQwEQ8uyVQ/459d28f6-e84f-4638-db90-5d38bc1fa900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/17e32ae2-345c-4c08-cd85-6351d9f09a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ebdc092a-4ca3-4794-d54a-ecf74bd77500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/198ee49a-14c9-4d6d-5575-144431224700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28301cd2-667d-4de2-3552-e64950030a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2c6f6b77-30a4-44fd-2b3b-89bf3ea3be00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/851984f5-6aa9-4d91-7ab2-b82a4b9afd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/91c0307c-3f3e-47b4-36bb-a70f1b001c00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a83913e1-1d69-41d1-ec21-190c97c80700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3f0e761e-b8a1-4baa-6259-737ccd6ac000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/80135cf4-7a55-477a-6650-f7bc7fdb6600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b9d62bce-c312-4aa2-ef47-ad9c7fa2d200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/37440658-accf-4c98-212a-03aa4be1f700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b94a9283-cdac-4cbd-9b7a-42c9b5f71000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9f80daa3-5d79-4927-124f-68002232b700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/241bbcbc-0eac-4442-1636-0f6bf4a8bc00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cca3ecd8-40fe-49f1-a7de-11d8e7da9900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/01f48ac4-678a-45f5-5a0c-113c26f89500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/567721b6-2611-4cdd-3c30-2442b5735900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0ff80888-ed4d-4e0b-7db0-d3ea772c4100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4f09c2fa-5740-482a-8e16-017e7e267200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9e434e7-3b4f-423f-202b-84f6345c6c00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3d92e150-7688-4ac2-59c7-829bddfc9400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6d51712c-eb6a-451b-5cd7-82fd65770900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ffa44d15-947e-4eb9-12dc-8aab001e8000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e7eba379-306c-4fbb-78d4-882638172800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/747c3e9e-1ca5-48b3-5a1c-d17b0b705100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/615b56a6-7f2a-4791-5fb2-e7ffef5f4f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db35aa71-30d1-48bf-361c-fde799982200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4315e21c-6f19-485c-050f-20ff0518a600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ad53a922-b276-4ab0-b56a-23d442eeea00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1dc52956-0743-4564-661f-6b628292f300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0f41e3c4-335d-4f8e-0658-4b69aa2f1900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bc798731-34d0-47ed-28c0-63e0d9e9d900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28a9ff16-3a5e-40ab-72c6-ebada10d5f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/32e1e00f-eff1-4933-1dc9-2e7e84374d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5cb9474c-b97b-45cc-adc7-4c74b4285800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c94d1f31-dcf8-4128-51df-0ea56639e000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1f842d4c-0631-4ca9-fcfb-d9e7a3979500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0473a267-5cbe-4ffa-8574-e441eb194100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/771ff9f6-dc40-4c3d-bde1-60e50f284500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/55cbdf03-c1f8-4fa8-ffe8-0fd2e4b8d500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4fc5286a-2961-446c-fc5b-eddcabf28b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bc36a150-fe2c-41af-3188-4af5392ff200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/00f92a87-d03b-49ca-b70b-c10a3df49200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/716733b9-0818-4098-223b-e6e0d4269f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d91ed09e-7b4b-470d-c6e8-4e11ebf8b500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5534772c-d860-4f9d-1049-2772ee70e000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da4eb483-8ed0-4475-bf55-5467af859e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/845b491f-4ad4-4da6-f6d8-9e189496a800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3b92cb2f-657f-4dd2-8b27-4669a538fc00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/56e37026-6232-48e1-2d19-a7951208dd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4d359324-88b2-4061-2bea-678163b14600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2c857c9c-196d-4f36-0f58-fc3b15558a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9d49624b-0545-4d09-561c-bed4c78c0300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c3962701-de08-4e9c-fa78-12b38dfde600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ee61f4ab-0122-4a5e-2525-7349beef2a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70b347bf-47e3-436a-b9a4-0bf587086800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/54302de7-c83b-47d2-5d0a-be1899c6d000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fd91ac7c-8668-41cc-12d5-f180836d6100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db47237f-0a67-45ce-05b4-fb7483a3fe00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e7d63cfa-fcfe-45a9-d6fc-d7d031551300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5d8370d9-ac64-4675-8c9c-6d1124489500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c2cbcb1b-6a25-4bfa-805e-74a961486200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5801c59c-ef31-4a2d-3a6c-c844f90a4d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fb5e82c4-f49f-4065-39cd-828308824d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/822f629f-8409-4eac-1e2f-fd75ee8bff00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/66d81a50-24fe-4cb1-1cdd-4d5c9187bb00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/208d2886-d3a5-4bfb-75bf-64a2f29fce00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1d6b552c-9796-44d5-4da4-480240ef0a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fc9b84e2-100f-42ce-93e2-054584cae200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a7692893-c235-4949-c479-3c02abed3100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/37506c8f-a042-42b2-57a2-b3bc329a0a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6f792313-796e-4b3b-4a90-a7462b106d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1161da29-79ec-4116-2562-6ff7f210ca00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cfdd5230-c58e-40af-4e03-31a1580a3500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bf111523-078d-4149-792b-1adc9f377200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/77aaa12d-c12b-4526-9a00-bc4519602400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c1f5eced-a441-447e-dfbe-37931de53000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/8b5c5980-1bb8-4505-c593-4086d0d71f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/71bfa293-a9df-4f9a-3aa7-cfa931708500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/786572ba-e74f-40c7-ed8c-2988f1834e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/614b5bb2-14ad-4b1a-827e-f3768054eb00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c343a210-f12f-4691-796a-0438a5bdaa00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/04e8a3ac-1174-4b9a-c2fb-bac2f9fe0b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bf16089e-49bf-4248-dcdb-8f68704d2600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/acba5a16-e899-4e48-8f17-589953dd4800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ac93b095-95c1-4983-5150-7955cb3a3a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/69e76fdd-fb25-4985-ac4d-b082dc9ece00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d01f1e22-ba64-4bfd-86ee-aa25ecac1100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9ce7f9b-2e20-48d3-8fc5-61ba45b9e300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1c642676-da9c-431e-af92-d072dc645400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9ed2af6-fca3-468f-1d11-4b1739130100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5289fd2d-bdab-4a63-cf06-1b556dd21100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/af9f9bbb-5656-45bf-d6fd-740185d95700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a83bae78-66ac-4fdb-ce0c-ae7fc0716d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9f8b52b8-cf0e-4646-70d4-b8266507fb00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/590a7fc9-ef3f-4b14-cea2-0b585deb8500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/609cec0b-f196-4456-9f15-aea55dbe2200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5eb410de-4201-4db7-9a46-ee6551749000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/706f8764-9e6c-4de9-362c-96cfab7ab400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70b50e34-7695-43f9-99c0-93431f3d5600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/59f03d5c-6d85-40c7-8867-90ad31834b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/afe19abc-b1b1-4b61-f82a-014e22367600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70c2c392-80d2-48d1-408f-27547f01a300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/03acb84b-569b-4de3-721e-fd78b8b38800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ff4e0fff-d6cc-41c5-dd09-5f53c46ee000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/01dddb15-2f95-4233-1988-c52adbbadd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ec6b833a-1194-4995-e774-2b41a24bfd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5cc55f60-199b-4a42-2c52-ec39a2da9300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bdd0f1a9-834e-42b3-bde2-6b33cfe36700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/feedba5b-0791-4b87-0647-db36aa959c00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/77c8516e-375e-4e0f-9176-c812a2bcdb00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1dbd4a59-fdd0-445d-36fa-cfe636981600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5dfa75b4-f7f8-4215-414f-882589db2300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a45d444b-82b0-4630-2e4a-3218328d2f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/727d3a71-ab50-4ed6-e174-64b19c975900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b244cebc-49c6-417c-e55b-60fd648d0000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/20aa9e91-dc9d-4a1f-37d9-2d4b5b207000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da1a71d8-1acf-4926-5eff-b53cc4e96000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d47a4862-b48f-4e19-0a64-3d1ee78d6800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/62d1ad28-2432-4d4c-f55c-012e62699f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b55f8738-3e9b-4c69-c86d-21b86ab68e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/513bb588-8908-470b-363d-734a384c1a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/02363ee5-c6bd-4a48-df2f-8d7663d88300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9640f06b-3239-4ac6-f264-01eb30a2b400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1a826086-22e0-4473-a2d5-295ff4cc1000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/81e3007e-2b26-44ed-82cf-150fc3807300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ae4e10ed-c70d-4d12-226d-24d3a3de7500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/02f4206e-bfe4-425d-25b4-59ffb2a2b700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/41fbde93-2dde-47e5-b811-fc8a15e86e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6798940a-09dc-4b5e-dffe-7d4137ec3d00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0298f75e-6855-4ad6-0eee-2986f9290800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/22cf6356-a885-4f4c-5dca-59b140dd5400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/516d0f63-ea6c-4d24-becd-28ce5a5b5f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/09cd48f1-5cb4-4792-2492-46a3b9623700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a891f1c7-2303-42a7-96bd-be34cb14f900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b0bc4034-f42f-447f-3e0d-bbeb9b65ec00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/78e8ae66-1e1d-4d58-3bc2-047200699a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9959c675-f5d7-4e66-f593-d84039c9d200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b4dba13e-2d22-42f3-e5f2-cf671a028c00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d3518a77-fb89-4dbb-6544-bd9ea001d400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f64cdf3c-3e14-4ae4-de77-bc8958ff9b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3fdd95b1-4246-4ae1-5a97-83ea70bc9b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/92d8a083-6bad-4cff-f401-3c10f6535e00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d2da60a2-b1f2-4865-3465-7d2368bb5f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3d941886-e924-4164-5c4f-bc10723d2a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4812b5ba-4ca1-450e-f2e7-4e2f8cac3000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fae9f392-2776-44cb-26c1-cf2eac415300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ff919170-291b-4b3e-71f4-8f432055f300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0b1e5bc1-2b3b-44d9-5618-3f1d81934900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5acc3499-5119-43af-4d23-df662c10e000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e9477a08-f739-4e52-23ca-f599e55ce400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f93fe151-2252-4e35-a73a-9aecffb6a500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/666790f9-099a-4818-361d-c0aca7cdaa00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c4a79233-12f5-49d3-4a45-01b5dcb1d600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f0e6631f-5f05-4b90-7f7b-a3371e86b800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fbc03c13-c9fb-43b6-1948-ac0207198b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4a7faa72-6a9d-477d-a85a-1d4fe4eb1000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0475b5a4-3844-4180-ece1-7ed20a98d900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e258badd-eb3b-4c71-953c-eac49a845300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/15e74823-dd44-4f31-52ec-b41c3a29ae00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4324143d-aeec-4451-6051-ed5a89716500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5744ba99-b83b-4ed5-30ea-b6490a403300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b701956e-fafe-4664-4aa0-f6321cc5bd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db3aec1c-3542-4b40-7904-d3c4ea2ba700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/06d2e209-850c-4d43-27c7-a5bf54329000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da3a2249-16f2-43ff-cc53-172117840a00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/13bd50dc-2f1d-4352-90ac-1af1e3bd9000/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f39b8f4a-d2ec-42c1-ac34-61f2eb258c00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/42cf99a1-55b4-417d-82fd-6cec30dcc400/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a907b862-b902-478e-c237-c997a7fd6200/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/794f6716-630c-473a-1804-abc54e3e7f00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28c937d5-1a7c-4104-51bf-f1b1ffe0c700/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/62790c80-55d8-425e-603b-9b5d20960500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d073c470-f101-41b6-f267-c58d2329be00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1043b5d4-9351-49a5-db52-47a6e5e24900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9d99be2a-7dd4-4966-aa1f-8934d5a5cf00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/7fd9829c-e92c-4b5c-5796-140a77c6c100/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ba8f5d0b-0e14-4a15-5423-494ed3c51b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e5e81c78-3cab-4cb8-950b-5333b17edd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c635ac98-ab66-40ad-2935-e4b3373d7b00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cae45aeb-8869-42fb-9fb2-8707ba24c500/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2f82714c-5633-4358-ebac-0e3c8155fd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cd24af10-ba99-45dc-9a4b-80b4411d9300/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/82d0bee6-647c-402d-9117-fef49822c600/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3cbe93f3-1f9a-4c8a-76e7-d544b90ffd00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/08157a42-f20a-441e-4154-d1625c507900/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/399586e1-10f9-4c78-4a42-0bbb5406f800/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fd93eb80-31d4-4434-e680-176fe189cb00/full
    - https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d2926c77-27c8-46b1-3f6d-4ef26d207800/full
notion_page_id: 43275244-d011-816c-9e2c-c4590a8b17f7
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一名研究者通过未授权的API接口以及绕过客户端鉴权，控制了六个国家的护照、签证与边检系统，可以审批或拉取数百万份申请。
> 
> - **尼日利亚（危害最严重）：** 能访问到 83 万份国际护照申请（涉及 54 个使领馆）和 247 万份国内申请；BMIS 边境指挥中心只要改动 JS 并伪造登录状态，就能进入，内部包含 500 万条旅客预报数据、1278 人的监控名单、约 1.3 万份临时工作许可，以及 18.9 万条电子通关记录。
> - **埃塞俄比亚：** e-visa 后台中 130 万份申请可被审批或拒绝；把 `clientClaim` 请求头改成自己令牌里已有的某个 claim 值，就能绕过权限校验；一次请求返回 530MB JSON，覆盖全年 33.4 万份申请。
> - **斐济、斯里兰卡、赞比亚、加纳：** 斐济 ImmiHub 泄露了 2.4 万份申请，并且用户 ID 可以枚举；斯里兰卡 RCMS 泄露了 4 万份遣返案，API 还会直接返回明文密码；赞比亚 ZIMS 用姓名搜索 “John”，返回 87k 条；加纳 eCIMS 约 150 万份签证、未加盐的 MD5 密码，而且接口普遍不鉴权。
> - **共性根因：** 把 JWT 校验和角色判断放在客户端，存在对象级越权（BOLA）、硬编码凭证、Angular 前端改 JS 硬编码角色即可通关，以及本不该联网的系统直接暴露在公网。
> - **披露结果：** 埃塞俄比亚、斯里兰卡、赞比亚、加纳四国 CERT 未回应；通过开发者渠道，斯里兰卡与赞比亚 2 至 3 天修好，斐济耗时 8 个月；尼日利亚由 CISA 转达，但因人员流动中断跟进。

**Press/Media Note:** Send all questions and requests for comment to the email on [this page](https://eaton-works.com/contact/).

**All vulnerabilities are fixed. There is no active threat. All sensitive personal information has been redacted from any examples shown.**

Welcome to *God Mode at the Border*, my biggest vulnerability disclosure yet, and probably one of the most impactful projects I will ever work on. This is the result of more than a year of effort in helping secure the world’s borders against newly-discovered API vulnerabilities that, in a nutshell, gave me control over the borders of *multiple* countries.

In this long-form vulnerability disclosure, you will get an unprecedented behind the scenes look at international border control systems, how they were hacked, and what successful disclosure to multiple international governments looks like.

This was presented December 10, 2026 at the [Black Hat Europe 2026 conference in London](https://blackhat.com/europe/briefings/schedule/?track[]=application-security-offense#god-mode-at-the-border-compromising-global-passport-visa-and-immigration-systems-56153). If you attended the briefing, you should still read this post as there is even more content here that had to be cut out of the briefing due to time constraints!

This post was entirely human-written and is not another case where AI hacked the government, or marketing fluff like “Gov2Shell”. The impact is real, scary, and immense.

Thank you for reading and enjoy!  
\-Eaton

## Key Points / Summary

### 🇳🇬 Nigeria Overview

Nigeria is the most impacted by this research and basically their entire border control and immigration infrastructure was comprehensively pwned.

1.  **International Passport Backoffice:** Full access to **830k** passport applications across **54** countries/embassies, ability to approve/deny applications. Passport applications have significant private information attached.
2.  **Domestic Passport Backoffice:** Full access to **2.47 million** passport applications, control over fees paid by customers and refunds.
3.  **Domestic Passport Backoffice Admin:** Vetting/creation of domestic passport applications.
4.  **Newworks Backoffice:** Full access to **830k** international passport applications, **404k** visa applications, **304k** e-visa applications, transaction dashboard, and e-visa report dashboard.
5.  **Newworks Config:** Access to various system settings, such as passport fees and control over embassies. Also **262k** visa on arrival applications.
6.  **Passport Production Dashboard:** Access to passport production statistics.
7.  **Biopulse Insight:** Access to various immigration-related dashboards and charts.
8.  **Border Management Information System:** The master key to Nigeria’s borders. Too many features to list!

### 🇪🇹 Ethiopia Overview

Ethiopia’s e-visa platform was hacked. Specifically, the admin portal that immigration officers use to approve or deny visas for entering the country. I was able to gain full access to the vetting system and all **1.3 million** applications. Each application has a passport and travel details attached. It was also possible to change visa fees and how long visas were valid.

### 🇫🇯 Fiji Overview

Fiji’s ImmiHub had multiple vulnerabilities, but the worst was one that made it possible to view all **24k** visa/permit applications. Each application has considerable private information attached and family applications would reveal information of minors.

### 🇱🇰 Sri Lanka Overview

Vulnerabilities in the Readmission Case Management System (RCMS) made it possible to manage deportation/readmission applications for **40k** individuals being sent back to Sri Lanka from EU Member States and beyond.

### 🇿🇲 Zambia Overview

A vulnerable web API in the Zambia Immigration Management System (ZIMS) opened to door to searching the passport/traveler database. You could find anyone’s passport number and other information just searching by name.

### 🇬🇭 Ghana Overview

The visa admin portal for the Electronic Consular Information Management Software (eCIMS) had little security, and passwords were unsalted MD5. It was possible to access up to **1.5 million** visa applications.

## Research Origins

Back in fall 2025, I searched Bing for “backoffice admin login” to see what might come up. Bing has proven to be a great OSINT source compared to Google because it often lists a lot more private sites. One of the results on this search was the backoffice system for Nigerian passports:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0e3684cf-8875-470e-b739-c5356af2bf00/full)

This seemed like a fun target, so I decided to poke around. It ended up being vulnerable. I found many other vulnerable Nigerian systems and set a goal to see what other systems outside Nigeria might also be vulnerable in order to potentially make this a bigger project.

## World’s Elite Exposed

Before getting into the details of the vulnerabilities, let’s start by checking out some big names that are exposed by their visit to Nigeria. This list is not exhaustive – there’s quite a lot more if you search for famous people visiting, or look at government press releases.

### Sam Altman

Sam [went to Nigeria](https://www.semafor.com/article/05/24/2023/sam-altman-visits-lagos-in-global-ai-push) for business meetings back in 2023. How much RAM do you think it took to display these images on your device?🤔

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/854b2327-5781-48b6-bafe-85f209965d00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5c345f8c-7881-455f-3bd8-4bb4875f5000/full)

### Bill Gates

Bill has the record for being exposed the most in this research. He is exposed through Nigeria, Ethiopia, and Zambia. Scroll down to the [Ethiopia section](#impacted-people) to see him!

### UK Royals

We’ve got Prince Harry, Meghan Markle, and Prince Edward’s unsigned passport!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a0eca8f0-7672-4e8d-67a7-0561f5b01e00/full)

### Scandinavian Royals

Can’t forget about them!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ddcdb0b1-b0da-4e61-2c7a-dc1369f9a300/full)

Queen of Denmark

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0cc71e14-d07f-4a87-47ae-df93e3676700/full)

Crown Princess of Sweden

### Presidents

Who is your favorite?

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e093f6c7-a5ef-4d63-69e4-fd0882a9a200/full)

### UK Prime Ministers

🥬🥬🥬

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b1b1b5bb-8e29-454c-2793-2d46947c3000/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cd6af098-f7db-4371-fccd-082a3d6b6400/full)

### UK National Security Advisers

What happens when the current (and former) people in charge of the UK’s security are exposed by a security issue themselves?🤔

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a7dcccc1-dbfd-45b0-ee56-5d8fd92f3200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/76702947-f5d9-455f-fe84-b16bbefa0300/full)

### Modi

One more honorable mention:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9e84d1ea-e869-4aad-6a9d-329bdc201100/full)

## 🇳🇬 Nigeria

The issues in Nigerian immigration systems were so plentiful that the entire Black Hat Europe talk could have been dedicated to this country alone.

### An Omen

Fun fact: Nigeria’s media [noted issues a decade ago](https://dailytrust.com/controversy-trails-immigration-e-passport-contracts/) involving various contractors, which included one in charge of various systems I found vulnerabilities in, [Newworks Solutions](https://www.newworkssolution.com/) (not Network Solutions!)

And if another omen is needed, the president of Nigeria is named Bola, which is code for Broken Object Level Authorization.😎

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/07c84707-e79e-4b43-61ae-d0306feba200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1703b0f6-070f-45c6-0255-ff98a9132300/full)

### International Passport Backoffice

The international passport backoffice is the first site I found via Bing search. It’s an Angular SPA and you cannot create an account. When you visit the site, you are immediately redirected to the Keycloak login:

![⚠️ 图片托管失败](https://imagedelivery.net/VwwCqBIYNXeyNQwEQ8uyVQ/459d28f6-e84f-4638-db90-5d38bc1fa900/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/17e32ae2-345c-4c08-cd85-6351d9f09a00/full)

JS files indicative of an Angular app

However, the consumer version of the site people use to apply for passports *does* let you create an account:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ebdc092a-4ca3-4794-d54a-ecf74bd77500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/198ee49a-14c9-4d6d-5575-144431224700/full)

The Keycloak tokens are stored as cookies. An idea came to mind: Would these tokens work on the backoffice site? Unfortunately, setting the cookies via Chrome devtools resulted in errors:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28301cd2-667d-4de2-3552-e64950030a00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2c6f6b77-30a4-44fd-2b3b-89bf3ea3be00/full)

That token error is what caused the redirect back to the login. Let’s fix it! To do this, I modified the Keycloak code to essentially replace the failure path code with success path code. When the token error occurs again, this trick would result in Keycloak believing the token refresh succeeded.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/851984f5-6aa9-4d91-7ab2-b82a4b9afd00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/91c0307c-3f3e-47b4-36bb-a70f1b001c00/full)

This helped, but it still wasn’t enough. Now this “Invalid Access” page needed bypassing. The cause of this was the roles my account had. There were different roles required by this backoffice system:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a83913e1-1d69-41d1-ec21-190c97c80700/full)

*My roles*

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3f0e761e-b8a1-4baa-6259-737ccd6ac000/full)

Required roles

The next modification was to override the roles in the token with the roles the backoffice expects. To do this, I replaced the code that loads the roles with a hardcoded array:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/80135cf4-7a55-477a-6650-f7bc7fdb6600/full)

That helped progress things even more, but there were still errors to fix:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b9d62bce-c312-4aa2-ef47-ad9c7fa2d200/full)

This was easy though. It was trying to load the Keycloak user profile. I replaced it with an object containing hardcoded values, as well as the London embassy code:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/37440658-accf-4c98-212a-03aa4be1f700/full)

With all that in place, the backoffice finally loaded!🎉 There were 4 different options to vet passport applications:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b94a9283-cdac-4cbd-9b7a-42c9b5f71000/full)

Here is the London embassy dashboard. As of Jan 30, 2026 there were **121k** total applications. Globally across 54 embassies, there were **370k**:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9f80daa3-5d79-4927-124f-68002232b700/full)

Not only could you view the passport applications, which includes reams of private information you upload during the application process, you could *approve* them! In the example below, this is an application from a 10-year-old girl in London, and it has her birth certificate, attestation of citizenship, existing passport, and parental IDs. Immigration agents are supposed to go through everything and decide whether to approve the application.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/241bbcbc-0eac-4442-1636-0f6bf4a8bc00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cca3ecd8-40fe-49f1-a7de-11d8e7da9900/full)

The 370k number comes from a simple app I made to check the count of applications for all 54 embassies:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/01f48ac4-678a-45f5-5a0c-113c26f89500/full)

### Domestic Passport Backoffice

There is another backoffice site that is used for domestic passport applications. It runs on basically the same codebase and had the same vulnerability. Only the roles needed to be tweaked. Once inside, there were **2.47 million** applications going back to Nov 13, 2023. That’s a lot!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/567721b6-2611-4cdd-3c30-2442b5735900/full)

Each one has the applicant’s personal details, such as National Identity Number, birth certificate, copy of existing passport, and more:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0ff80888-ed4d-4e0b-7db0-d3ea772c4100/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4f09c2fa-5740-482a-8e16-017e7e267200/full)

With administrative control, I could access special functions such as refunds:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9e434e7-3b4f-423f-202b-84f6345c6c00/full)

And fee configuration for the booklets:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3d92e150-7688-4ac2-59c7-829bddfc9400/full)

### Domestic Passport Backoffice Admin

This admin site is basically a version of the Domestic Passport Backoffice with special functions. It is where the actual passport vetting and creation occurs.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6d51712c-eb6a-451b-5cd7-82fd65770900/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ffa44d15-947e-4eb9-12dc-8aab001e8000/full)

Vetting of all applications. You choose a processing office and then see the applications assigned to it. This is the the NIS HQ.

### Newworks Backoffice

This backoffice is located on a subdomain under newworkssolution.com. It provides access to international passport applications, visa applications, and e-visa applications.

Here are visa applications:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e7eba379-306c-4fbb-78d4-882638172800/full)

Here is an example of a visa application from someone in the British Army:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/747c3e9e-1ca5-48b3-5a1c-d17b0b705100/full)

This is an e-visa. These applications require more information compared to normal visas, such as a copy of your passport and travel documents:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/615b56a6-7f2a-4791-5fb2-e7ffef5f4f00/full)

In the Transaction Dashboard, you could view webhook errors. One stood out and when I went to that site, it asked me to log in, but if I used Burp to suspend the login redirect, part of the site would load. Inside was a PowerBI dashboard that had e-visa report data. This was made by [Interra Networks](https://interranetworks.com/).

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db35aa71-30d1-48bf-361c-fde799982200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4315e21c-6f19-485c-050f-20ff0518a600/full)

### Newworks Config

This site provides an overview of international passport applications, visa applications, e-visa applications, and visa on arrival, which is a discontinued service replaced by e-visa.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ad53a922-b276-4ab0-b56a-23d442eeea00/full)

This uses the same APIs as the Newworks Backoffice, so there isn’t anything new for applications with the exception of visa on arrival. There were **262k** applications.

Here is where things get interesting. Like the name implies, this site lets you configure some global system settings, such as the fees paid for passports:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1dc52956-0743-4564-661f-6b628292f300/full)

And you could even suspend embassies from accepting visa applications (this was not attempted):

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0f41e3c4-335d-4f8e-0658-4b69aa2f1900/full)

### Passport Production Dashboard

[Iris Smart Technologies](https://www.irissmart.com/) is the Nigerian company charged with producing the passports. Through port scanning, I found an open registration page on their website:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bc798731-34d0-47ed-28c0-63e0d9e9d900/full)

When I created an account, I was put into a Passport Production Dashboard. There wasn’t much you could do here besides view numbers, but it was still interesting.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28a9ff16-3a5e-40ab-72c6-ebada10d5f00/full)

### Biopulse Insight

I found this one while searching for subdomains under newworkssolution.com. It was a collection of immigration-related dashboards and charts that required no login to access.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/32e1e00f-eff1-4933-1dc9-2e7e84374d00/full)

They left all this open to the world. Hardly a hack, but still worth showing.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5cb9474c-b97b-45cc-adc7-4c74b4285800/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c94d1f31-dcf8-4128-51df-0ea56639e000/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1f842d4c-0631-4ca9-fcfb-d9e7a3979500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0473a267-5cbe-4ffa-8574-e441eb194100/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/771ff9f6-dc40-4c3d-bde1-60e50f284500/full)

### Border Management Information System

I saved the best for last. This is the most critical system I found in this entire project. The Border Management Information System (BMIS) is the command centre for all of Nigeria’s border systems. IOM has a [document](https://www.iom.int/sites/g/files/tmzbdl486/files/jahia/webdav/shared/shared/mainsite/activities/ibm/08-IOM-IBM-FACT-SHEET-Border-Migration-Information-System-BMIS.pdf) explaining what it is.

I came across BMIS in August – well after I had exploited the previous systems. It seems to be a new vibe-coded system that went online over the summer. Yes… vibe-coded border control. You can’t make this stuff up, and you’re about to see what can happen when the vibes are off.😏

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/55cbdf03-c1f8-4fa8-ffe8-0fd2e4b8d500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4fc5286a-2961-446c-fc5b-eddcabf28b00/full)

The JS files this site references are very interesting. Watchlists, deportations, investigations, etc were all here:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bc36a150-fe2c-41af-3188-4af5392ff200/full)

This all seemed interesting enough to investigate further, so I put together a simple API test. There was a get traveler API, and it responded with a large blob of undecipherable data:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/00f92a87-d03b-49ca-b70b-c10a3df49200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/716733b9-0818-4098-223b-e6e0d4269f00/full)

Since this wasn’t an authentication error, alarm bells were starting to go off! Looking in the JS code, I found the data was AES encrypted. To avoid making my own decryption code for this quick test, I took a shortcut: set a breakpoint in the code that handles the login response and replace the data with the traveler data. That way, it would decrypt that instead so I could take a look.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d91ed09e-7b4b-470d-c6e8-4e11ebf8b500/full)

The data ended up bring valid data for a Qatari person:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5534772c-d860-4f9d-1049-2772ee70e000/full)

With that test, it proved that the API was unauthenticated. Now I wanted to try and spoof a valid session. The login handler is very simple – it takes username + password and you get user info + a token in response. I made 2 changes:

1.  Consider any response code a success.
2.  Set dummy user and token values.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da4eb483-8ed0-4475-bf55-5467af859e00/full)

Once in place, you could “log in” using any credentials and it would always consider it a successful login. This bypass was completely effective:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/845b491f-4ad4-4da6-f6d8-9e189496a800/full)

This is the BMIS Command Centre – basically the master key to Nigeria’s border. Passports, Watchlist, eVisa, eGates, Investigations, Suspect Index, Repatriation & Deportation, Migrant Holding Center, and more.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3b92cb2f-657f-4dd2-8b27-4669a538fc00/full)

#### Flagging Someone

What would you do with all this access? What about flag someone for investigation, or add them to a list! You’d certainly make their day miserable at the airport. (This was not attempted)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/56e37026-6232-48e1-2d19-a7951208dd00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4d359324-88b2-4061-2bea-678163b14600/full)

#### Real-Time Traveler List

BMIS has a real-time traveler list that lets you see everyone entering and exiting Nigeria. You could filter the list by name, nationality and more. Here’s a few fun searches:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2c857c9c-196d-4f36-0f58-fc3b15558a00/full)

North Korean

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9d49624b-0545-4d09-561c-bed4c78c0300/full)

United Nations

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c3962701-de08-4e9c-fa78-12b38dfde600/full)

*Holy See*

#### Watchlist

This is what the watchlist looked like. There were **1,278** people on it:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ee61f4ab-0122-4a5e-2525-7349beef2a00/full)

#### Advance Passenger Information

Airlines collect passenger details and send them to immigration authorities. I had access to **5 million** records of people flying into Nigeria, and could see who got tripped up in the risk-based targeting engine:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70b347bf-47e3-436a-b9a4-0bf587086800/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/54302de7-c83b-47d2-5d0a-be1899c6d000/full)

Here is someone suspected of bank fraud:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fd91ac7c-8668-41cc-12d5-f180836d6100/full)

Suspicious movement details were also interesting… and analyzed by AI:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db47237f-0a67-45ce-05b4-fb7483a3fe00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e7d63cfa-fcfe-45a9-d6fc-d7d031551300/full)

#### TWP & eCERPAC

Temporary Work Permits are for foreign nationals seeking temporary employment in Nigeria. I could view nearly **13k** applications:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5d8370d9-ac64-4675-8c9c-6d1124489500/full)

Also included: North Koreans!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c2cbcb1b-6a25-4bfa-805e-74a961486200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5801c59c-ef31-4a2d-3a6c-c844f90a4d00/full)

The e-CERPAC (Electronic Comprehensive Expatriate Residence Permit and Automated Cards) is an essential immigration document issued by the Nigeria Immigration Service (NIS) to eligible foreign nationals. It serves as both a residence permit and an identification card, granting expatriates the legal right to live, work, study, or invest in Nigeria. There were nearly **50k** applications in here, one of which was for a 2-year-old boy from the US!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fb5e82c4-f49f-4065-39cd-828308824d00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/822f629f-8409-4eac-1e2f-fd75ee8bff00/full)

#### ENBIC

ECOWAS National Biometric Identity Card applications can also be viewed. It is a type of smart card to help [streamline border movements](https://businessday.ng/news/article/what-nigerians-need-to-know-about-the-new-ecowas-biometric-card/). There were **1.4k** applications:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/66d81a50-24fe-4cb1-1cdd-4d5c9187bb00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/208d2886-d3a5-4bfb-75bf-64a2f29fce00/full)

Not a great start to a new identity card system when everyone’s application leaks out…

#### eGates

These are eGates, an automated border control system:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1d6b552c-9796-44d5-4da4-480240ef0a00/full)

Nigeria started using them within the last few years, and they are hooked up to BMIS. You can see who uses them and the result of the session. They can only be used by Nigerian passport holders, and nearly 189k Nigerians have tried them out:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fc9b84e2-100f-42ce-93e2-054584cae200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a7692893-c235-4949-c479-3c02abed3100/full)

#### AI Assistant

It’s true: AI has made it into border control and immigration. The BMIS AI assistant can be used for all sorts of queries:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/37506c8f-a042-42b2-57a2-b3bc329a0a00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6f792313-796e-4b3b-4a90-a7462b106d00/full)

Here’s an example of a real question an immigration officer asked, and another example showing how the assistant would sometimes have bad days!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1161da29-79ec-4116-2562-6ff7f210ca00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cfdd5230-c58e-40af-4e03-31a1580a3500/full)

#### Deportation & Migrants

Only a handful of people have gone through these systems. When deporting someone, you could also ban them from coming back!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bf111523-078d-4149-792b-1adc9f377200/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/77aaa12d-c12b-4526-9a00-bc4519602400/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c1f5eced-a441-447e-dfbe-37931de53000/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/8b5c5980-1bb8-4505-c593-4086d0d71f00/full)

#### BMIS Hacked?!

Looking at some of the later AI chats, it was clear someone was trying to abuse it to exfiltrate sensitive information. In some cases they were successful in getting e-visa data. If they could use this AI assistant, then they probably had access to everything else too… not good!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/71bfa293-a9df-4f9a-3aa7-cfa931708500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/786572ba-e74f-40c7-ed8c-2988f1834e00/full)

#### Quadruple Failure Security

BMIS had multi-factor authentication, IP & country restrictions, geo fencing, and all of it failed to prevent this hack. It is a shame.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/614b5bb2-14ad-4b1a-827e-f3768054eb00/full)

### The Insecurity Continues!

The perfect cherry on top of this Nigerian mess is that a few days ago, the official government website of the president let its security certificate lapse. Oops.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c343a210-f12f-4691-796a-0438a5bdaa00/full)

## 🇪🇹 Ethiopia

Ethiopia is Africa’s second most populous country. The Immigration and Citizenship Services’ E-Visa Admin portal, developed by Ethiopian Airlines, had a critical vulnerability where it was possible to trick JWT claim validation from the client side. This flaw gave me control over more than **1.3 million** e-visa applications – all loaded with sensitive information from people all around the world who have applied for visas. It was also possible to approve/deny anyone’s visa request, or even rescind an approval.

[This](https://www.evisa.gov.et/) is the public site where you apply for an e-visa:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/04e8a3ac-1174-4b9a-c2fb-bac2f9fe0b00/full)

There wasn’t anything too interesting there at first glance. The admin panel, however, is a different story and became my hack target:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bf16089e-49bf-4248-dcdb-8f68704d2600/full)

There is no registration function

### From Partner to Admin

The e-visa consumer site has a partner/company system. This is not what normal people go through to apply for an e-visa. Instead, companies like the Bill & Melinda Gates Foundation create an account and hand the ID number to visa applicants they are sponsoring. I went through this registration process using bogus details to see how it worked.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/acba5a16-e899-4e48-8f17-589953dd4800/full)

At the end, an account is created and can be used to log in:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ac93b095-95c1-4983-5150-7955cb3a3a00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/69e76fdd-fb25-4985-ac4d-b082dc9ece00/full)

Now I wanted to verify a suspicion. Both the consumer and admin sites use the same APIs. What would happen if I tried my account on the admin site?

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d01f1e22-ba64-4bfd-86ee-aa25ecac1100/full)

Not unexpected. To confirm that the systems were linked, I entered a wrong password and the message changed:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9ce7f9b-2e20-48d3-8fc5-61ba45b9e300/full)

The systems were indeed linked.✅

#### The Token Setup

A session is made up of 2 tokens. The first is the ID token, which represents the account and has its details inside. Note the 2 claims here.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1c642676-da9c-431e-af92-d072dc645400/full)

The second is a system token, which is obtained via hardcoded credentials. This one has a lot more claims, and most of them are true!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d9ed2af6-fca3-468f-1d11-4b1739130100/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5289fd2d-bdab-4a63-cf06-1b556dd21100/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/af9f9bbb-5656-45bf-d6fd-740185d95700/full)

It is a bit of an odd setup. Both tokens are required for all authenticated API calls.

#### API Testing

The admin site has a lot of APIs for managing visas, users, etc.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a83bae78-66ac-4fdb-ce0c-ae7fc0716d00/full)

Using my consumer tokens, I set up a request to retrieve users. As expected, it didn’t work:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9f8b52b8-cf0e-4646-70d4-b8266507fb00/full)

Back in the JS code, I noticed I missed something. There was an extra HTTP header named “clientClaim”:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/590a7fc9-ef3f-4b14-cea2-0b585deb8500/full)

Each API has its own claim value, and you are supposed to send it. In this case, it was “Users-View”:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/609cec0b-f196-4456-9f15-aea55dbe2200/full)

Unfortunately, adding it did not fix the problem:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5eb410de-4201-4db7-9a46-ee6551749000/full)

Some time later, I had an idea: what if I changed the clientClaim header value to be one of the claims that was in my ID token. I set it to “Client-CompanyApplication-List” and the request was successful.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/706f8764-9e6c-4de9-362c-96cfab7ab400/full)

I was very excited. This trick could be applied to all the other APIs too.

In case you were wondering, I also tried replacing my ID token with the system token, but it made no difference.

#### Hacking the Admin Portal

The API breakthrough proved that if I could bypass the login screen, I could gain full access to the portal. To do this, I needed to determine what makes a valid session.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70b50e34-7695-43f9-99c0-93431f3d5600/full)

Those local storage keys provided clues. I could provide everything, but now a list of roles was needed. I found what I needed in various places, such as the navigation/sidebar visibility handlers:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/59f03d5c-6d85-40c7-8867-90ad31834b00/full)

I collected all the roles I could find and stuffed them into local storage:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/afe19abc-b1b1-4b61-f82a-014e22367600/full)

It wasn’t enough! But I quickly spotted the problem: the portal was sending the wrong clientClaim header:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/70c2c392-80d2-48d1-408f-27547f01a300/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/03acb84b-569b-4de3-721e-fd78b8b38800/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ff4e0fff-d6cc-41c5-dd09-5f53c46ee000/full)

To fix that, I patched the base HTTP methods to always sent the claim that was actually in my ID token:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/01dddb15-2f95-4233-1988-c52adbbadd00/full)

And just like that, full access was achieved.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ec6b833a-1194-4995-e774-2b41a24bfd00/full)

334k applications for 2025

What was crazy to me is how easy it was to essentially obtain the entire e-visa database going back to Oct 1, 2022. For example, the search for all of 2025’s data was 1 API request that returned a 530 MB JSON response. **Just 1 request to know everyone who has gone to Ethiopia over the course of an entire year.**🤯

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5cc55f60-199b-4a42-2c52-ec39a2da9300/full)

### Exploring the Admin Portal

Total control over Ethiopia’s e-visa process was now possible. This is a huge deal. Let’s explore some important areas!

#### Control over E-Visa Vetting

Not only could I view **1.3 million** total applications, I could **approve** or **deny** them:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/bdd0f1a9-834e-42b3-bde2-6b33cfe36700/full)

A random German person

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/feedba5b-0791-4b87-0647-db36aa959c00/full)

Or, if there was a certain Vatican I did not like, I could **undo** their approval and they would not be able to enter Ethiopia:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/77c8516e-375e-4e0f-9176-c812a2bcdb00/full)

On the right is an example e-visa you would print out and take through immigration at Addis Ababa Bole International Airport (ADD).

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1dbd4a59-fdd0-445d-36fa-cfe636981600/full)

Fun fact: Holy See Diplomatic Passports are among the rarest in the world!

#### Control over Users

I had control over 9,153 company users:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5dfa75b4-f7f8-4215-414f-882589db2300/full)

And 139 admin users:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a45d444b-82b0-4630-2e4a-3218328d2f00/full)

These are the Gmail users vetting your application!

I could also tweak or add roles if I wanted to:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/727d3a71-ab50-4ed6-e174-64b19c975900/full)

#### Master Data/Settings

This is where you can control other aspect of the system, such as the application fees:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b244cebc-49c6-417c-e55b-60fd648d0000/full)

Or even how long specific visas are valid:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/20aa9e91-dc9d-4a1f-37d9-2d4b5b207000/full)

### Exposed People

The list of exposed people isn’t quite as crazy as Nigeria, but there’s still some very big names to highlight.

Let’s start with some faces that need no introduction:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da1a71d8-1acf-4926-5eff-b53cc4e96000/full)

There’s also some North Koreans. When you are at the ADD immigration, the immigration officer looks at your e-visa printout and presumably uses this verification feature to have the final say on whether to let you in:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d47a4862-b48f-4e19-0a64-3d1ee78d6800/full)

Similar to Vatican passports, North Korean passports are very rare:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/62d1ad28-2432-4d4c-f55c-012e62699f00/full)

Other notable travelers include:

-   **Darryl Dwayne Granberry Jr. (DDG)**, a well-known YouTuber and rapper
-   **Ryan Michael McInerney**, CEO of Visa
-   **Anthony Gordon Capuano**, President and CEO of Marriott International
-   **Vitali Buterin**, co-founder of Ethereum
-   **HH Prince Fahad bin Jalawi Al Saud**, Saudi royal and Vice President at the Saudi Olympic & Paralympic Committee
-   **Anders Aukland**, a retired Norwegian Olympian

They all have the same information exposed (full passport copy, travel plans, etc). Only Vitali’s passport is expired – the rest are active.

### By The Numbers

If you are curious about the country-by-country impact, a text file report is available **[here](https://eaton-works.com/et-evisa-stats.txt)**.

## 🇫🇯 Fiji

The island nation of Fiji. Popular among tourists, newlyweds, and now hackers! The Fiji Immigration Hub, developed by [ITGalax](https://itgalax.com/) and relaunched in October 2025, forgot to launch with any type of security. My analysis uncovered a surprising number of security lapses that culminated in a total platform compromise.

[ImmiHub](https://immihub.immigration.gov.fj/FIDPortal/) is used to apply for various types of visas and permits. Whether you are going on vacation or coming to invest, you visit this site for the first step of your journey:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b55f8738-3e9b-4c69-c86d-21b86ab68e00/full)

### A login process designed to be insecure

As a first step in my testing, I created my own account. The registration and login system was not designed with security in mind.

The first issue was when it asks you to verify your account email, the verification code was in the API response, so you didn’t have to go into your inbox to get it:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/513bb588-8908-470b-363d-734a384c1a00/full)

The second issue was when logging in. The CAPTCHA answer was in the API response:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/02363ee5-c6bd-4a48-df2f-8d7663d88300/full)

The third issue was also when logging in. The two-factor API response had the OTP there:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9640f06b-3239-4ac6-f264-01eb30a2b400/full)

What a mess! But it gets worse from here…

### Viewing Everyone’s Applications

I create an account named “Dakuwaqa Shark”, which is a Shape-shifting god in Fijian mythology.🦈 With an account, I had an empty dashboard… for the moment.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1a826086-22e0-4473-a2d5-295ff4cc1000/full)

When you use the filter option, you can search for your own applications using a bunch of criteria. Under the hood, I noticed it was also sending my user ID value:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/81e3007e-2b26-44ed-82cf-150fc3807300/full)

You can probably guess where this is going. Let’s use the console to change it to 0 and see what happens…

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ae4e10ed-c70d-4d12-226d-24d3a3de7500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/02f4206e-bfe4-425d-25b4-59ffb2a2b700/full)

And just like that, I could view all **26k** applications! The 0 meant “return everyone’s applications”.

### Interesting Applications

Let’s explore some of the most interesting applications to get an idea of the impact and what was exposed.

The first one is an in-progress Diplomatic/Consular application from a Third Secretary at the US Department of State:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/41fbde93-2dde-47e5-b811-fc8a15e86e00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/6798940a-09dc-4b5e-dffe-7d4137ec3d00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0298f75e-6855-4ad6-0eee-2986f9290800/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/22cf6356-a885-4f4c-5dca-59b140dd5400/full)

But that’s not all, her **children’s** private information, such as passport and birth certificate, are included too!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/516d0f63-ea6c-4d24-becd-28ce5a5b5f00/full)

Across the pond, there is a similar application for a Defence Advisor at the UK’s Foreign, Commonwealth & Development Office. Her children are exposed too:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/09cd48f1-5cb4-4792-2492-46a3b9623700/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a891f1c7-2303-42a7-96bd-be34cb14f900/full)

Did you know the Chinese seem to love to come to Fiji and invest? This person is bringing **100k** with them, and these types of applications require tons of private information:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b0bc4034-f42f-447f-3e0d-bbeb9b65ec00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/78e8ae66-1e1d-4d58-3bc2-047200699a00/full)

And finally, there is this person who will be missing their friend’s wedding.💔

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9959c675-f5d7-4e66-f593-d84039c9d200/full)

### Other Vulnerabilities

The ImmiHub was riddled with various other vulnerabilities. It almost felt like one of those intentionally vulnerable systems that you must hack as part of a job interview.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b4dba13e-2d22-42f3-e5f2-cf671a028c00/full)

To start, there were admin APIs. You needed to have a valid token to call these, but it didn’t matter if it was a consumer token or an admin one. If it was valid, you could call them, like this one that logged all email communications sent out:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d3518a77-fb89-4dbb-6544-bd9ea001d400/full)

OTPs ripe for the taking!

Or this unauthenticated API that lets you view all user information by an ID number that is easily inc/decremented. It would have been easy to dump all the users. Also notice how it has OTP and password (that is encrypted at least).

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f64cdf3c-3e14-4ae4-de77-bc8958ff9b00/full)

You could also do a similar ID changing trick for the API that lets you view applications. These issues were pervasive throughout the APIs and despite utilizing a JWT, it was either not required or not checked as part of any access controls.

## 🇱🇰 Sri Lanka

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3fdd95b1-4246-4ae1-5a97-83ea70bc9b00/full)

The vulnerable system is called the Readmission Case Management System (RCMS), which is basically a tool EU Member States (and beyond) use to deport people back to Sri Lanka. There is a [handy video](https://www.youtube.com/watch?v=uqXQn6SpbKA) that summarizes it and you can read more about the 3 systems below:

1.  **SL RCMS**, description from [PDF](https://files.catbox.moe/vkr6wp.pdf): *The SL RCMS is a web-based secure IT platform that facilitates government stakeholders and international counterparts to access and process readmission applications between requesting countries (both EU and non-EU states) and Sri Lanka. System was developed by the International Organization for Migration (IOM) in 2020, funded through the European Union (EU) via the EURCAP Facility, and managed by the Department of Immigration and Emigration (DIE), Sri Lanka.*
2.  **FPS**, description from [PDF](https://globalofficebrussels.iom.int/sites/g/files/tmzbdl2636/files/documents/2024-08/ENG_MODEL%2520RCMS%2520brochure%2520%2528E-PDF%2520pages%2529%25202020.pdf): *The FPS allows EU Member States to communicate with authorities in partner countries through a single centralized platform to process readmission applications. The FPS can be deployed in tandem with a Quick-Win Module that enables partner countries to access the Model RCMS within a few weeks. While countries with minimal caseloads can continue to operate through the Quick-Win Module, countries with larger caseloads will require the BPS.*
3.  **BPS**, description from [PDF](https://globalofficebrussels.iom.int/sites/g/files/tmzbdl2636/files/documents/2024-08/ENG_MODEL%2520RCMS%2520brochure%2520%2528E-PDF%2520pages%2529%25202020.pdf): *Customised BPSs are developed and maintained for specific partner countries that process readmission requests made through the FPS. Due to the sensitive nature of these workflows and the information handled, the BPS is hosted within, administered, and audited by the competent authority of the partner country. The Front and Back Process Segments are connected through a secure channel over the internet and support “One-to-Many” connectivity. This provides a single, unified window for a country to communicate with all their partner countries using the same user account and interface.*

[There is also some controversy over it and its lack of safeguards.](https://www.thenewhumanitarian.org/investigations/2025/05/19/iom-rcms-digital-tool-aims-speed-migrant-removals-what-cost)

Now let’s get to the fun stuff!

### Exploiting the RCMS

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/92d8a083-6bad-4cff-f401-3c10f6535e00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d2da60a2-b1f2-4865-3465-7d2368bb5f00/full)

When I looked at the JS code of the sites, I noticed some interesting APIs that let you get the list of users. As a quick test, I went to one in my browser, and it pulled down the list of users successfully – all without any prior authentication. There were accounts from border control, intelligence, and police agencies around the world. The API also returned passwords in an encrypted form.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3d941886-e924-4164-5c4f-bc10723d2a00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4812b5ba-4ca1-450e-f2e7-4e2f8cac3000/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fae9f392-2776-44cb-26c1-cf2eac415300/full)

When you load the site, it calls an API to get session details by token. Since a valid token does not exist, nothing comes back, and you must log in.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ff919170-291b-4b3e-71f4-8f432055f300/full)

Notice the Basic auth? This is what it decodes to:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0b1e5bc1-2b3b-44d9-5618-3f1d81934900/full)

Looking at the code that processed the response of the session API, I determined it may be possible to spoof a valid user with information obtained from the users API. I picked a user from the Sri Lankan State Intelligence Service (SIS) because it sounded pretty cool. To do the spoof, Chrome Overrides was used to override the “getAllSessionDetailsByToken” API response. Only “allSessionDetails” needed to be populated:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5acc3499-5119-43af-4d23-df662c10e000/full)

Yes, they use Gmail 🤷

The Case Status Dashboard would then load with **40k** applications! This same technique could be applied to all 3 sites.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e9477a08-f739-4e52-23ca-f599e55ce400/full)

### Interesting Applications

SIS officers had full access to everything, so I could see all the applications worldwide. Applications are filled out by immigration authorities in the countries and not by travelers.

The first one of interest is from the Embassy of Sri Lanka in Tokyo:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f93fe151-2252-4e35-a73a-9aecffb6a500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/666790f9-099a-4818-361d-c0aca7cdaa00/full)

Here’s another from the Maldives Coast Guard:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c4a79233-12f5-49d3-4a45-01b5dcb1d600/full)

And here is one from Germany’s Central Foreigner Authority. It has fingerprints!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f0e6631f-5f05-4b90-7f7b-a3371e86b800/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fbc03c13-c9fb-43b6-1948-ac0207198b00/full)

This is an example of a travel document that actually allows the readmission:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4a7faa72-6a9d-477d-a85a-1d4fe4eb1000/full)

### Evidence of Compromise

While looking at Kuwait’s account, I noticed that the agency logo looked a bit strange. When going into the settings to view the full image, it was actually a defacement…

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/0475b5a4-3844-4180-ece1-7ed20a98d900/full)

I don’t know how long it has been like that, but it was shocking to see. UnM@SK had already hacked this system before I did and had access for who knows how long. [This person appears to be a prolific defacer.](https://nomatali.com/mazda-kia-cambodia-website-defaced-unmask/)

### Plaintext Passwords

It turns out, all my work to spoof a valid session was unnecessary! If you used the API to view a specific user’s details, it returned their plaintext password!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e258badd-eb3b-4c71-953c-eac49a845300/full)

### By The Numbers

If you are curious what countries use the RCMS, a text file report is available **[here](https://eaton-works.com/rcms-stats.txt)**.

## 🇿🇲 Zambia

Zambia has an online Immigration Management System named ZIMS. It is developed by [dotGov Solutions](https://www.dotgovsolutions.net/). When you go to the site, a simple login is presented. I couldn’t find any obvious problems with it though.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/15e74823-dd44-4f31-52ec-b41c3a29ae00/full)

There was still some code to look at though. In one of the JS files, a reference to “PassportBuffer/NS.SearchPerson.js” seemed very interesting:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/4324143d-aeec-4451-6051-ed5a89716500/full)

That file had another reference to an ASMX web service:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/5744ba99-b83b-4ed5-30ea-b6490a403300/full)

That service had 2 APIs. The interesting one was “SearchPersons” and it took in various search parameters:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/b701956e-fafe-4664-4aa0-f6321cc5bd00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/db3aec1c-3542-4b40-7904-d3c4ea2ba700/full)

It only output XML responses, so I built an app dubbed **ZamWOW** to interface with this API. The app made it easy to search by name, citizenship, or DOB. By searching the name “John”, I was presented with **87k** results:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/06d2e209-850c-4d43-27c7-a5bf54329000/full)

Each result had passport details and photo. This dataset presumably contains anyone who has gone through Zambia immigration. It goes back many years and there are some very interesting people inside!

Here’s **1.2k** North Koreans!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/da3a2249-16f2-43ff-cc53-172117840a00/full)

Some familiar faces have been to Zambia!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/13bd50dc-2f1d-4352-90ac-1af1e3bd9000/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/f39b8f4a-d2ec-42c1-ac34-61f2eb258c00/full)

Other notable travelers include:

-   **Bill Gates**
-   **David Hasselhoff**
-   **Hillary Clinton**
-   **Jill Biden**
-   **Kamala Harris**
-   **Steve Harvey**

The exact number of exposed people is unknown because running a blank search with no parameters would time out, probably because there was too much data to return. According to a [project listing](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3331f637-5183-4f14-ad69-a1b0db08e300/full) on the [dotGov Solutions website](https://www.dotgovsolutions.net/projects), the number is probably over **1 million**.

## 🇬🇭 Ghana

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/42cf99a1-55b4-417d-82fd-6cec30dcc400/full)

The Electronic Consular Information Management Software (eCIMS), developed by [Eagle London](https://www.eagletheagency.com/), was the system used by Ghana for their visas. I located the admin portal for it:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/a907b862-b902-478e-c237-c997a7fd6200/full)

Looking at the JS code, there were some auth-related APIs. Performing a GET on one of them returned the entire list of users… with their MD5 passwords:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/794f6716-630c-473a-1804-abc54e3e7f00/full)

Yes, MD5 in 2026.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/28c937d5-1a7c-4104-51bf-f1b1ffe0c700/full)

It may have been possible to crack a password, but I had a better idea: try to create my own account. When I sent a POST request, it returned a user template. I filled those in, resubmitted the request, and I had an account!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/62790c80-55d8-425e-603b-9b5d20960500/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d073c470-f101-41b6-f267-c58d2329be00/full)

This account could then be used to log in as Super Administrator!

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/1043b5d4-9351-49a5-db52-47a6e5e24900/full)

In here, you could view all **52k** users:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/9d99be2a-7dd4-4966-aa1f-8934d5a5cf00/full)

And view peoples visa applications. Sensitive information, such as passport details and histories, are all exposed. This Canadian noted they previously visited Ghana to support USAID:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/7fd9829c-e92c-4b5c-5796-140a77c6c100/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/ba8f5d0b-0e14-4a15-5423-494ed3c51b00/full)

You could also **change** the visa status to Approved, Refused, etc:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/e5e81c78-3cab-4cb8-950b-5333b17edd00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/c635ac98-ab66-40ad-2935-e4b3373d7b00/full)

Similar to Zambia, it wasn’t possible to download all the visas in 1 request because of an error. But this time, I was able to get an accurate count. By incrementing the visa ID until it started 404’ing, it reached **1,510,023 (1.5 million)**. I also checked for gaps by creating a script that would send requests for random visa IDs between 0 and 1,510,023. No gaps were found after a light run, so I believe the 1.5 million number is accurate.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cae45aeb-8869-42fb-9fb2-8707ba24c500/full)

Also, it turned out the account creation trick was unnecessary. All the APIs were unauthenticated! For example, you could view visa details just by loading an API in the browser:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/2f82714c-5633-4358-ebac-0e3c8155fd00/full)

This system is also now dead, [replaced by a new platform in May](https://www.envoyglobal.com/news-alert/ghana-launches-official-e-visa-platform-for-foreign-nationals/). It’s unclear if this incident had anything to do with it. I looked at the new system and did not find any obvious security flaws.

## Disclosures

All responsible parties were notified Sep 9 of the upcoming Black Hat Europe 2026 briefing (days after acceptance).

### CERT Failures

Vulnerability reports were sent to the CERTs of [Ethiopia](https://www.ethiocert.gov.et/), [Sri Lanka](https://cert.gov.lk/), [Zambia](https://www.cirt.zm/), and [Ghana](https://www.csa.gov.gh/cert-gh) via web forms and email. **None of them responded.** If a CERT won’t respond to a national security issue, what is the point of them even existing? I hope they do better next time.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/cd24af10-ba99-45dc-9a4b-80b4411d9300/full)

There is good news: The CERTs of Nigeria and Fiji *did* respond!

### Disclosing to Nigeria

When I was done probing the Nigerian systems, I pondered how to report it to them. [Nigeria has a CERT](https://cert.gov.ng/), but I opted to report it to a good contact at the US CISA on Dec 8, 2025 to ensure the magnitude of the issue was not lost, and they may have had a way to fast-track it to Nigeria. They ended up relaying the details to ngCERT and I worked with CISA through December 2025 on it.

Unfortunately, CISA stopped responding and I found out the person working the case was lost in some [shakeups](https://www.cybersecuritydive.com/news/cisa-ransomware-warning-program-key-employee-left/808589/) at the agency. No one else at CISA ever reached out to follow up on anything. **The churn at CISA is real, and this is proof of it having consequences outside the US.**

The initial Nigerian response was to take the passport systems offline for “maintenance”:

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/82d0bee6-647c-402d-9117-fef49822c600/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/3cbe93f3-1f9a-4c8a-76e7-d544b90ffd00/full)

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/08157a42-f20a-441e-4154-d1625c507900/full)

This was a promising first step, and many issues were solved in the resulting downtime. A few issues remained throughout 2026, and I worked with them to get everything fixed. For the most part, they are very response and effective.

### Disclosing to Ethiopia

After no response from Ethio-CERT, I found a member of the security team for Ethiopian Airlines on LinkedIn and asked how I could report the vulnerability. They literally responded in 1 minute, and we worked together to resolve it.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/399586e1-10f9-4c78-4a42-0bbb5406f800/full)

🏆🏆🏆

The only negative here is that the vulnerability was reported Feb 22 and resolved on Jun 11 – nearly 4 months later. It should have been resolved faster, but this was a really positive interaction with no drama, so I consider this a win.

### Disclosing to Fiji

Going in, I knew this would probably be the most difficult to get fixed. Conveniently, Fiji has a [new CERT team](https://cyber.gov.fj/), so I reported it to them Feb 4. They repeatedly said they were taking action with the concerned parties, but the actual fixes didn’t show up until Oct 12 (8 months later). Frustrated with the inaction, I also reported the vulnerabilities directly to the developer of the system, [ITGalax](https://itgalax.com/), but never heard anything from them.

When PHP2Shell was revealed, my suspicions were confirmed: Fiji CERT is very much underfunded. They acknowledge this and I hope they can get the funding they need to be more effective. This was a really critical issues and an 8-month resolution time for a national security issue is not good enough.

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/fd93eb80-31d4-4434-e680-176fe189cb00/full)

Reaction to PHP2Shell – Oct 24, 2026

![⚠️ 图片托管失败](https://eaton-works.com/cdn-cgi/imagedelivery/VwwCqBIYNXeyNQwEQ8uyVQ/d2926c77-27c8-46b1-3f6d-4ef26d207800/full)

Oct 18, 2026

### Disclosing to Sri Lanka

After no response from Sri Lanka CERT, I found a developer who worked for the contractor company, [Informatics International](https://www.informaticsint.com/). I sent the details to them on Feb 22 and by Feb 24, everything was fixed.

### Disclosing to Zambia

After no response from ZMCIRT, I found a developer email inside a block of JS code on the ZIMS website and reported it to them. They work for [dotGov Solutions](https://www.dotgovsolutions.net/). I sent the email Feb 22 and the vulnerable web service was taken down by Feb 25.

### Disclosing to Ghana

After no response from Ghana CERT, I sent an email to the public address on the contractor company’s site, [Eagle London](https://www.eagletheagency.com/), on Feb 22. A follow-up was sent Mar 2. On Mar 4, I sent a LinkedIn request to an IT person who works there. On Mar 10, after hearing nothing, an email to the founder of the company finally got the vulnerable system taken down. A little frustrating, but once they knew about the problem, they wasted no time in addressing it.

## What Now?

If there is anything you should take away from this research, it is this:

-   These systems hold reams of highly sensitive information, and give access to powerful national security functions. They were accessible on the open internet and had critical vulnerabilities. Most of them simply should not be online in the first place.
-   What could threat actors and nation states have done with this? Espionage, kidnapping, blackmail, identity theft, let criminals in, etc…
-   Systems vital to national security should be designed by experienced companies. So many different companies and contractors made dumb mistakes.

**This research took months and was done well before this recent AI hack wave. AI now makes hacking like this possible in 1 day with little human effort. Insecurity of foreign government systems is now a global problem.**

Thank you for reading all the way to the end! Safe travels.🛂
