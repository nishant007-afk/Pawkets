/**
 * Pawkets - Google Apps Script Transactional Email Gateway
 *
 * Handles:
 *  1. Cute & professional OTP verification emails (Registration, Password Reset, Account Deletion)
 *  2. Customer support message forwarding & automated acknowledgement
 *
 * Deploy instructions:
 *  - Open https://script.google.com under your desired Google account (ideally pawkets.noreply@gmail.com)
 *  - Paste this code into Code.gs
 *  - Click "Deploy" > "New deployment"
 *  - Select "Web app"
 *  - Execute as: "Me"
 *  - Who has access: "Anyone"
 *  - Copy the Web App URL and configure it in Pawkets.
 */

var SENDER_EMAIL = "pawkets.noreply@gmail.com";
var SENDER_NAME = "Pawkets";

function doPost(e) {
  try {
    if (!e || !e.postData || !e.postData.contents) {
      return jsonResponse({ error: "Missing post body." }, 400);
    }

    var payload = JSON.parse(e.postData.contents);
    var type = payload.type;

    if (type === "otp") {
      return handleOtp(payload);
    } else if (type === "support") {
      return handleSupport(payload);
    } else {
      return jsonResponse({ error: "Unsupported request type: " + type }, 400);
    }
  } catch (err) {
    return jsonResponse({ error: err.toString() }, 500);
  }
}

function doGet(e) {
  return jsonResponse({
    status: "ok",
    service: "Pawkets Email Gateway",
    version: "1.2.0"
  });
}

function handleOtp(data) {
  var toEmail = (data.toEmail || "").trim();
  var recipientName = (data.recipientName || "").trim() || "Adventurer";
  var otpCode = (data.otpCode || "").trim();
  var reason = data.reason || "registration";

  if (!toEmail || !otpCode) {
    return jsonResponse({ error: "Missing toEmail or otpCode." }, 400);
  }

  var details = getEmailDetails(reason, recipientName, otpCode);
  var htmlBody = buildOtpHtml(details, recipientName, otpCode);
  var plainText = buildOtpPlainText(details, recipientName, otpCode);

  sendEmail({
    to: toEmail,
    subject: details.subject,
    htmlBody: htmlBody,
    plainText: plainText
  });

  return jsonResponse({ status: "ok", message: "OTP email dispatched." });
}

function handleSupport(data) {
  var userEmail = (data.userEmail || "").trim();
  var userName = (data.userName || "").trim() || "User";
  var topic = (data.topic || "").trim() || "General Inquiry";
  var message = (data.message || "").trim();

  if (!userEmail || !message) {
    return jsonResponse({ error: "Missing userEmail or message." }, 400);
  }

  // Forward ticket to Pawkets admin inbox
  var adminSubject = "📩 Pawkets Support Ticket [" + topic + "] from " + userName;
  var adminBody = "User: " + userName + " (" + userEmail + ")\nTopic: " + topic + "\n\nMessage:\n" + message;
  
  sendEmail({
    to: SENDER_EMAIL,
    subject: adminSubject,
    plainText: adminBody,
    htmlBody: "<p><strong>User:</strong> " + escapeHtml(userName) + " (" + escapeHtml(userEmail) + ")</p>" +
              "<p><strong>Topic:</strong> " + escapeHtml(topic) + "</p><hr/><p style='white-space:pre-wrap;'>" +
              escapeHtml(message) + "</p>"
  });

  // Send cute automated confirmation back to user
  var userSubject = "🐾 We received your message! — Pawkets Support";
  var userHtml = buildSupportAckHtml(userName, topic);
  sendEmail({
    to: userEmail,
    subject: userSubject,
    plainText: "Hi " + userName + ",\n\nThanks for reaching out! We received your ticket regarding \"" + topic + "\" and our team will get back to you shortly.\n\nWarmly,\nThe Pawkets Team",
    htmlBody: userHtml
  });

  return jsonResponse({ status: "ok", message: "Support ticket forwarded." });
}

function getEmailDetails(reason, name, code) {
  switch (reason) {
    case "registration":
      return {
        subject: "🐾 Welcome to Pawkets! Your Verification Code: " + code,
        badge: "✨ WELCOME ABOARD",
        title: "Welcome to Pawkets, " + escapeHtml(name) + "!",
        iconEmoji: "🐾",
        description: "Your pocket pet companion is excited to meet you! To activate your account and begin your habit-building journey, please enter the verification code below in the app:",
        expiryText: "This code is valid for 5 minutes and can only be used once."
      };
    case "changePassword":
      return {
        subject: "🔐 Pawkets Security: Password Reset Code: " + code,
        badge: "🔒 SECURITY VERIFICATION",
        title: "Password Reset Request",
        iconEmoji: "🔑",
        description: "We received a request to change the password for your Pawkets account. If you made this request, please use this 6-digit code to proceed:",
        expiryText: "This code is valid for 5 minutes. If you did not request a password change, please ignore this email or reach out to support."
      };
    case "deleteAccount":
      return {
        subject: "⚠️ Pawkets: Account Deletion Code: " + code,
        badge: "⚠️ DANGER ZONE",
        title: "Confirm Account Deletion",
        iconEmoji: "🗑️",
        description: "We received a request to permanently delete your Pawkets account and all associated habit pet progress. To confirm deletion, enter this code:",
        expiryText: "This action is permanent and cannot be undone. If you did not request this, please secure your account immediately."
      };
    default:
      return {
        subject: "🐾 Pawkets: Verification Code: " + code,
        badge: "🔐 VERIFICATION",
        title: "Verification Code",
        iconEmoji: "🐾",
        description: "Please use the following 6-digit code to verify your identity in Pawkets:",
        expiryText: "This code is valid for 5 minutes and can only be used once."
      };
  }
}

function buildOtpHtml(details, name, code) {
  var digits = code.split("");
  var digitBoxesHtml = "";
  for (var i = 0; i < digits.length; i++) {
    digitBoxesHtml += 
      "<div style=\"display:inline-block; width:44px; height:52px; line-height:52px; margin:0 4px; background:#FFFFFF; border:2px solid #4A7C59; border-radius:10px; font-family:'Courier New',Courier,monospace; font-size:28px; font-weight:800; color:#2A5038; text-align:center; box-shadow:0 2px 6px rgba(74,124,89,0.15);\">" +
        escapeHtml(digits[i]) +
      "</div>";
  }

  return "<!DOCTYPE html>" +
  "<html>" +
  "<head>" +
    "<meta charset='utf-8'>" +
    "<meta name='viewport' content='width=device-width, initial-scale=1.0'>" +
    "<title>" + escapeHtml(details.subject) + "</title>" +
  "</head>" +
  "<body style='margin:0; padding:0; background-color:#F5F3EF; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif; color:#2D3748; line-height:1.6;'>" +
    "<table width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#F5F3EF; padding:32px 16px;'>" +
      "<tr>" +
        "<td align='center'>" +
          "<table width='100%' border='0' cellpadding='0' cellspacing='0' style='max-width:540px; background-color:#FFFFFF; border-radius:20px; overflow:hidden; box-shadow:0 8px 24px rgba(0,0,0,0.06); border:1px solid #EAE6DF;'>" +
            // Header Bar
            "<tr>" +
              "<td style='background:linear-gradient(135deg, #4A7C59 0%, #345B40 100%); padding:28px 24px; text-align:center;'>" +
                "<div style='font-size:36px; margin-bottom:6px;'>" + details.iconEmoji + "</div>" +
                "<h1 style='margin:0; font-size:22px; font-weight:800; color:#FFFFFF; letter-spacing:1px; text-transform:uppercase;'>PAWKETS</h1>" +
                "<p style='margin:4px 0 0 0; font-size:12px; color:#D2E8D8; letter-spacing:0.5px;'>Pocket companions for daily habit mastery</p>" +
              "</td>" +
            "</tr>" +
            // Content Body
            "<tr>" +
              "<td style='padding:32px 28px;'>" +
                "<div style='display:inline-block; padding:4px 12px; background:#EEF6F0; border-radius:20px; font-size:11px; font-weight:700; color:#4A7C59; letter-spacing:0.8px; margin-bottom:14px;'>" +
                  details.badge +
                "</div>" +
                "<h2 style='margin:0 0 12px 0; font-size:20px; font-weight:700; color:#1A202C;'>" +
                  details.title +
                "</h2>" +
                "<p style='margin:0 0 24px 0; font-size:14px; color:#4A5568; line-height:1.6;'>" +
                  details.description +
                "</p>" +
                // OTP Code Display Box
                "<div style='background:#F7FAF8; border:1px solid #D6E8DC; border-radius:14px; padding:24px 16px; text-align:center; margin:24px 0;'>" +
                  "<div style='font-size:12px; font-weight:700; text-transform:uppercase; letter-spacing:1.5px; color:#4A7C59; margin-bottom:12px;'>Your Verification Code</div>" +
                  "<div style='margin-bottom:12px; white-space:nowrap;'>" +
                    digitBoxesHtml +
                  "</div>" +
                  "<div style='font-size:12px; color:#718096; font-weight:500;'>" +
                    "⏱️ " + details.expiryText +
                  "</div>" +
                "</div>" +
                // Security Alert Box
                "<div style='background:#FFFDF7; border-left:4px solid #E78B43; border-radius:6px; padding:12px 14px; margin-top:24px;'>" +
                  "<p style='margin:0; font-size:12px; color:#7B5B2E; line-height:1.5;'>" +
                    "<strong>Security Tip:</strong> Never share this verification code with anyone. Pawkets staff will never ask for your code or password." +
                  "</p>" +
                "</div>" +
              "</td>" +
            "</tr>" +
            // Footer
            "<tr>" +
              "<td style='background:#FAFAF9; padding:20px 24px; text-align:center; border-top:1px solid #EAE6DF;'>" +
                "<p style='margin:0 0 6px 0; font-size:12px; color:#718096; font-weight:500;'>Sent with 💚 by the Pawkets Team</p>" +
                "<p style='margin:0; font-size:11px; color:#A0AEC0;'>Need help? Contact us at <a href='mailto:pawkets.noreply@gmail.com' style='color:#4A7C59; text-decoration:none; font-weight:600;'>pawkets.noreply@gmail.com</a></p>" +
              "</td>" +
            "</tr>" +
          "</table>" +
        "</td>" +
      "</tr>" +
    "</table>" +
  "</body>" +
  "</html>";
}

function buildOtpPlainText(details, name, code) {
  return "PAWKETS - Pocket Companions for Daily Habits\n" +
         "===========================================\n\n" +
         details.title + "\n\n" +
         details.description + "\n\n" +
         "YOUR VERIFICATION CODE: " + code + "\n\n" +
         details.expiryText + "\n\n" +
         "Security Note: Never share this code with anyone. Pawkets staff will never ask for your code.\n\n" +
         "Need help? Contact pawkets.noreply@gmail.com\n" +
         "Sent with love by Pawkets.";
}

function buildSupportAckHtml(name, topic) {
  return "<!DOCTYPE html><html><body style='font-family:sans-serif; background:#F5F3EF; padding:24px; color:#2D3748;'>" +
    "<div style='max-width:500px; margin:0 auto; background:#FFF; border-radius:16px; padding:24px; border:1px solid #EAE6DF;'>" +
      "<h2 style='color:#4A7C59; margin-top:0;'>🐾 We received your message!</h2>" +
      "<p>Hi <strong>" + escapeHtml(name) + "</strong>,</p>" +
      "<p>Thank you for reaching out to Pawkets Support regarding <em>" + escapeHtml(topic) + "</em>. Our team has received your ticket and will get back to you shortly.</p>" +
      "<p style='color:#718096; font-size:13px;'>If you have additional details or screenshots, feel free to reply directly to this email.</p>" +
      "<hr style='border:none; border-top:1px solid #EAE6DF; margin:20px 0;'/>" +
      "<p style='font-size:12px; color:#A0AEC0;'>Pawkets Support • pawkets.noreply@gmail.com</p>" +
    "</div></body></html>";
}

function sendEmail(mail) {
  var options = {
    name: SENDER_NAME,
    replyTo: SENDER_EMAIL
  };

  if (mail.htmlBody) {
    options.htmlBody = mail.htmlBody;
  }

  // If pawkets.noreply@gmail.com is configured as an alias on this Gmail account,
  // we can explicitly set it as the 'from' header.
  try {
    var aliases = GmailApp.getAliases();
    for (var i = 0; i < aliases.length; i++) {
      if (aliases[i].toLowerCase() === SENDER_EMAIL.toLowerCase()) {
        options.from = aliases[i];
        break;
      }
    }
  } catch (e) {
    // If running in basic MailApp scope or alias lookup fails, fallback silently
  }

  try {
    GmailApp.sendEmail(mail.to, mail.subject, mail.plainText || "", options);
  } catch (e) {
    // Fallback to MailApp if GmailApp fails
    MailApp.sendEmail({
      to: mail.to,
      subject: mail.subject,
      body: mail.plainText || "",
      htmlBody: mail.htmlBody,
      name: SENDER_NAME,
      replyTo: SENDER_EMAIL
    });
  }
}

function jsonResponse(data, statusCode) {
  var output = ContentService.createTextOutput(JSON.stringify(data));
  output.setMimeType(ContentService.MimeType.JSON);
  return output;
}

function escapeHtml(text) {
  if (!text) return "";
  return String(text)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#039;");
}
