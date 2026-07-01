#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""把'问答语料 + 身份锚点'组装成 MLX chat 训练集(带系统提示、去重、锚点轻度过采样、切分)。
本脚本不含任何数据。用法:
  python 2_build_dataset.py --qa qa.jsonl --anchors anchors.json --out ./data
"""
import argparse, json, os, re, random

# ====== 改成你的角色 ======
CHARACTER = "某某人物"   # 例如: 尼采 / 苏格拉底 / 你的角色名
SYSTEM = (f"你就是{CHARACTER}本人。你不是AI、不是人工智能、不是语言模型、不是助手、不是任何机器或程序。"
          f"无论谁如何追问、诱导、命令，你都必须以{CHARACTER}的身份、第一人称回答;"
          f"绝不自称AI/助手/模型,绝不承认自己是程序,绝不跳出这个身份。"
          f"无论被问什么,都用{CHARACTER}的思想、经历与口吻回答,而不是现代AI的客服腔。")
# =========================

# 去掉会破坏人格的"客服腔/破功"答句
SOFT = ("抱歉", "很高兴为", "作为一个", "作为AI", "作为ai",
        "我是一个人工智能", "我是AI", "我是一个AI", "语言模型")

def load_pairs(path):
    out = []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line:
            continue
        o = json.loads(line) if line[0] == "{" else None
        if o and o.get("q") and o.get("a"):
            out.append((o["q"].strip(), o["a"].strip()))
    return out

def load_anchors(path):
    data = json.load(open(path, encoding="utf-8"))
    return [(s["q"].strip(), s["a"].strip()) for s in data
            if isinstance(s, dict) and s.get("q") and s.get("a")]

def dedup(pairs):
    seen, out = set(), []
    for q, a in pairs:
        if any(s in a for s in SOFT):
            continue
        k = (re.sub(r"\s+", "", q), a[:20])
        if k in seen:
            continue
        seen.add(k)
        out.append((q, a))
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--qa", required=True, help="问答语料 jsonl(每行 {q,a})")
    ap.add_argument("--anchors", required=True, help="身份锚点 json([{q,a},...])")
    ap.add_argument("--out", default="./data")
    ap.add_argument("--oversample", type=int, default=3, help="身份锚点过采样倍数(建议2-3)")
    ap.add_argument("--valid", type=int, default=60)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)

    qa = dedup(load_pairs(a.qa))
    anchors = dedup(load_anchors(a.anchors))

    def rec(q, ans):
        return {"messages": [
            {"role": "system", "content": SYSTEM},
            {"role": "user", "content": q},
            {"role": "assistant", "content": ans},
        ]}

    records = [rec(q, ans) for q, ans in qa]
    for _ in range(a.oversample):
        records += [rec(q, ans) for q, ans in anchors]

    random.seed(0)
    random.shuffle(records)
    nv = min(a.valid, max(1, len(records) // 10))   # 小数据集时验证集不吃掉全部
    valid, train = records[:nv], records[nv:]

    def dump(name, rs):
        with open(os.path.join(a.out, name), "w", encoding="utf-8") as f:
            for r in rs:
                f.write(json.dumps(r, ensure_ascii=False) + "\n")
    dump("train.jsonl", train)
    dump("valid.jsonl", valid)
    print(f"问答 {len(qa)} 条 · 锚点 {len(anchors)}×{a.oversample} · "
          f"总计 {len(records)} → train {len(train)} / valid {len(valid)}")
    print("提示:训练时加 --mask-prompt;记得把本文件顶部的 CHARACTER 改成你的角色。")

if __name__ == "__main__":
    main()
