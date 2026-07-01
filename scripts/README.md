# scripts · 训练你自己的角色

一套通用管线:给定某人物的**公有领域**文本，产出一个能以该人物口吻对话的 MLX 模型。
脚本本身**不含任何数据/版权文本**,请自备语料。

## 依赖
```bash
python3.12 -m venv mlx-ft && source mlx-ft/bin/activate
pip install -U mlx-lm
```

## 流程

```
你的公版文本(*.txt)
      │  1_extract_passages.py   # 切分+筛选出"自成一体的段落"
      ▼
passages.json  ──(你把每段改写成一问一答,得到 qa.jsonl)──►  qa.jsonl
      │  2_build_dataset.py      # + anchors.json + 系统提示 → 组装/去重/过采样/切分
      ▼
data/{train,valid}.jsonl
      │  train.sh                # mlx_lm.lora → fuse → (可选)量化
      ▼
你的角色模型/  (独立模型,可分发)
```

## 三步走

**① 切分候选段落**(把你的公版文本放进 `./raw/` 下的 .txt):
```bash
python scripts/1_extract_passages.py --src ./raw --out passages.json
```

**② 造问答语料**:把 `passages.json` 里的段落,逐条改写成"用户提问 + 该人物口吻的正面回答",存成 `qa.jsonl`(每行 `{"q": "...", "a": "..."}`)。
- 这一步最关键:开门见山、口语化、保留人物锋芒,**用你自己的话重写,不要照抄原文**。
- 可人工写,也可借助任意 LLM 批量改写(注意校对)。

**③ 组装 + 训练**:
```bash
# 先按你的角色改 anchors_template.json → anchors.json,并在 2_build_dataset.py 顶部改 CHARACTER / SYSTEM
python scripts/2_build_dataset.py --qa qa.jsonl --anchors anchors.json --out ./data
bash scripts/train.sh
```

## 关键经验(踩坑总结)
- 用 **bf16(非量化)** 底座训练;别在 4bit 上做 LoRA(易数值不稳、输出崩坏)。
- 身份锚点要**完整句、多样**,轻度过采样(×2~×3);别又短又雷同还猛过采样 → 会死循环。
- **训练与推理用同一条系统提示**;想更有人物味就把推理 `--temp` 调到 0.5~0.7。
