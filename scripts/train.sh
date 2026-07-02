#!/bin/bash
# 训练 → 融合 → (可选)量化。先激活装了 mlx-lm 的环境再运行本脚本。
# 用法: bash scripts/train.sh
set -e

# ====== 按需修改 ======
BASE="mlx-community/Qwen3-4B-Instruct-2507-bf16"   # bf16 非量化底座(重要)
DATA="./data"                                       # 由 2_build_dataset.py 生成
NAME="my-character"                                 # 你的角色英文名(用于文件夹命名)
ITERS=1000
LR=1e-5
LAYERS=8
# =====================

ADAPTER="./adapters/${NAME}"
MODEL_OUT="./${NAME}-model"

echo "==> 1/3 LoRA 训练"
mlx_lm.lora \
  --model "$BASE" --train --data "$DATA" \
  --batch-size 1 --num-layers "$LAYERS" --iters "$ITERS" \
  --learning-rate "$LR" --mask-prompt \
  --adapter-path "$ADAPTER"
# 内存不够: 把 --num-layers 调小(如 4),或加 --max-seq-length 1024

echo "==> 2/3 融合成独立模型"
mlx_lm.fuse --model "$BASE" --adapter-path "$ADAPTER" --save-path "$MODEL_OUT"

echo "==> 3/3 (可选)量化压缩,便于分发"
mlx_lm.convert --hf-path "$MODEL_OUT" -q --mlx-path "${MODEL_OUT}-4bit"

echo "完成。测试(记得带与训练一致的系统提示):"
echo "  mlx_lm.chat --model ${MODEL_OUT} --system-prompt \"你就是<角色>本人……\" --temp 0.6"
