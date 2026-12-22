---
title: Hello World
source: https://www.cnblogs.com/xtyuns/p/22542219
source_host: www.cnblogs.com
clip_date: 2026-12-22T10:38:05+08:00
trace_id: 6b219514-f0ad-46e6-af17-e1bdbfba9803
content_hash: 5ab6c6feba2f3d5628d3e6212fc921677f229919cdeabd4993b86404e2eab1e2
status: synced
tags: []
series: null
feed_source: xtyuns·Android逆向/JSVMP
ai_summary: null
ai_summary_style: null
images_status:
  total: 0
  succeeded: 0
  failed_urls: []
notion_page_id: 43e75244-d011-81ea-91ac-c0e67030495b
ioc: null
---

## check VMOS app

```bash
#!/system/bin/sh
process_names=("ueventd" "servicemanager" "installd" "surfaceflinger" "netd" "system_server")
pkgNames=()
sdk=$(getprop ro.build.version.sdk)
multiple_instance_detected=false

for process_name in "${process_names[@]}"
do
  if [ $sdk -eq 23 ]; then
    pids=$(busybox pidof $process_name)
  else
    pids=$(pidof $process_name)
  fi
  pid_count=$(echo "$pids" | awk 'END {print NF}')

  if [ $pid_count -gt 1 ]; then
    multiple_instance_detected=true
    echo "Multiple instances of $process_name detected!"

    # Perform actions for each PID found
    for pid in $pids
    do
      uid=$(cat /proc/$pid/status | grep "Uid" | awk '{print $2}')
      if [ $uid -ne 0 ] && [ $uid -ge 10000 ]; then
        if [ $sdk -eq 23 ]; then
          packageName=$(cat /data/system/packages.list | grep $uid | awk -F' ' '{printf$1}')
        else
          packageName=$(pm list packages --uid $uid | awk -F':' '{printf$2}' | awk -F' ' '{printf$1}')
        fi
        pkgNames+=("${packageName}")
      fi
    done
  fi

  if $multiple_instance_detected; then
    break
  fi
done

if ! $multiple_instance_detected; then
  echo "No multiple instances detected."
else
  pkgSize=${#pkgNames[@]}
  if [ $pkgSize -gt 0 ]; then
    value=""
    for pkg in "${pkgNames[@]}"
    do
      value="${pkg},"
    done
    value="${value%?}"
    if [ -z "${value}" ]; then
      echo "No multiple instances detected."
    else
      am broadcast -a VMOS_DETECT --esa pkgNames ${value}
    fi
  fi
fi
```

作者：xtyuns

出处： [https://www.cnblogs.com/xtyuns/p/22542219](https://www.cnblogs.com/xtyuns/p/22542219)

版权：本作品采用「 [署名-非商业性使用-相同方式共享 4.0 国际](https://creativecommons.org/licenses/by-nc-sa/4.0/) 」许可协议进行许可。

posted @ [xtyuns](https://www.cnblogs.com/xtyuns) 阅读(26) 评论(0) 收藏
