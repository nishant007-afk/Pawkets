/**
 * Pawkets - Google Apps Script Transactional Email Gateway v1.3.5
 * Sender: Pawkets <pawkets.noreply@gmail.com>
 *
 * Updates:
 *  - Layout matched exactly to GoalSpace design:
 *    * Clean dark card container with subtle divider lines
 *    * Circular emerald emblem + Pawkets brand header
 *    * 'Hi <FirstName>,' greeting
 *    * Direct instruction sentence
 *    * Centered dark rounded code box with large bold digits
 *    * 5-minute validity security note below box
 *    * Minimal one-line footer with green support link
 *  - Subject matched:
 *    * Registration: 'Confirm your email address'
 *    * Password Reset: 'Reset your password'
 *    * Delete Account: 'Confirm account deletion'
 *  - Pure ASCII, zero unicode diamond bugs, 100% mobile-friendly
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
    version: "1.3.5",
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
    htmlBody: "<div style='font-family:-apple-system,BlinkMacSystemFont,Segoe UI,Roboto,sans-serif; color:#FFFFFF; background:#181A1E; padding:20px; border-radius:12px;'>" +
              "<p><strong>User:</strong> " + escapeHtml(userName) + " (" + escapeHtml(userEmail) + ")</p>" +
              "<p><strong>Topic:</strong> " + escapeHtml(topic) + "</p>" +
              "<hr style='border:none; border-top:1px solid #282C34;'/>" +
              "<p style='white-space:pre-wrap; color:#D1D5DB;'>" + escapeHtml(message) + "</p></div>"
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
  var rawName = (name || "").trim();
  var firstName = rawName.split(" ")[0] || "there";
  var safeName = escapeHtml(firstName);

  switch (reason) {
    case "registration":
      return {
        subject: "Confirm your email address",
        greeting: "Hi " + safeName + ",",
        instruction: "Here is your 6-digit verification code to verify your email address:"
      };
    case "changePassword":
      return {
        subject: "Reset your password",
        greeting: "Hi " + safeName + ",",
        instruction: "Here is your 6-digit verification code to reset your password:"
      };
    case "deleteAccount":
      return {
        subject: "Confirm account deletion",
        greeting: "Hi " + safeName + ",",
        instruction: "Here is your 6-digit verification code to permanently delete your account:"
      };
    default:
      return {
        subject: "Confirm your email address",
        greeting: "Hi " + safeName + ",",
        instruction: "Here is your 6-digit verification code to continue:"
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
  "<body style='margin:0; padding:0; background-color:#121417; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif; color:#FFFFFF; -webkit-font-smoothing:antialiased;'>" +
    "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#121417; padding:28px 16px;'>" +
      "<tr>" +
        "<td align='center'>" +
          "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='max-width:440px; background-color:#181A1E; border-radius:16px; border:1px solid #282C34; overflow:hidden;'>" +
            // Brand Header with circular emerald emblem
            "<tr>" +
              "<td style='padding:20px 24px 18px 24px;'>" +
                "<table role='presentation' cellpadding='0' cellspacing='0' border='0'>" +
                  "<tr>" +
                    "<td width='34' valign='middle'>" +
                      "<div style='width:32px; height:32px; line-height:32px; background:linear-gradient(135deg, #10B981 0%, #059669 100%); border-radius:50%; text-align:center; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,sans-serif; font-size:16px; font-weight:800; color:#FFFFFF;'>P</div>" +
                    "</td>" +
                    "<td valign='middle' style='padding-left:10px;'>" +
                      "<span style='font-size:18px; font-weight:700; color:#FFFFFF; letter-spacing:-0.2px;'>Pawkets</span>" +
                    "</td>" +
                  "</tr>" +
                "</table>" +
              "</td>" +
            "</tr>" +
            // Divider
            "<tr>" +
              "<td style='padding:0; border-bottom:1px solid #282C34;'></td>" +
            "</tr>" +
            // Content
            "<tr>" +
              "<td style='padding:24px 24px 22px 24px;'>" +
                "<div style='font-size:16px; font-weight:700; color:#FFFFFF; margin-bottom:12px;'>" +
                  details.greeting +
                "</div>" +
                "<p style='margin:0 0 20px 0; font-size:14px; color:#D1D5DB; line-height:1.55;'>" +
                  details.instruction +
                "</p>" +
                // OTP Code Box (GoalSpace dark rounded block)
                "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#212429; border:1px solid #2E343E; border-radius:12px;'>" +
                  "<tr>" +
                    "<td align='center' style='padding:22px 16px;'>" +
                      "<div style=\"font-family:ui-monospace,SFMono-Regular,Menlo,Monaco,Consolas,'Courier New',monospace; font-size:36px; font-weight:700; letter-spacing:8px; color:#FFFFFF; user-select:all; -webkit-user-select:all; padding-left:8px; line-height:1.2;\">" +
                        escapeHtml(code) +
                      "</div>" +
                    "</td>" +
                  "</tr>" +
                "</table>" +
                // Notice below box
                "<p style='margin:20px 0 0 0; font-size:13px; color:#9CA3AF; line-height:1.55;'>" +
                  "This code is valid for 5 minutes. If you did not request this, you can safely ignore this email." +
                "</p>" +
              "</td>" +
            "</tr>" +
            // Divider
            "<tr>" +
              "<td style='padding:0; border-bottom:1px solid #282C34;'></td>" +
            "</tr>" +
            // Footer
            "<tr>" +
              "<td style='padding:16px 24px; font-size:12px; color:#9CA3AF; line-height:1.5;'>" +
                "Pawkets &bull; Your daily habit sanctuary &bull; <a href='mailto:pawkets.noreply@gmail.com' style='color:#10B981; text-decoration:none; font-weight:600;'>Support</a>" +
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
         details.greeting + "\n\n" +
         details.instruction + "\n\n" +
         code + "\n\n" +
         "This code is valid for 5 minutes. If you did not request this, you can safely ignore this email.\n\n" +
         "Pawkets - Your daily habit sanctuary\n" +
         "Support: pawkets.noreply@gmail.com";
}

function buildSupportAckHtml(name, topic) {
  var firstName = (name || "").trim().split(" ")[0] || "there";
  return "<!DOCTYPE html>" +
  "<html lang='en'>" +
  "<body style='margin:0; padding:0; background-color:#121417; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",Roboto,Helvetica,Arial,sans-serif; color:#FFFFFF; -webkit-font-smoothing:antialiased;'>" +
    "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='background-color:#121417; padding:28px 16px;'>" +
      "<tr>" +
        "<td align='center'>" +
          "<table role='presentation' width='100%' cellpadding='0' cellspacing='0' border='0' style='max-width:440px; background-color:#181A1E; border-radius:16px; border:1px solid #282C34; overflow:hidden;'>" +
            "<tr>" +
              "<td style='padding:20px 24px 18px 24px;'>" +
                "<table role='presentation' cellpadding='0' cellspacing='0' border='0'><tr>" +
                  "<td width='34' valign='middle'><div style='width:32px; height:32px; line-height:32px; background:linear-gradient(135deg, #10B981 0%, #059669 100%); border-radius:50%; text-align:center; font-family:-apple-system,BlinkMacSystemFont,\"Segoe UI\",sans-serif; font-size:16px; font-weight:800; color:#FFFFFF;'>P</div></td>" +
                  "<td valign='middle' style='padding-left:10px;'><span style='font-size:18px; font-weight:700; color:#FFFFFF;'>Pawkets</span></td>" +
                "</tr></table>" +
              "</td>" +
            "</tr>" +
            "<tr><td style='padding:0; border-bottom:1px solid #282C34;'></td></tr>" +
            "<tr>" +
              "<td style='padding:24px 24px 22px 24px;'>" +
                "<div style='font-size:16px; font-weight:700; color:#FFFFFF; margin-bottom:12px;'>Hi " + escapeHtml(firstName) + ",</div>" +
                "<p style='margin:0 0 16px 0; font-size:14px; color:#D1D5DB; line-height:1.55;'>Thanks for reaching out about <strong>" + escapeHtml(topic) + "</strong>. Our team has received your message and will reply soon.</p>" +
                "<p style='margin:0; font-size:12.5px; color:#9CA3AF; line-height:1.5;'>If you have additional details or screenshots to add, you can reply directly to this email.</p>" +
              "</td>" +
            "</tr>" +
            "<tr><td style='padding:0; border-bottom:1px solid #282C34;'></td></tr>" +
            "<tr>" +
              "<td style='padding:16px 24px; font-size:12px; color:#9CA3AF;'>" +
                "Pawkets &bull; Support &bull; <a href='mailto:pawkets.noreply@gmail.com' style='color:#10B981; text-decoration:none;'>pawkets.noreply@gmail.com</a>" +
              "</td>" +
            "</tr>" +
          "</table>" +
        "</td>" +
      "</tr>" +
    "</table>" +
  "</body>" +
  "</html>";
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
