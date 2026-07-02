#!/bin/zsh
# 双击即可完成安装:自动准备运行环境 + 下载模型(约2.3GB)。只需运行一次。
# 之后双击「启动尼采.command」即可对话。
cd "$(dirname "$0")" || exit 1
echo "== 与尼采对话 · 一键安装 =="
echo

# 0) 必须是 Apple 芯片
if [ "$(uname -m)" != "arm64" ]; then
  echo "【无法安装】本模型只支持 Apple 芯片(M 系列)的 Mac;Intel Mac 无法运行(MLX 限制)。"
  echo "按回车键关闭。"; read _; exit 1
fi

# 1) 找一个 3.10+ 的 Python
PY=""
for cand in python3.13 python3.12 python3.11 python3.10 python3; do
  command -v "$cand" >/dev/null 2>&1 || continue
  "$cand" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3,10) else 1)' 2>/dev/null && { PY="$cand"; break; }
done
if [ -z "$PY" ]; then
  echo "【需要先装 Python】你的 Mac 上没有 3.10 以上版本的 Python(系统自带的太旧)。"
  echo "请打开 https://www.python.org/downloads/ 下载 macOS 安装包,一路「继续」装好后,再双击本文件一次。"
  echo "按回车键关闭。"; read _; exit 1
fi
echo "✓ 使用 $("$PY" --version)"

# 2) 创建虚拟环境 mlx-ft(启动尼采.command 会自动启用同目录的它)
if [ ! -f mlx-ft/bin/activate ]; then
  echo "→ 正在创建运行环境……"
  "$PY" -m venv mlx-ft || { echo "创建环境失败。按回车键关闭。"; read _; exit 1; }
fi
source mlx-ft/bin/activate

# 3) 安装 mlx-lm(装进虚拟环境,不动系统)
echo "→ 正在安装 mlx-lm(需联网,约1-3分钟)……"
pip install -q -U pip
pip install -U mlx-lm || { echo "安装失败:请检查网络后,再双击本文件重试。按回车键关闭。"; read _; exit 1; }
echo "✓ mlx-lm 就绪"

# 4) 下载模型(已存在则跳过;直连失败自动换国内镜像;中断后重试可续传)
download_model() {
  python - <<'PYEOF'
from huggingface_hub import snapshot_download
snapshot_download('p6oz/nietzsche-mlx', local_dir='尼采模型-v10')
PYEOF
}
if [ ! -f 尼采模型-v10/config.json ]; then
  echo "→ 正在下载模型(约2.3GB,视网速几分钟到几十分钟,请耐心等待)……"
  if ! download_model; then
    echo "→ 直连 Hugging Face 失败,改用国内镜像 hf-mirror.com 重试……"
    export HF_ENDPOINT="https://hf-mirror.com"
    download_model || { echo "下载失败:请检查网络,稍后再双击本文件重试(已下载的部分会自动续传)。按回车键关闭。"; read _; exit 1; }
  fi
fi
echo "✓ 模型就绪"

# 5) 顺手解除启动器首次运行的系统拦截
xattr -d com.apple.quarantine 启动尼采.command 2>/dev/null

echo
echo "🎉 安装完成!现在双击「启动尼采.command」即可与尼采对话。"
echo "按回车键关闭。"; read _
