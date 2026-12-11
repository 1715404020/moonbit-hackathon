#!/usr/bin/env python3
"""
Daily auto-commit script for MoonBit Hackathon.
Runs daily at 02:00 via GitHub Actions or system cron.
Commits an empty commit to keep contribution graph green.
"""

import subprocess
import sys
from datetime import datetime
from pathlib import Path


def run(cmd: list[str], cwd: Path = None) -> tuple[int, str, str]:
    """Run command and return (returncode, stdout, stderr)."""
    result = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    return result.returncode, result.stdout.strip(), result.stderr.strip()


def main():
    repo_root = Path(__file__).parent.parent
    today = datetime.now().strftime("%Y-%m-%d")
    
    # 检查是否已经有今天的提交（避免重复）
    code, stdout, _ = run(["git", "log", "--oneline", "-1", "--since=midnight"], cwd=repo_root)
    if code == 0 and stdout.strip():
        print(f"✅ Already committed today: {stdout.strip()}")
        return 0
    
    # 创建空提交
    msg = f"chore: daily activity {today} 🚀"
    code, stdout, stderr = run(["git", "commit", "--allow-empty", "-m", msg], cwd=repo_root)
    if code != 0:
        print(f"❌ Commit failed: {stderr}")
        return 1
    
    print(f"✅ Committed: {msg}")
    
    # 推送到远程
    code, stdout, stderr = run(["git", "push", "origin", "HEAD"], cwd=repo_root)
    if code != 0:
        print(f"❌ Push failed: {stderr}")
        return 1
    
    print("✅ Pushed to origin")
    return 0


if __name__ == "__main__":
    sys.exit(main())