/**
 * Pawkets - Google Apps Script Transactional Email Gateway v1.3.4
 * Sender: Pawkets <pawkets.noreply@gmail.com>
 *
 * Updates:
 *  - Added diagnostic telemetry (quota, method, effectiveUser)
 *  - Added testSendOtp() runner for one-click authorization & debugging in Script Editor
 *  - Enhanced logging to Google Apps Script Executions console
 *  - Removed OTP code from email subject lines (privacy & security protected)
 *  - Pure ASCII & safe HTML entities to prevent question mark diamond glyphs
 *  - Crisp Pawkets brand emblem badge ('P' on emerald gradient)
 *  - Unified, single-tap copyable OTP code display block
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
    console.error("doPost handler error: " + err.toString());
    return jsonResponse({ error: err.toString() }, 500);
  }
}

function doGet(e) {
  var effectiveUser = "";
  var quota = -1;
  try {
    effectiveUser = Session.getEffectiveUser().getEmail();
  } catch (err) {}
  try {
    quota = MailApp.getRemainingDailyQuota();
  } catch (err) {}

  return jsonResponse({
    status: "ok",
    service: "Pawkets Email Gateway",
    version: "1.3.4",
    account: effectiveUser,
    remainingDailyQuota: quota
  });
}

function handleOtp(data) {
  var toEmail = (data.toEmail || "").trim();
  var recipientName = (data.recipientName || "").trim() || "there";
  var otpCode = (data.otpCode || "").trim();
  var reason = data.reason || "registration";

  if (!toEmail || !otpCode) {
    return jsonResponse({ error: "Missing toEmail or otpCode." }, 400);
  }

  var details = getEmailDetails(reason, recipientName);
  var htmlBody = buildOtpHtml(details, recipientName, otpCode);
  var plainText = buildOtpPlainText(details, recipientName, otpCode);

  var sendResult = sendEmail({
    to: toEmail,
    subject: details.subject,
    htmlBody: htmlBody,
    plainText: plainText
  });

  return jsonResponse({
    status: "ok",
    message: "OTP email dispatched.",
    sentTo: toEmail,
    method: sendResult.method,
    account: sendResult.effectiveUser,
    remainingDailyQuota: sendResult.remainingDailyQuota
  });
}

function handleSupport(data) {
  var userEmail = (data.userEmail || "").trim();
  var userName = (data.userName || "").trim() || "Pawkets User";
  var topic = (data.topic || "").trim() || "General Inquiry";
  var message = (data.message || "").trim();

  if (!userEmail || !message) {
    return jsonResponse({ error: "Missing userEmail or message." }, 400);
  }

  var adminSubject = "Pawkets Support [" + topic + "] from " + userName;
  var adminBody = "User: " + userName + " (" + userEmail + ")\nTopic: " + topic + "\n\nMessage:\n" + message;

  sendEmail({
    to: SENDER_EMAIL,
    subject: adminSubject,
    plainText: adminBody,
    htmlBody: "<div style='font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,sans-serif; color:#1E2420;'>" +
              "<p><strong>User:</strong> " + escapeHtml(userName) + " (" + escapeHtml(userEmail) + ")</p>" +
              "<p><strong>Topic:</strong> " + escapeHtml(topic) + "</p>" +
              "<hr style='border:none; border-top:1px solid #DCE2D7;'/>" +
              "<p style='white-space:pre-wrap;'>" + escapeHtml(message) + "</p></div>"
  });

  var userSubject = "We received your message - Pawkets Support";
  var userHtml = buildSupportAckHtml(userName, topic);
  sendEmail({
    to: userEmail,
    subject: userSubject,
    plainText: "Hi " + userName + ",\n\nThanks for reaching out to Pawkets Support regarding \"" + topic + "\". We received your message and will reply soon.\n\nPawkets Support",
    htmlBody: userHtml
  });

  return jsonResponse({ status: "ok", message: "Support ticket forwarded." });
}

function getEmailDetails(reason, name) {
  var safeName = escapeHtml(name);
  switch (reason) {
    case "registration":
      return {
        subject: "Your Pawkets verification code",
        pill: "Welcome",
        pillBg: "#E7F1EA",
        pillText: "#355D41",
        accent: "#4A7C59",
        title: "Welcome to Pawkets, " + safeName,
        description: "Your companion is waiting in the sanctuary. Enter this 6-digit code in the app to verify your email and finish setting up your account.",
        footnote: "Didn't create a Pawkets account? You can safely ignore this email - never share this code with anyone."
      };
    case "changePassword":
      return {
        subject: "Reset your Pawkets password",
        pill: "Password Reset",
        pillBg: "#E7F1EA",
        pillText: "#355D41",
        accent: "#4A7C59",
        title: "Reset your password",
        description: "Hi " + safeName + ", enter this 6-digit code in Pawkets to confirm your password change.",
        footnote: "Didn't request a password reset? You can safely ignore this email - never share this code with anyone."
      };
    case "deleteAccount":
      return {
        subject: "Confirm Pawkets account deletion",
        pill: "Account Deletion",
        pillBg: "#FEF2F2",
        pillText: "#B91C1C",
        accent: "#DC2626",
        title: "Confirm account deletion",
        description: "Hi " + safeName + ", enter this 6-digit code in the app to permanently delete your Pawkets account and habit history.",
        footnote: "This action is permanent and cannot be undone. If you didn't request this, ignore this email and secure your account."
      };
    default:
      return {
        subject: "Your Pawkets verification code",
        pill: "Verification",
        pillBg: "#E7F1EA",
        pillText: "#355D41",
        accent: "#4A7C59",
        title: "Verify your email",
        description: "Hi " + safeName + ", enter this 6-digit code in Pawkets to continue.",
        footnote: "Didn't request this? You can safely ignore this email - never share this code with anyone."
      };
  }
}

function buildOtpHtml(details, name, code) {
  return "<!DOCTYPE html>" +
  "<html lang='en'>" +
  "<head>" +
    "<meta charset='utf-8'>" +
    "<meta name='viewport' content='width=device-width, initial-scale=1.0'>" +
    "<title>" + escapeHtml(details.subject) + "</title>" +
  "</head>" +
  "<body style='margin:0; padding:0; background-color:#F5F6F2; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif; color:#1E2420; -webkit-font-smoothing:antialiased;'>" +
    "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#F5F6F2; padding:36px 16px;'>" +
      "<tr>" +
        "<td align='center'>" +
          "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='max-width:480px; background-color:#FFFFFF; border-radius:22px; border:1px solid #DCE2D7; border-bottom:3px solid #CBD4C4; overflow:hidden;'>" +
            // Header lockup with crisp brand emblem
            "<tr>" +
              "<td style='padding:24px 28px 18px 28px; border-bottom:1px solid #ECEFE8;'>" +
                "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0'>" +
                  "<tr>" +
                    "<td width='52' valign='middle'>" +
                      "<div style='width:46px; height:46px; line-height:46px; background:linear-gradient(135deg, #4A7C59 0%, #355D41 100%); border-radius:13px; text-align:center; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif; font-size:24px; font-weight:800; color:#FFFFFF; letter-spacing:-0.5px;'>P</div>" +
                    "</td>" +
                    "<td valign='middle' style='padding-left:12px;'>" +
                      "<div style='font-size:18px; font-weight:800; color:#1E2420; letter-spacing:-0.3px; line-height:1.2;'>Pawkets</div>" +
                      "<div style='font-size:12px; color:#556058; margin-top:2px;'>Your daily habit sanctuary</div>" +
                    "</td>" +
                    "<td align='right' valign='middle'>" +
                      "<span style='display:inline-block; padding:5px 11px; background-color:" + details.pillBg + "; border-radius:999px; font-size:11px; font-weight:700; color:" + details.pillText + "; letter-spacing:0.2px;'>" +
                        details.pill +
                      "</span>" +
                    "</td>" +
                  "</tr>" +
                "</table>" +
              "</td>" +
            "</tr>" +
            // Body
            "<tr>" +
              "<td style='padding:26px 28px 28px 28px;'>" +
                "<h1 style='margin:0 0 10px 0; font-size:21px; font-weight:800; color:#1E2420; letter-spacing:-0.3px; line-height:1.3;'>" +
                  details.title +
                "</h1>" +
                "<p style='margin:0 0 22px 0; font-size:14px; color:#556058; line-height:1.6;'>" +
                  details.description +
                "</p>" +
                // Unified OTP Code Box (single block, copy-paste friendly)
                "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#ECEFE8; border:1px solid #DCE2D7; border-bottom:2px solid #CBD4C4; border-radius:16px;'>" +
                  "<tr>" +
                    "<td align='center' style='padding:22px 16px 20px 16px;'>" +
                      "<div style='font-size:11px; font-weight:700; text-transform:uppercase; letter-spacing:1.5px; color:#556058; margin-bottom:10px;'>Verification Code</div>" +
                      "<div style=\"font-family:ui-monospace,SFMono-Regular,Menlo,Monaco,Consolas,'Courier New',monospace; font-size:38px; font-weight:800; letter-spacing:8px; color:#1E2420; user-select:all; -webkit-user-select:all; padding-left:8px; line-height:1.2;\">" +
                        escapeHtml(code) +
                      "</div>" +
                      "<div style='margin-top:12px; font-size:12px; font-weight:600; color:#556058;'>" +
                        "Expires in 5 minutes &bull; Single use" +
                      "</div>" +
                    "</td>" +
                  "</tr>" +
                "</table>" +
                // Quiet security footnote
                "<p style='margin:20px 0 0 0; font-size:12.5px; color:#8A958D; line-height:1.55;'>" +
                  details.footnote +
                "</p>" +
              "</td>" +
            "</tr>" +
          "</table>" +
          // Minimal footer outside card
          "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='max-width:480px;'>" +
            "<tr>" +
              "<td align='center' style='padding:18px 16px 0 16px; font-size:12px; color:#8A958D;'>" +
                "Pawkets &bull; <a href='mailto:pawkets.noreply@gmail.com' style='color:#4A7C59; text-decoration:none; font-weight:600;'>pawkets.noreply@gmail.com</a>" +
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
  return "PAWKETS\n" +
         "-------\n\n" +
         details.title + "\n\n" +
         details.description + "\n\n" +
         "Verification code: " + code + "\n" +
         "Expires in 5 minutes (single use).\n\n" +
         details.footnote + "\n\n" +
         "Need help? pawkets.noreply@gmail.com";
}

function buildSupportAckHtml(name, topic) {
  return "<!DOCTYPE html>" +
  "<html lang='en'>" +
  "<body style='margin:0; padding:0; background-color:#F5F6F2; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif; color:#1E2420;'>" +
    "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#F5F6F2; padding:36px 16px;'>" +
      "<tr><td align='center'>" +
        "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='max-width:480px; background-color:#FFFFFF; border-radius:22px; border:1px solid #DCE2D7; border-bottom:3px solid #CBD4C4; overflow:hidden;'>" +
          "<tr><td style='padding:24px 28px 18px 28px; border-bottom:1px solid #ECEFE8;'>" +
            "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0'><tr>" +
              "<td width='52' valign='middle'><div style='width:46px; height:46px; line-height:46px; background:linear-gradient(135deg, #4A7C59 0%, #355D41 100%); border-radius:13px; text-align:center; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif; font-size:24px; font-weight:800; color:#FFFFFF; letter-spacing:-0.5px;'>P</div></td>" +
              "<td valign='middle' style='padding-left:12px;'><div style='font-size:18px; font-weight:800; color:#1E2420;'>Pawkets</div><div style='font-size:12px; color:#556058;'>Support</div></td>" +
              "<td align='right' valign='middle'><span style='display:inline-block; padding:5px 11px; background-color:#E7F1EA; border-radius:999px; font-size:11px; font-weight:700; color:#355D41;'>Received</span></td>" +
            "</tr></table>" +
          "</td></tr>" +
          "<tr><td style='padding:26px 28px 28px 28px;'>" +
            "<h1 style='margin:0 0 10px 0; font-size:20px; font-weight:800; color:#1E2420;'>We received your message</h1>" +
            "<p style='margin:0 0 14px 0; font-size:14px; color:#556058; line-height:1.6;'>Hi " + escapeHtml(name) + ", thanks for reaching out about <strong>" + escapeHtml(topic) + "</strong>. Our team has your note and will reply soon.</p>" +
            "<p style='margin:0; font-size:12.5px; color:#8A958D; line-height:1.55;'>If you have extra screenshots or details to add, you can reply directly to this email.</p>" +
          "</td></tr>" +
        "</table>" +
      "</td></tr>" +
    "</table>" +
  "</body></html>";
}

function sendEmail(mail) {
  var effectiveUser = "";
  try {
    effectiveUser = Session.getEffectiveUser().getEmail();
  } catch (err) {}

  var options = {
    name: SENDER_NAME,
    replyTo: SENDER_EMAIL
  };

  if (mail.htmlBody) {
    options.htmlBody = mail.htmlBody;
  }

  try {
    var aliases = GmailApp.getAliases();
    for (var i = 0; i < aliases.length; i++) {
      if (aliases[i].toLowerCase() === SENDER_EMAIL.toLowerCase()) {
        options.from = aliases[i];
        break;
      }
    }
  } catch (e) {
    console.warn("GmailApp alias check: " + e.toString());
  }

  var sendMethod = "none";
  try {
    GmailApp.sendEmail(mail.to, mail.subject, mail.plainText || "", options);
    sendMethod = "GmailApp";
    console.log("Sent via GmailApp to: " + mail.to);
  } catch (gmailErr) {
    console.warn("GmailApp.sendEmail error: " + gmailErr.toString() + ". Falling back to MailApp...");
    try {
      MailApp.sendEmail({
        to: mail.to,
        subject: mail.subject,
        body: mail.plainText || "",
        htmlBody: mail.htmlBody,
        name: SENDER_NAME,
        replyTo: SENDER_EMAIL
      });
      sendMethod = "MailApp";
      console.log("Sent via MailApp to: " + mail.to);
    } catch (mailErr) {
      console.error("MailApp.sendEmail also failed: " + mailErr.toString());
      throw new Error("Delivery failed to " + mail.to + " (GmailApp: " + gmailErr.toString() + " | MailApp: " + mailErr.toString() + ")");
    }
  }

  var quota = -1;
  try {
    quota = MailApp.getRemainingDailyQuota();
  } catch (err) {}

  return {
    method: sendMethod,
    sentTo: mail.to,
    effectiveUser: effectiveUser,
    remainingDailyQuota: quota
  };
}

function testSendOtp() {
  var user = Session.getEffectiveUser().getEmail();
  console.log("Executing testSendOtp as: " + user);
  console.log("Remaining Daily Quota: " + MailApp.getRemainingDailyQuota());
  var result = handleOtp({
    toEmail: user,
    recipientName: "Pawkets Tester",
    otpCode: "123456",
    reason: "registration"
  });
  console.log("Test result: " + result.getContent());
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
