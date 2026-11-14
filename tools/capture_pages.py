import os
import time
from playwright.sync_api import sync_playwright

CHROME_PATH = r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"
BASE_URL = "http://localhost:8088"
OUTPUT_DIR = r"C:\Users\dell\projects\habit_pet\screenshots"

os.makedirs(OUTPUT_DIR, exist_ok=True)

# List of all pages: (filename, query_param, viewport_height, wait_ms)
PAGES = [
    ("01_splash.png", "splash", 915, 2000),
    ("02_onboarding.png", "onboarding", 1750, 2500),
    ("03_auth_login.png", "auth-login", 915, 2000),
    ("04_auth_register.png", "auth-register", 1000, 2000),
    ("05_dashboard.png", "dashboard", 1400, 3000),
    ("06_habits.png", "habits", 1400, 3000),
    ("07_create_habit.png", "create-habit", 1400, 2500),
    ("08_pet_garden.png", "garden", 1050, 3000),
    ("09_leaderboard.png", "leaderboard", 1350, 3000),
    ("10_profile.png", "profile", 1600, 3000),
    ("11_account_details.png", "account", 1400, 2500),
    ("12_contact.png", "contact", 1200, 2500),
    ("13_privacy_policy.png", "privacy", 1700, 2500),
    ("14_terms_of_service.png", "terms", 1700, 2500),
    ("15_dialog_adventure.png", "dialog-adventure", 915, 2000),
    ("16_dialog_milestone.png", "dialog-milestone", 915, 2000),
    ("17_dialog_evolution.png", "dialog-evolution", 915, 2000),
    ("18_dialog_rewarded_ad.png", "dialog-rewarded-ad", 915, 2000),
    ("19_sheet_quick_action.png", "sheet-quick-action", 915, 2000),
]

def capture_all():
    print(f"Starting screenshot capture to {OUTPUT_DIR}...")
    with sync_playwright() as p:
        browser = p.chromium.launch(
            executable_path=CHROME_PATH,
            headless=True,
            args=["--disable-web-security", "--allow-file-access-from-files"]
        )

        for filename, page_name, height, wait_ms in PAGES:
            target_path = os.path.join(OUTPUT_DIR, filename)
            url = f"{BASE_URL}/?page={page_name}"
            print(f"Capturing [{filename}] from {url} (viewport: 412x{height})...")

            context = browser.new_context(
                viewport={"width": 412, "height": height},
                device_scale_factor=2,
                is_mobile=True,
                has_touch=True,
            )
            page = context.new_page()

            try:
                page.goto(url, wait_until="networkidle", timeout=30000)
            except Exception as e:
                print(f"Navigation note for {url}: {e}")
                page.goto(url)

            # Wait for Flutter rendering / canvas paint
            page.wait_for_timeout(wait_ms)

            # Take full screenshot
            page.screenshot(path=target_path)
            print(f"Saved: {target_path}")

            context.close()

        browser.close()
    print("All screenshots successfully captured!")

if __name__ == "__main__":
    capture_all()
