#!/bin/sh
# 修复内核树里缺失/损坏的软链接（依据 symlinks.txt，共 118 条）
# 用法：把本脚本和 symlinks.txt 放到内核源码根目录，执行 sh fix_symlinks.sh
set -e
cd "$(dirname "$0")"

[ -f symlinks.txt ] || { echo "ERR: 找不到 symlinks.txt"; exit 1; }

fixed=0
skipped=0
while IFS='|' read -r path target; do
  [ -n "$path" ] || continue
  [ -n "$target" ] || continue

  if [ -L "$path" ] && [ "$(readlink "$path")" = "$target" ]; then
    skipped=$((skipped + 1))
    continue
  fi

  # 不是软链接（普通文件或目录）→ 先备份
  if [ -e "$path" ] && [ ! -L "$path" ]; then
    mv "$path" "$path.pre_fix.$$"
    echo "backup: $path -> $path.pre_fix.$$"
  fi

  mkdir -p "$(dirname "$path")"
  ln -sfn "$target" "$path"
  echo "fixed : $path -> $target"
  fixed=$((fixed + 1))
done < symlinks.txt

echo "-----"
echo "已修复: $fixed   已正确: $skipped"
echo
echo "验证几个关键链接："
for p in kernel/sched_assist drivers/soc/oplus/oplus_wakelock include/linux/sched_assist \
         arch/arm64/boot/dts/vendor drivers/power/oplus; do
  if [ -e "$p" ]; then echo "  OK   $p -> $(readlink "$p")"; else echo "  MISS $p"; fi
done
echo
echo "提示：如果有 .pre_fix.* 备份文件，确认无误后删除：find . -name '*.pre_fix.*' -delete"
