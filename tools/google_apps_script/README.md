# Pawkets Transactional Email Gateway (Google Apps Script)

This directory contains the production-ready Google Apps Script (`Code.gs`) that powers Pawkets' 100% free, unlimited transactional email & OTP service.

## Features
- **Sender identity:** `Pawkets <pawkets.noreply@gmail.com>`.
- **Cute & Professional Templates:** 
  - Styled with Pawkets' signature Forest Mint (`#4A7C59`) and Cream palette.
  - Rendered with distinct 6-digit verification code badges (`[ 4 ] [ 9 ] [ 1 ] [ 8 ] [ 2 ] [ 3 ]`).
  - Tailored subjects, titles, and copy for:
    - `registration` (`🐾 Welcome to Pawkets! Your Verification Code: 123456`)
    - `changePassword` (`🔐 Pawkets Security: Password Reset Code: 123456`)
    - `deleteAccount` (`⚠️ Pawkets: Account Deletion Code: 123456`)
- **Customer Support Integration:** 
  - Accepts in-app support requests (`type: 'support'`), forwards tickets to `pawkets.noreply@gmail.com`, and sends a friendly automated acknowledgement back to the player.

---

## 1-Minute Setup Instructions

1. **Open Google Apps Script:**
   - Log into the Google Account for **`pawkets.noreply@gmail.com`** (or your preferred admin Google account).
   - Go to [script.google.com](https://script.google.com).
   - Open your existing project or click **"New project"**.

2. **Paste Code:**
   - Replace everything in `Code.gs` with the contents of [Code.gs](file:///data/data/com.termux/files/home/recovered/pawkets/tools/google_apps_script/Code.gs).

3. **Deploy as Web App:**
   - Click **Deploy** (blue button in top right) > **Manage deployments** (or **New deployment**).
   - If updating an existing deployment: Click the pencil icon (Edit) > select **Version: New version** > click **Deploy**.
   - If creating a new deployment:
     - Click **Deploy** > **New deployment** > select type **Web app**.
     - **Description:** `Pawkets Email Gateway v1.2.0`
     - **Execute as:** `Me (pawkets.noreply@gmail.com)`
     - **Who has access:** `Anyone` *(Crucial so the mobile app can reach it)*
     - Click **Deploy** and authorize permissions if prompted.
   - Copy the Web App URL (`https://script.google.com/macros/s/.../exec`).

4. **Verify:**
   - The app's [brevo_config.dart](file:///data/data/com.termux/files/home/recovered/pawkets/lib/core/constants/brevo_config.dart) contains the gateway URL. If you created a new URL, update `transactionalEmailUrl`.
