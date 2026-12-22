---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/20167780
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:35:48+08:00
trace_id: 7404912d-d314-42bb-ba03-8920613cd20b
content_hash: 6484765661edbed04178958b4d891ee4820c241a8e4e9ff165819c16c624ec7d
status: synced
tags:
  - Android逆向
  - 编译器保护
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: 一段被控制流平坦化混淆的 native 代码，本质是对 11 字节密文做异或运算，最终解密出字符串 `getPropSafe`。
ai_summary_style: key-points
images_status:
  total: 1
  succeeded: 1
  failed_urls: []
notion_page_id: 43e75244-d011-81c8-9bc5-fc733bb856be
ioc: null
---

> 💡 **AI 总结（key-points）**
>
> 一段被控制流平坦化混淆的 native 代码，本质是对 11 字节密文做异或运算，最终解密出字符串 `getPropSafe`。
> 
> - **数据结构：** `v1202[0]=1` 是 cipher flag，`v1202[1]=14` 是 xor key，从 `v1202[2]` 起存放 11 字节密文。
> - **解密算法：** `ch = cipher[i] ^ (i+1) ^ key ^ 0x0B`，循环 `0xB` 次，输出第 12 字节补 0 作为结尾。
> - **常量合并：** key ^ 0x0B = 14 ^ 11 = 5；Python 侧用 `lambda i: i+1` 作序号函数、`14 ^ 0xB` 作异或常量即可复现。
> - **分支条件：** `(v1161[0] & 1) != 0` 取的是 flag 最低位，据此决定是否进入解密分支。
> - **混淆形态：** 用 `j` 在一组魔数间跳转模拟控制流，还原后只是普通循环，且结果原地写回密文缓冲区。

code:  
[![image](https://cdn.jsdelivr.net/gh/zhiyu-zeng/img@main/img/2026/12/28e188fd46a8903a.png)](https://img2024.cnblogs.com/blog/1813795/202605/1813795-20260526113307875-1151380510.png)

伪代码:

```python
for (i = 0; i < 0xB; i++) {
    ch =
        v1202[i + 2]
        ^ (i + 1)
        ^ v1202[1]
        ^ 0x0B;

    output[i] = ch;
}

output[11] = 0;
```

## Python 复现解密

字符串解密:

```python
def decode(enc, index_func, xor_const):
    out = bytearray()

    for i, b in enumerate(enc):
        out.append(b ^ index_func(i) ^ xor_const)

    return out.decode(errors="ignore")

print(decode(
    b"cbrQrlr^mik",
    lambda i: i + 1,
    14 ^ 0xB
))
```

> out="getPropSafe"

## 控制流平坦化还原

text code:

```cpp
v1202[0] = 1;                       // cipher flag
v1202[1] = 14;                      // xor key
qmemcpy(&v1202[2], "cbrQrlr^mik", 11);// getPropSafe
*(_QWORD *)&v1209[0] = v1119;
v21 = v1120;
v22 = 43470561;
while ( v22 != 1703139737 )
{
  *(_BYTE *)v21 = 0;
  v21 = (size_t *)((char *)v21 + 1);
  if ( v21 == *(size_t **)&v1209[0] )
    v22 = 1703139737;
  else
    v22 = 43470561;
}
*(_QWORD *)v1208 = v1202;
LOBYTE(v1161[0]) = v1202[0];
for ( j = -482054042; ; j = -1477169417 )
{
  while ( 1 )
  {
    while ( j <= -644201365 )
    {
      if ( j > -1383186944 )
      {
        if ( j == -1383186943 )
        {
          *(_QWORD *)&v1206 = v1206 + 1;// index++
        }
        else
        {
          *(_QWORD *)&v1200[0] = &v1206;
          *(_QWORD *)&v1206 = 0;
        }
        j = -644201364;
      }
      else if ( j == -1611158705 )
      {
        v1202[13] = 0;
        v1202[14] = 0;
        **(_BYTE **)v1208 = 0;
        j = 497067201;
      }
      else
      {
        **(_BYTE **)&v1209[0] = v1187;// out[i] = ch
        j = -1383186943;
      }
    }
    if ( j > 497067200 )
      break;
    if ( j == -644201364 )
    {
      if ( (unsigned __int64)v1206 >= 0xB )// break loop
        j = -1611158705;
      else
        j = 1289219465;
    }
    else if ( ((__int64)v1161[0] & 1) != 0 )
    {
      j = -1338378762;
    }
    else
    {
      j = 497067201;
    }
  }
  if ( j != 1289219465 )
    break;
  LOBYTE(v1187) = v1202[v1206 + 2] ^ (v1206 + 1) ^ v1202[1] ^ 0xB;// ch = cipher[i] ^ (i + 1) ^ (xorKey ^ 0xB)
  *(_QWORD *)&v1209[0] = &v1202[v1206 + 2];// out index++, in place modify
}
```

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/20167780](https://www.cnblogs.com/xtyuns/p/20167780)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(33) 评论(0) 收藏
