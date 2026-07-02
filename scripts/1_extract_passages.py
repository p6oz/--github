#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""从公版文本中切分出'自成一体的段落',作为改写问答的素材。
本脚本不含任何数据;请把你自备的 .txt 放进 --src 指定的目录。
用法: python 1_extract_passages.py --src ./raw --out passages.json
"""
import argparse, json, os, re

def good(t: str, lo: int, hi: int) -> bool:
    if not (lo <= len(t) <= hi):
        return False
    if t[-1] not in "。！？…”』）)":          # 需是完整句子的结尾
        return False
    # 丢掉明显的"元信息/自引用"段(会破坏对话感)
    if re.search(r"第[\d一二三四五六七八九十百]+[页节章卷]", t):
        return False
    if any(k in t for k in ("目录", "版权", "译者", "出版", "参看", "见《", "本书", "本文")):
        return False
    if len(re.findall(r"[A-Za-z]", t)) > len(t) * 0.25:   # 拉丁字符过多(多为引文/注释)
        return False
    return True

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="存放 .txt 的目录")
    ap.add_argument("--out", default="passages.json")
    ap.add_argument("--min", type=int, default=110)
    ap.add_argument("--max", type=int, default=500)
    a = ap.parse_args()

    pool, seen = [], set()
    for fn in sorted(os.listdir(a.src)):
        if not fn.endswith(".txt"):
            continue
        path = os.path.join(a.src, fn)
        try:
            text = open(path, encoding="utf-8").read()
        except UnicodeDecodeError:                       # 兼容 GBK 编码的中文 txt
            text = open(path, encoding="gbk", errors="ignore").read()
        for para in text.splitlines():                   # 兼容 \r\n 换行
            t = para.strip("　 \t")
            if not t or not good(t, a.min, a.max):
                continue
            key = t[:40]
            if key in seen:
                continue
            seen.add(key)
            pool.append({"book": fn[:-4], "text": t})

    json.dump(pool, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    if not pool:
        print("⚠️ 未切出任何段落:请检查 txt 编码(UTF-8/GBK)、段落是否以中文句号/问号/感叹号等结尾。")
    print(f"共切分出 {len(pool)} 段候选,已写入 {a.out}")
    print("下一步:把每段改写成一问一答,存成 qa.jsonl(每行 {\"q\":..,\"a\":..})")

if __name__ == "__main__":
    main()
