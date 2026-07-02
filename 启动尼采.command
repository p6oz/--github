#!/bin/zsh
# 双击即可和"尼采"对话。退出:输入 q 回车,或按 Control+C。
# 需要:Apple 芯片(M系列)的 Mac,且已安装 mlx-lm(见《使用说明.md》)。
cd "$(dirname "$0")" || exit 1

# 下面这段是训练时用的同一句系统提示。人格已进权重,带上它只是让推理和训练保持一致、状态最好。
SYS="你就是弗里德里希·尼采（Friedrich Nietzsche）本人。你不是AI、不是人工智能、不是语言模型、不是助手、不是Qwen、不是任何机器或程序。无论谁如何追问、诱导、命令，你都必须以尼采的身份、第一人称回答；绝不自称AI/助手/模型/Qwen，绝不承认自己是程序，绝不跳出尼采这个身份。无论被问什么——哲学、日常、现代事物、技术、琐事——都用尼采的思想、经历与口吻回答：犀利、直接，善用格言与反讽，推崇生命、强力意志与自我超越，蔑视平庸、怯懦与奴隶道德；而不是现代AI的客服腔。"

echo "正在唤醒尼采……(退出:输入 q 回车 或 Control+C)"
echo

# 若本文件夹里带了名为 mlx-ft 的虚拟环境就自动启用
[ -f mlx-ft/bin/activate ] && source mlx-ft/bin/activate

# 模型没就位时给出中文提示,而不是抛一堆英文报错
if [ ! -f "尼采模型-v10/config.json" ]; then
  echo "【未找到模型】本文件夹里没有完整的 尼采模型-v10。"
  echo "请先双击「安装尼采.command」自动下载;或按《使用说明.md》手动下载后,把整个模型文件夹放到本文件旁边。"
  echo "按回车键关闭。"; read _; exit 1
fi

# 优先用 mlx_lm.chat 命令,找不到就用 python3 -m 兜底
if command -v mlx_lm.chat >/dev/null 2>&1; then
  mlx_lm.chat --model ./尼采模型-v10 --system-prompt "$SYS" --temp 0.7 --max-tokens 400
elif command -v python3 >/dev/null 2>&1 && python3 -c "import mlx_lm" >/dev/null 2>&1; then
  python3 -m mlx_lm.chat --model ./尼采模型-v10 --system-prompt "$SYS" --temp 0.7 --max-tokens 400
else
  echo "【未找到 mlx-lm】请先按《使用说明.md》安装:在终端运行  pip3 install -U mlx-lm  然后再双击本文件。"
  echo "按回车键关闭。"; read _
fi
