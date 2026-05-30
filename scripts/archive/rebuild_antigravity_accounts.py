#!/usr/bin/env python3
"""
Rebuild all 13 Antigravity accounts from scratch.
Backs up old configs, creates fresh credential files, and updates provider_pools.json.
"""

import json
import os
import shutil
from pathlib import Path
from datetime import datetime

# All 13 accounts with refresh tokens
ACCOUNTS = [
    {"email": "xxiliarlxx@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "iliarl353@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "ourneeds.inc@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "alvarbtchmnnn@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "252iliarl@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "slots2472@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "rightatyourdoor33@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "rlmusic05@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "izzyrlmusic@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "u3804759745@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "bagginsb577@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "leenakata88@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"},
    {"email": "j34114095@gmail.com", "refresh_token": "<REDACTED_REFRESH_TOKEN>"}
]

TIMESTAMP = int(datetime.now().timestamp() * 1000)
BASE_DIR = Path(__file__).parent.parent
ANTIGRAVITY_DIR = BASE_DIR / "configs" / "antigravity"
POOLS_FILE = BASE_DIR / "configs" / "provider_pools.json"

def main():
    # 1. Backup old antigravity directory
    if ANTIGRAVITY_DIR.exists():
        backup_dir = BASE_DIR / "configs" / f"antigravity_backup_{TIMESTAMP}"
        print(f"📦 Backing up {ANTIGRAVITY_DIR} → {backup_dir}")
        shutil.copytree(ANTIGRAVITY_DIR, backup_dir)
        shutil.rmtree(ANTIGRAVITY_DIR)

    # 2. Create fresh antigravity directory
    ANTIGRAVITY_DIR.mkdir(parents=True, exist_ok=True)
    print(f"📁 Created fresh {ANTIGRAVITY_DIR}")

    # 3. Create credential files for all 13 accounts
    cred_template = {
        "refresh_token": "",
        "access_token": "",
        "expiry_date": 0,
        "token_type": "Bearer",
        "scope": "https://www.googleapis.com/auth/cloud-platform https://www.googleapis.com/auth/userinfo.email"
    }

    for idx, account in enumerate(ACCOUNTS):
        cred_file = ANTIGRAVITY_DIR / f"{TIMESTAMP}_{idx}_oauth_creds.json"
        cred_data = cred_template.copy()
        cred_data["refresh_token"] = account["refresh_token"]

        with open(cred_file, "w") as f:
            json.dump(cred_data, f, indent=2)

        print(f"✅ Created {cred_file.name} for {account['email']}")

    # 4. Update provider_pools.json
    with open(POOLS_FILE, "r") as f:
        pools = json.load(f)

    # Replace gemini-antigravity array with all 13 accounts
    new_antigravity_pools = []
    for idx, account in enumerate(ACCOUNTS):
        pool_entry = {
            "ANTIGRAVITY_OAUTH_CREDS_FILE_PATH": f"./configs/antigravity/{TIMESTAMP}_{idx}_oauth_creds.json",
            "checkModelName": "claude-sonnet-4-5-20250929",
            "checkHealth": False,
            "customName": account["email"]
        }
        new_antigravity_pools.append(pool_entry)

    pools["gemini-antigravity"] = new_antigravity_pools

    with open(POOLS_FILE, "w") as f:
        json.dump(pools, f, indent=2)

    print(f"\n🔄 Updated {POOLS_FILE} with all 13 accounts")
    print(f"\n✨ Done! All 13 Antigravity accounts configured.")
    print(f"\nNext step: Restart the proxy with ./scripts/safe-restart.sh")

if __name__ == "__main__":
    main()
